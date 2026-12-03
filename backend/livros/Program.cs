using System.Text;
using System.Text.Json;
using Dapper;
using MySqlConnector;

// Faz o Dapper ligar "ano_publicacao" (banco) com "AnoPublicacao" (C#)
DefaultTypeMap.MatchNamesWithUnderscores = true;

var builder = WebApplication.CreateBuilder(args);

// O JSON sai em snake_case (capa_url, avaliacao_media...), igual ao que o app já usa
builder.Services.ConfigureHttpJsonOptions(o =>
    o.SerializerOptions.PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower);

// Libera o app rodando no Chrome (Flutter web) a chamar esta API
builder.Services.AddCors(o => o.AddDefaultPolicy(p =>
    p.AllowAnyOrigin().AllowAnyHeader().AllowAnyMethod()));

var app = builder.Build();
app.UseCors();

var connStr = builder.Configuration.GetConnectionString("Banco")!;
var urlArquivos = (builder.Configuration["URL_ARQUIVOS"] ?? "http://localhost:5005").TrimEnd('/');

app.MapGet("/", () => "Olá! Serviço de livros no ar.");

// ---------- LISTA COM CURSOR ----------
// GET /livros?limite=4&cursor=0&categoria=Tecnologia&busca=amado
app.MapGet("/livros", async (int? cursor, int? limite, string? categoria, string? busca) =>
{
    var tamanho = Math.Clamp(limite ?? 4, 1, 50);

    var sql = new StringBuilder(
        "SELECT id, titulo, autor, genero, ano_publicacao, capa, avaliacao_media " +
        "FROM livros WHERE id > @cursor");
    var p = new DynamicParameters();
    p.Add("cursor", cursor ?? 0);

    if (!string.IsNullOrWhiteSpace(categoria) && categoria != "Todos")
    {
        sql.Append(" AND genero = @categoria");
        p.Add("categoria", categoria);
    }
    if (!string.IsNullOrWhiteSpace(busca))
    {
        sql.Append(" AND (titulo LIKE @busca OR autor LIKE @busca OR genero LIKE @busca)");
        p.Add("busca", $"%{busca.Trim()}%");
    }

    // Pede UM a mais que o tamanho da página: se vier, sabemos que existe próxima página
    sql.Append(" ORDER BY id LIMIT @limite");
    p.Add("limite", tamanho + 1);

    await using var conn = new MySqlConnection(connStr);
    var lista = (await conn.QueryAsync<LivroResumo>(sql.ToString(), p)).ToList();

    int? proximoCursor = null;
    if (lista.Count > tamanho)
    {
        lista.RemoveAt(lista.Count - 1);   // descarta o "a mais"
        proximoCursor = lista[^1].Id;      // o marcador de página = id do último livro
    }

    foreach (var l in lista) l.CapaUrl = $"{urlArquivos}/{l.Capa}";

    return new Pagina<LivroResumo>(lista, proximoCursor);
});

// ---------- DETALHES ----------
app.MapGet("/livros/{id:int}", async (int id) =>
{
    await using var conn = new MySqlConnection(connStr);

    var livro = await conn.QuerySingleOrDefaultAsync<LivroDetalhe>(
        @"SELECT id, titulo, autor, genero, ano_publicacao, capa, avaliacao_media,
                 total_avaliacoes, sinopse, paginas, tempo_leitura, editora,
                 idioma, isbn_13, formato
          FROM livros WHERE id = @id", new { id });

    if (livro is null)
        return Results.NotFound(new { erro = "Livro não encontrado" });

    livro.CapaUrl = $"{urlArquivos}/{livro.Capa}";
    livro.Tags = (await conn.QueryAsync<string>(
        "SELECT nome FROM tags WHERE livro_id = @id ORDER BY nome", new { id })).ToList();

    return Results.Ok(livro);
});

// ---------- CATEGORIAS (para os chips de filtro) ----------
app.MapGet("/categorias", async () =>
{
    await using var conn = new MySqlConnection(connStr);
    return await conn.QueryAsync<string>("SELECT DISTINCT genero FROM livros ORDER BY genero");
});

app.Run();
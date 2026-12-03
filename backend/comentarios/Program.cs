using System.Text.Json;
using Dapper;
using MySqlConnector;

var builder = WebApplication.CreateBuilder(args);

builder.Services.ConfigureHttpJsonOptions(o =>
    o.SerializerOptions.PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower);

builder.Services.AddCors(o => o.AddDefaultPolicy(p =>
    p.AllowAnyOrigin().AllowAnyHeader().AllowAnyMethod()));

var app = builder.Build();
app.UseCors();

var connStr = builder.Configuration.GetConnectionString("Banco")!;
var urlArquivos = (builder.Configuration["URL_ARQUIVOS"] ?? "http://localhost:5005").TrimEnd('/');

// Linha do banco (plana) -> usada só internamente
Comentario Montar(LinhaComentario l) => new()
{
    IdComentario = l.Id,
    Nota = l.Nota,
    DataPublicacao = DateTime.SpecifyKind(l.DataPublicacao, DateTimeKind.Utc),
    Texto = l.Texto,
    Curtidas = l.Curtidas,
    Usuario = new UsuarioResumo
    {
        IdUsuario = l.UsuarioId,
        Nome = l.UsuarioNome,
        AvatarUrl = $"{urlArquivos}/{l.UsuarioAvatar}"
    }
};

const string SelectComentario = @"
    SELECT c.id AS Id, c.nota AS Nota, c.texto AS Texto,
           c.data_publicacao AS DataPublicacao, c.curtidas AS Curtidas,
           u.id AS UsuarioId, u.nome AS UsuarioNome, u.avatar AS UsuarioAvatar
    FROM comentarios c
    JOIN usuarios u ON u.id = c.usuario_id";

app.MapGet("/", () => "Olá! Serviço de comentários no ar.");

// ---------- LISTA COM CURSOR (mais novos primeiro) ----------
// GET /livros/5/comentarios?limite=3&cursor=1008
app.MapGet("/livros/{livroId:int}/comentarios", async (int livroId, int? cursor, int? limite) =>
{
    var tamanho = Math.Clamp(limite ?? 3, 1, 50);

    // Ordem decrescente: o cursor é "ids MENORES que o último recebido".
    // Sem cursor (primeira página), usamos o maior valor possível.
    var sql = SelectComentario + @"
        WHERE c.livro_id = @livroId AND c.id < @cursor
        ORDER BY c.id DESC
        LIMIT @limite";

    await using var conn = new MySqlConnection(connStr);
    var linhas = (await conn.QueryAsync<LinhaComentario>(sql, new
    {
        livroId,
        cursor = cursor ?? int.MaxValue,
        limite = tamanho + 1          // um a mais para saber se há próxima página
    })).ToList();

    int? proximoCursor = null;
    if (linhas.Count > tamanho)
    {
        linhas.RemoveAt(linhas.Count - 1);
        proximoCursor = linhas[^1].Id;
    }

    return new Pagina<Comentario>(linhas.Select(Montar).ToList(), proximoCursor);
});

// ---------- TOTAL (para o título "Comentários (N)") ----------
app.MapGet("/livros/{livroId:int}/comentarios/total", async (int livroId) =>
{
    await using var conn = new MySqlConnection(connStr);
    var total = await conn.ExecuteScalarAsync<int>(
        "SELECT COUNT(*) FROM comentarios WHERE livro_id = @livroId", new { livroId });
    return new { total };
});

// ---------- PUBLICAR ----------
app.MapPost("/livros/{livroId:int}/comentarios", async (int livroId, NovoComentario novo) =>
{
    var texto = novo.Texto?.Trim() ?? "";
    if (texto.Length == 0)
        return Results.BadRequest(new { erro = "O comentário não pode ser vazio." });

    await using var conn = new MySqlConnection(connStr);

    var livroExiste = await conn.ExecuteScalarAsync<int>(
        "SELECT COUNT(*) FROM livros WHERE id = @livroId", new { livroId });
    if (livroExiste == 0)
        return Results.NotFound(new { erro = "Livro não encontrado." });

    var usuarioExiste = await conn.ExecuteScalarAsync<int>(
        "SELECT COUNT(*) FROM usuarios WHERE id = @id", new { id = novo.UsuarioId });
    if (usuarioExiste == 0)
        return Results.BadRequest(new { erro = "Usuário não encontrado." });

    var id = await conn.ExecuteScalarAsync<int>(@"
        INSERT INTO comentarios (livro_id, usuario_id, nota, texto, data_publicacao, curtidas)
        VALUES (@livroId, @usuarioId, @nota, @texto, UTC_TIMESTAMP(), 0);
        SELECT LAST_INSERT_ID();",
        new { livroId, usuarioId = novo.UsuarioId, nota = novo.Nota ?? 0, texto });

    var linha = await conn.QuerySingleAsync<LinhaComentario>(
        SelectComentario + " WHERE c.id = @id", new { id });

    return Results.Created($"/comentarios/{id}", Montar(linha));
});

app.Run();

// Molde plano do que o SELECT devolve
public class LinhaComentario
{
    public int Id { get; set; }
    public int Nota { get; set; }
    public string Texto { get; set; } = "";
    public DateTime DataPublicacao { get; set; }
    public int Curtidas { get; set; }
    public int UsuarioId { get; set; }
    public string UsuarioNome { get; set; } = "";
    public string UsuarioAvatar { get; set; } = "";
}
using System.Text;
using System.Text.Json;
using Dapper;
using MySqlConnector;

DefaultTypeMap.MatchNamesWithUnderscores = true;

var builder = WebApplication.CreateBuilder(args);

builder.Services.ConfigureHttpJsonOptions(o =>
    o.SerializerOptions.PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower);

builder.Services.AddCors(o => o.AddDefaultPolicy(p =>
    p.AllowAnyOrigin().AllowAnyHeader().AllowAnyMethod()));

var app = builder.Build();
app.UseCors();

var connStr = builder.Configuration.GetConnectionString("Banco")!;
var urlArquivos = (builder.Configuration["URL_ARQUIVOS"] ?? "http://localhost:5005").TrimEnd('/');

// Confere se existe um registro com esse id em uma tabela (nomes fixos, sem risco de injeção)
static async Task<bool> Existe(MySqlConnection conn, string tabela, int id) =>
    await conn.ExecuteScalarAsync<int>($"SELECT COUNT(*) FROM {tabela} WHERE id = @id", new { id }) > 0;

app.MapGet("/", () => "Olá! Serviço de likes no ar.");

// =================== FAVORITOS ===================

// Lista de livros favoritos, com cursor, para a tela de Favoritos
// GET /usuarios/1/favoritos?limite=4&cursor=0&busca=amado
app.MapGet("/usuarios/{uid:int}/favoritos", async (int uid, int? cursor, int? limite, string? busca) =>
{
    var tamanho = Math.Clamp(limite ?? 4, 1, 50);

    var sql = new StringBuilder(@"
        SELECT l.id, l.titulo, l.autor, l.genero, l.ano_publicacao, l.capa, l.avaliacao_media
        FROM favoritos f
        JOIN livros l ON l.id = f.livro_id
        WHERE f.usuario_id = @uid AND l.id > @cursor");
    var p = new DynamicParameters();
    p.Add("uid", uid);
    p.Add("cursor", cursor ?? 0);

    if (!string.IsNullOrWhiteSpace(busca))
    {
        sql.Append(" AND (l.titulo LIKE @busca OR l.autor LIKE @busca OR l.genero LIKE @busca)");
        p.Add("busca", $"%{busca.Trim()}%");
    }

    sql.Append(" ORDER BY l.id LIMIT @limite");
    p.Add("limite", tamanho + 1);

    await using var conn = new MySqlConnection(connStr);
    var lista = (await conn.QueryAsync<LivroResumo>(sql.ToString(), p)).ToList();

    int? proximoCursor = null;
    if (lista.Count > tamanho)
    {
        lista.RemoveAt(lista.Count - 1);
        proximoCursor = lista[^1].Id;
    }

    foreach (var l in lista) l.CapaUrl = $"{urlArquivos}/{l.Capa}";

    return new Pagina<LivroResumo>(lista, proximoCursor);
});

// Só os ids dos favoritos (o app usa para pintar o coração)
app.MapGet("/usuarios/{uid:int}/favoritos/ids", async (int uid) =>
{
    await using var conn = new MySqlConnection(connStr);
    return await conn.QueryAsync<int>(
        "SELECT livro_id FROM favoritos WHERE usuario_id = @uid", new { uid });
});

// Favoritar (PUT é "idempotente": repetir não causa erro nem duplica)
app.MapPut("/usuarios/{uid:int}/favoritos/{livroId:int}", async (int uid, int livroId) =>
{
    await using var conn = new MySqlConnection(connStr);
    if (!await Existe(conn, "usuarios", uid))   return Results.NotFound(new { erro = "Usuário não encontrado." });
    if (!await Existe(conn, "livros", livroId)) return Results.NotFound(new { erro = "Livro não encontrado." });

    await conn.ExecuteAsync(
        "INSERT IGNORE INTO favoritos (usuario_id, livro_id) VALUES (@uid, @livroId)",
        new { uid, livroId });
    return Results.NoContent();
});

// Desfavoritar
app.MapDelete("/usuarios/{uid:int}/favoritos/{livroId:int}", async (int uid, int livroId) =>
{
    await using var conn = new MySqlConnection(connStr);
    await conn.ExecuteAsync(
        "DELETE FROM favoritos WHERE usuario_id = @uid AND livro_id = @livroId",
        new { uid, livroId });
    return Results.NoContent();
});

// =================== CURTIDAS DE COMENTÁRIOS ===================

// Ids dos comentários que o usuário curtiu
app.MapGet("/usuarios/{uid:int}/curtidas", async (int uid) =>
{
    await using var conn = new MySqlConnection(connStr);
    return await conn.QueryAsync<int>(
        "SELECT comentario_id FROM curtidas_comentarios WHERE usuario_id = @uid", new { uid });
});

// Curtir: grava o registro e soma 1 no contador, tudo na mesma transação
app.MapPut("/usuarios/{uid:int}/curtidas/{cid:int}", async (int uid, int cid) =>
{
    await using var conn = new MySqlConnection(connStr);
    await conn.OpenAsync();

    if (!await Existe(conn, "usuarios", uid))     return Results.NotFound(new { erro = "Usuário não encontrado." });
    if (!await Existe(conn, "comentarios", cid))  return Results.NotFound(new { erro = "Comentário não encontrado." });

    await using (var tx = await conn.BeginTransactionAsync())
    {
        var inseriu = await conn.ExecuteAsync(
            "INSERT IGNORE INTO curtidas_comentarios (usuario_id, comentario_id) VALUES (@uid, @cid)",
            new { uid, cid }, tx);

        // Só soma se a curtida era nova (curtir duas vezes não conta duas)
        if (inseriu > 0)
            await conn.ExecuteAsync(
                "UPDATE comentarios SET curtidas = curtidas + 1 WHERE id = @cid", new { cid }, tx);

        await tx.CommitAsync();
    }

    var curtidas = await conn.ExecuteScalarAsync<int>(
        "SELECT curtidas FROM comentarios WHERE id = @cid", new { cid });
    return Results.Ok(new { curtidas });
});

// Descurtir
app.MapDelete("/usuarios/{uid:int}/curtidas/{cid:int}", async (int uid, int cid) =>
{
    await using var conn = new MySqlConnection(connStr);
    await conn.OpenAsync();

    if (!await Existe(conn, "comentarios", cid))
        return Results.NotFound(new { erro = "Comentário não encontrado." });

    await using (var tx = await conn.BeginTransactionAsync())
    {
        var apagou = await conn.ExecuteAsync(
            "DELETE FROM curtidas_comentarios WHERE usuario_id = @uid AND comentario_id = @cid",
            new { uid, cid }, tx);

        if (apagou > 0)
            await conn.ExecuteAsync(
                "UPDATE comentarios SET curtidas = GREATEST(curtidas - 1, 0) WHERE id = @cid",
                new { cid }, tx);

        await tx.CommitAsync();
    }

    var curtidas = await conn.ExecuteScalarAsync<int>(
        "SELECT curtidas FROM comentarios WHERE id = @cid", new { cid });
    return Results.Ok(new { curtidas });
});

app.Run();
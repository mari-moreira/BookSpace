using System.Text.Json.Serialization;

// Resposta paginada: os itens + o marcador da próxima página
public record Pagina<T>(List<T> Itens, int? ProximoCursor);

public class LivroResumo
{
    public int Id { get; set; }
    public string Titulo { get; set; } = "";
    public string Autor { get; set; } = "";
    public string Genero { get; set; } = "";
    public int? AnoPublicacao { get; set; }
    public decimal? AvaliacaoMedia { get; set; }

    [JsonIgnore]                       // o caminho cru ("capas/1.jpg") não sai no JSON
    public string Capa { get; set; } = "";
    public string CapaUrl { get; set; } = "";   // a URL completa, montada pela API
}

public class LivroDetalhe : LivroResumo
{
    public int? TotalAvaliacoes { get; set; }
    public string? Sinopse { get; set; }
    public int? Paginas { get; set; }
    public string? TempoLeitura { get; set; }
    public string? Editora { get; set; }
    public string? Idioma { get; set; }

    [JsonPropertyName("isbn_13")]
    public string? Isbn13 { get; set; }

    public string? Formato { get; set; }
    public List<string> Tags { get; set; } = new();
}
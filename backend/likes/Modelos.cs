using System.Text.Json.Serialization;

public record Pagina<T>(List<T> Itens, int? ProximoCursor);

public class LivroResumo
{
    public int Id { get; set; }
    public string Titulo { get; set; } = "";
    public string Autor { get; set; } = "";
    public string Genero { get; set; } = "";
    public int? AnoPublicacao { get; set; }
    public decimal? AvaliacaoMedia { get; set; }

    [JsonIgnore]
    public string Capa { get; set; } = "";
    public string CapaUrl { get; set; } = "";
}
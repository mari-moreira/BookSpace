public record Pagina<T>(List<T> Itens, int? ProximoCursor);

public class UsuarioResumo
{
    public int IdUsuario { get; set; }
    public string Nome { get; set; } = "";
    public string AvatarUrl { get; set; } = "";
}

public class Comentario
{
    public int IdComentario { get; set; }
    public UsuarioResumo Usuario { get; set; } = new();
    public int Nota { get; set; }
    public DateTime DataPublicacao { get; set; }
    public string Texto { get; set; } = "";
    public int Curtidas { get; set; }
}

// O que o app envia ao publicar
public record NovoComentario(int UsuarioId, string Texto, int? Nota);
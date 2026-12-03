class Usuario {
  final int id;
  final String nome;
  final String email;

  // Coisas que pertencem à usuária (ficam na memória, é um mock)
  final Set<int> favoritos = {}; // ids dos livros favoritados
  final Set<int> curtidas = {}; // ids dos comentários curtidos

  Usuario(this.id, this.nome, this.email);
}

// Se o id está no conjunto, remove; se não está, adiciona.
void alternar(Set<int> conjunto, int id) {
  if (!conjunto.remove(id)) conjunto.add(id);
}

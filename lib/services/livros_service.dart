import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:book_space/core/api_config.dart';

/// Uma página de livros + o marcador da próxima página (cursor).
class PaginaLivros {
  final List<Map<String, dynamic>> itens;
  final int? proximoCursor; // null = não existem mais páginas

  PaginaLivros(this.itens, this.proximoCursor);
}

class LivrosService {
  LivrosService._();

  /// Quantos livros vêm por vez (4 deixa o lazy loading visível no vídeo).
  static const int tamanhoPagina = 4;

  /// Busca uma página de livros, já com filtro e busca aplicados no servidor.
  static Future<PaginaLivros> listar({
    int? cursor,
    String categoria = 'Todos',
    String busca = '',
  }) async {
    final uri = Uri.parse('${ApiConfig.livros}/livros').replace(
      queryParameters: {
        'limite': '$tamanhoPagina',
        if (cursor != null) 'cursor': '$cursor',
        if (categoria != 'Todos') 'categoria': categoria,
        if (busca.trim().isNotEmpty) 'busca': busca.trim(),
      },
    );

    final resposta = await http.get(uri);
    if (resposta.statusCode != 200) {
      throw Exception('Erro ${resposta.statusCode} ao buscar livros');
    }

    // utf8.decode garante os acentos corretos
    final json = jsonDecode(utf8.decode(resposta.bodyBytes));

    return PaginaLivros(
      (json['itens'] as List).cast<Map<String, dynamic>>(),
      json['proximo_cursor'] as int?,
    );
  }

  /// Busca os detalhes completos de UM livro (inclui tags, sinopse, editora...).
  static Future<Map<String, dynamic>> detalhes(int id) async {
    final resposta = await http.get(
      Uri.parse('${ApiConfig.livros}/livros/$id'),
    );

    if (resposta.statusCode == 404) {
      throw Exception('Livro não encontrado (id $id).');
    }
    if (resposta.statusCode != 200) {
      throw Exception('Erro ${resposta.statusCode} ao buscar o livro');
    }

    return jsonDecode(utf8.decode(resposta.bodyBytes)) as Map<String, dynamic>;
  }

  /// Gêneros para os chips de filtro (vêm do banco, sem repetição).
  static Future<List<String>> categorias() async {
    final resposta = await http.get(
      Uri.parse('${ApiConfig.livros}/categorias'),
    );
    if (resposta.statusCode != 200) {
      throw Exception('Erro ${resposta.statusCode} ao buscar categorias');
    }
    final json = jsonDecode(utf8.decode(resposta.bodyBytes));
    return (json as List).cast<String>();
  }
}

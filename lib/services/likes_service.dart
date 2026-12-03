import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:book_space/core/api_config.dart';
import 'package:book_space/services/livros_service.dart';

class LikesService {
  LikesService._();

  static String _base(int uid) => '${ApiConfig.likes}/usuarios/$uid';

  // Lança erro se o servidor não respondeu com sucesso (2xx)
  static void _checar(http.Response r, String acao) {
    if (r.statusCode < 200 || r.statusCode >= 300) {
      throw Exception('Erro ${r.statusCode} ao $acao');
    }
  }

  // ---------- FAVORITOS ----------

  /// Só os ids dos livros favoritados (o app usa para pintar o coração).
  static Future<Set<int>> favoritosIds(int uid) async {
    final r = await http.get(Uri.parse('${_base(uid)}/favoritos/ids'));
    _checar(r, 'buscar favoritos');
    return (jsonDecode(r.body) as List).cast<int>().toSet();
  }

  /// Uma página dos livros favoritos (cursor), com busca opcional.
  static Future<PaginaLivros> favoritos(
    int uid, {
    int? cursor,
    String busca = '',
  }) async {
    final uri = Uri.parse('${_base(uid)}/favoritos').replace(
      queryParameters: {
        'limite': '${LivrosService.tamanhoPagina}',
        if (cursor != null) 'cursor': '$cursor',
        if (busca.trim().isNotEmpty) 'busca': busca.trim(),
      },
    );
    final r = await http.get(uri);
    _checar(r, 'listar favoritos');

    final json = jsonDecode(utf8.decode(r.bodyBytes));
    return PaginaLivros(
      (json['itens'] as List).cast<Map<String, dynamic>>(),
      json['proximo_cursor'] as int?,
    );
  }

  static Future<void> favoritar(int uid, int livroId) async {
    final r = await http.put(Uri.parse('${_base(uid)}/favoritos/$livroId'));
    _checar(r, 'favoritar');
  }

  static Future<void> desfavoritar(int uid, int livroId) async {
    final r = await http.delete(Uri.parse('${_base(uid)}/favoritos/$livroId'));
    _checar(r, 'desfavoritar');
  }

  // ---------- CURTIDAS ----------

  static Future<Set<int>> curtidasIds(int uid) async {
    final r = await http.get(Uri.parse('${_base(uid)}/curtidas'));
    _checar(r, 'buscar curtidas');
    return (jsonDecode(r.body) as List).cast<int>().toSet();
  }

  /// Curte e devolve o novo total de curtidas do comentário.
  static Future<int> curtir(int uid, int comentarioId) async {
    final r = await http.put(Uri.parse('${_base(uid)}/curtidas/$comentarioId'));
    _checar(r, 'curtir');
    return jsonDecode(r.body)['curtidas'] as int;
  }

  /// Descurte e devolve o novo total de curtidas do comentário.
  static Future<int> descurtir(int uid, int comentarioId) async {
    final r = await http.delete(
      Uri.parse('${_base(uid)}/curtidas/$comentarioId'),
    );
    _checar(r, 'descurtir');
    return jsonDecode(r.body)['curtidas'] as int;
  }
}

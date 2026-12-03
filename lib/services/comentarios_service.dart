import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:book_space/core/api_config.dart';

class PaginaComentarios {
  final List<Map<String, dynamic>> itens;
  final int? proximoCursor; // null = não há mais comentários

  PaginaComentarios(this.itens, this.proximoCursor);
}

class ComentariosService {
  ComentariosService._();

  static const int tamanhoPagina = 3;

  static Future<PaginaComentarios> listar(int livroId, {int? cursor}) async {
    final uri =
        Uri.parse('${ApiConfig.comentarios}/livros/$livroId/comentarios')
            .replace(
              queryParameters: {
                'limite': '$tamanhoPagina',
                if (cursor != null) 'cursor': '$cursor',
              },
            );

    final resposta = await http.get(uri);
    if (resposta.statusCode != 200) {
      throw Exception('Erro ${resposta.statusCode} ao buscar comentários');
    }

    final json = jsonDecode(utf8.decode(resposta.bodyBytes));
    return PaginaComentarios(
      (json['itens'] as List).cast<Map<String, dynamic>>(),
      json['proximo_cursor'] as int?,
    );
  }

  static Future<int> total(int livroId) async {
    final resposta = await http.get(
      Uri.parse('${ApiConfig.comentarios}/livros/$livroId/comentarios/total'),
    );
    if (resposta.statusCode != 200) {
      throw Exception('Erro ${resposta.statusCode} ao contar comentários');
    }
    return jsonDecode(resposta.body)['total'] as int;
  }

  /// Publica um comentário e devolve o que foi salvo.
  static Future<Map<String, dynamic>> publicar(
    int livroId, {
    required int usuarioId,
    required String texto,
  }) async {
    final resposta = await http.post(
      Uri.parse('${ApiConfig.comentarios}/livros/$livroId/comentarios'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'usuario_id': usuarioId, 'texto': texto}),
    );
    if (resposta.statusCode != 201) {
      throw Exception('Erro ${resposta.statusCode} ao publicar');
    }
    return jsonDecode(utf8.decode(resposta.bodyBytes)) as Map<String, dynamic>;
  }
}

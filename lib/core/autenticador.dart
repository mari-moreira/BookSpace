import 'package:book_space/core/usuario.dart';
import 'package:book_space/services/likes_service.dart';
import 'package:flutter/foundation.dart';

class Autenticador {
  static final Usuario _mariana = Usuario(1, 'Mariana', 'mariana@email.com');
  static Usuario? _logado; // null = ninguém logado

  static Future<Usuario?> login() async {
    _logado = _mariana;

    // Ao entrar, traz do banco o que a usuária já favoritou e curtiu
    try {
      final favoritos = await LikesService.favoritosIds(_mariana.id);
      final curtidas = await LikesService.curtidasIds(_mariana.id);
      _mariana.favoritos
        ..clear()
        ..addAll(favoritos);
      _mariana.curtidas
        ..clear()
        ..addAll(curtidas);
    } catch (e) {
      debugPrint('Erro ao carregar favoritos e curtidas: $e');
    }

    return _logado;
  }

  static Future<Usuario?> recuperarUsuario() async {
    return _logado;
  }

  static Future<void> logout() async {
    _logado = null;
  }
}

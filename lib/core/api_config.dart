/// Endereços dos microserviços do backend.
class ApiConfig {
  ApiConfig._();

  // Com o túnel "adb reverse", o celular também enxerga o PC como localhost.
  static const String host = 'localhost';

  static const String livros = 'http://$host:5001';
  static const String comentarios = 'http://$host:5002';
  static const String likes = 'http://$host:5003';
}

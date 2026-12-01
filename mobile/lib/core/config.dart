import 'package:flutter/foundation.dart';

class AppConfig {
  /// true somente se --dart-define=API_URL=... foi informado; senão o app usa os dados embutidos.
  static bool get useApi => const String.fromEnvironment('API_URL').isNotEmpty;

  /// URL da API. Em desenvolvimento:
  ///  - emulador Android: 10.0.2.2 aponta para o computador host (localhost aponta para o próprio emulador);
  ///  - Windows/Web/iOS simulator: localhost;
  ///  - celular físico: informe o IP do computador, ex.: --dart-define=API_URL=http://192.168.0.10:8000
  static String get baseUrl {
    const fromEnv = String.fromEnvironment('API_URL');
    if (fromEnv.isNotEmpty) return fromEnv;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  static const requestTimeout = Duration(seconds: 20);
  static const dimensions = ['geral', 'ensino', 'pesquisa', 'extensao'];
}

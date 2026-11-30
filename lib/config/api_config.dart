import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

/// Configuración centralizada de la URL base de la API de Spring Boot (puerto 8090).
///
/// - Emulador Android: http://10.0.2.2:8090
/// - Simulador iOS / Desktop / Web: http://localhost:8090
/// - Dispositivo físico: pasar `--dart-define=API_BASE_URL=http://192.168.X.X:8090`
class ApiConfig {
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl;
    }
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:8090';
    }
    return 'http://localhost:8090';
  }
}

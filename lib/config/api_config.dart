import 'dart:io' show Platform;

import 'app_env.dart';

/// Configuración centralizada de la URL base de la API de Spring Boot (puerto 8090).
///
/// - Emulador Android: http://10.0.2.2:8090
/// - Simulador iOS: http://localhost:8090
/// - Dispositivo físico: definir `API_BASE_URL` en `.env` o con `--dart-define`
class ApiConfig {
  static String get baseUrl {
    final configured = AppEnv.apiBaseUrl;
    if (configured.isNotEmpty) {
      return configured.endsWith('/')
          ? configured.substring(0, configured.length - 1)
          : configured;
    }
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:8090';
    }
    return 'http://localhost:8090';
  }
}

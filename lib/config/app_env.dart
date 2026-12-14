import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Lectura centralizada de variables de entorno desde `.env` (con respaldo
/// a `--dart-define`) para no hardcodear credenciales en el código fuente.
class AppEnv {
  static Future<void> load() async {
    try {
      await dotenv.load(fileName: '.env');
    } catch (_) {
      // Si el archivo .env aún no existe, las propiedades devolverán vacío
      // o el valor pasado mediante --dart-define.
    }
  }

  static String _read(String key, String dartDefineValue) {
    if (dartDefineValue.trim().isNotEmpty) {
      return dartDefineValue.trim();
    }
    if (dotenv.isInitialized) {
      return (dotenv.maybeGet(key) ?? '').trim();
    }
    return '';
  }

  static String get apiBaseUrl =>
      _read('API_BASE_URL', const String.fromEnvironment('API_BASE_URL'));

  static String get supabaseUrl =>
      _read('SUPABASE_URL', const String.fromEnvironment('SUPABASE_URL'));

  static String get supabaseAnonKey => _read(
    'SUPABASE_ANON_KEY',
    const String.fromEnvironment('SUPABASE_ANON_KEY'),
  );

  static String get supabaseBucket {
    final value = _read(
      'SUPABASE_STORAGE_BUCKET',
      const String.fromEnvironment('SUPABASE_STORAGE_BUCKET'),
    );
    return value.isEmpty ? 'product-images' : value;
  }

  static String get stripePublishableKey => _read(
    'STRIPE_PUBLISHABLE_KEY',
    const String.fromEnvironment('STRIPE_PUBLISHABLE_KEY'),
  );

  static bool get isSupabaseConfigured =>
      supabaseUrl.startsWith('https://') &&
      !supabaseUrl.contains('TU_PROYECTO') &&
      supabaseAnonKey.isNotEmpty &&
      !supabaseAnonKey.contains('TU_SUPABASE');

  static bool get isStripeConfigured =>
      stripePublishableKey.startsWith('pk_test_') &&
      !stripePublishableKey.contains('TU_STRIPE');
}

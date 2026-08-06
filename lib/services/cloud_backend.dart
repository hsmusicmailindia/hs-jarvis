import 'package:supabase_flutter/supabase_flutter.dart';

class CloudBackend {
  CloudBackend._();

  static const _url = String.fromEnvironment('SUPABASE_URL');
  static const _publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  static const _legacyAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool _initialized = false;
  static String? _initializationError;

  static String get _apiKey =>
      _publishableKey.isNotEmpty ? _publishableKey : _legacyAnonKey;

  static bool get hasConfiguration => _url.isNotEmpty && _apiKey.isNotEmpty;
  static bool get isAvailable => hasConfiguration && _initialized;
  static String? get initializationError => _initializationError;

  static SupabaseClient? get client =>
      isAvailable ? Supabase.instance.client : null;

  static Future<void> initialize() async {
    if (!hasConfiguration) return;
    try {
      await Supabase.initialize(url: _url, publishableKey: _apiKey);
      _initialized = true;
      _initializationError = null;
    } catch (error) {
      _initialized = false;
      _initializationError = error.toString();
    }
  }
}

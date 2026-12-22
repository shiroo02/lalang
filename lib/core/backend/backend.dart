import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';

/// Pintu tunggal ke Supabase.
class Backend {
  Backend._();

  static bool _ready = false;
  static Object? initError;

  /// `true` jika konfigurasi terisi dan Supabase berhasil diinisialisasi.
  static bool get isReady => _ready;

  static Future<void> init() async {
    if (!AppConfig.isConfigured) return;
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
      );
      _ready = true;
    } catch (e) {
      initError = e;
    }
  }

  static SupabaseClient get client => Supabase.instance.client;
}

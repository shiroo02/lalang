/// Konfigurasi dari `--dart-define` (jangan menaruh rahasia di kode).
///
/// Jalankan:  flutter run -d chrome --dart-define-from-file=env.json
/// (salin env.example.json menjadi env.json lalu isi). Yang dipakai di sini
/// hanya URL proyek dan kunci PUBLIK (anon / publishable) Supabase —
/// JANGAN pernah memasukkan service_role key ke aplikasi.
class AppConfig {
  AppConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured =>
      supabaseUrl.startsWith('http') && supabaseAnonKey.isNotEmpty;
}

/// Konfigurasi lingkungan aplikasi yang disuntikkan melalui
/// `--dart-define-from-file=config/dev.json` atau `config/prod.json`.
///
/// Jangan pernah menulis kredensial asli langsung di dalam berkas ini.
class Env {
  const Env._();

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  /// Bernilai true hanya jika URL dan Anon Key Supabase valid (bukan kosong
  /// dan bukan placeholder example.json).
  static bool get isSupabaseConfigured =>
      supabaseUrl.trim().isNotEmpty &&
      supabaseAnonKey.trim().isNotEmpty &&
      !supabaseUrl.contains('YOUR_PROJECT_ID') &&
      !supabaseAnonKey.contains('YOUR_SUPABASE_ANON_KEY');
}

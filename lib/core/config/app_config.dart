/// Configuration for GoTurant Captain App.
/// Injected securely at build time via `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`.
class AppConfig {
  AppConfig._();

  static const String appName = 'GoTurant Captain';
  static const int appVersionCode = 2;
  static const String appVersionName = '2.0.0';
  static const String websiteUrl = 'https://goturant.com';

  static const String supabaseUrl =
      String.fromEnvironment('SUPABASE_URL', defaultValue: '');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');

  static bool get hasBuiltInBackend =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}

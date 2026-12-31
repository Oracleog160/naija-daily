/// Build-time configuration.
///
/// Supabase values are supplied with --dart-define so no keys live in git:
///
///   flutter run \
///     --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
///     --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-PUBLISHABLE-KEY
///
/// Only the anon/publishable key belongs in the app. The service_role key
/// bypasses Row Level Security and must NEVER ship in a client build.
/// When the defines are absent the app still runs in an honest empty mode:
/// every list shows its empty state and nothing is invented.
class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get hasBackend =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// Sister platform for artisan/services cross-promotion.
  static const oracleOgUrl = 'https://oracleogproconnect.com.ng';

  static const supportedLanguages = ['en', 'yo', 'ig', 'ha'];
}

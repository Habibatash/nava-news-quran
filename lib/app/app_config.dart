class AppConfig {
  AppConfig._();

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Native callback used by Supabase email confirmation and recovery links.
  static const authRedirectUrl = 'com.nava.newsapp://auth-callback/';

  static bool supabaseInitialized = false;

  static bool get hasSupabaseCredentials =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}

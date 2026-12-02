class AppConfig {
  AppConfig._();

  static const _supabaseUrlFromBuild = String.fromEnvironment('SUPABASE_URL');
  static const _supabaseKeyFromBuild = String.fromEnvironment('SUPABASE_ANON_KEY');

  static String get supabaseUrl => normalizeCredential(_supabaseUrlFromBuild);
  static String get supabaseAnonKey => normalizeCredential(_supabaseKeyFromBuild);

  /// Native callback used by Supabase email confirmation and recovery links.
  static const authRedirectUrl = 'com.nava.newsapp://auth-callback/';

  static bool passwordRecoveryPending = false;
  static bool supabaseInitialized = false;
  static String? supabaseStartupIssue;

  static bool get hasSupabaseCredentials =>
      validateCredentials(url: supabaseUrl, key: supabaseAnonKey) == null;

  /// Removes accidental surrounding whitespace or one pair of copied quotes.
  /// Secret values themselves are never logged or displayed by this helper.
  static String normalizeCredential(String value) {
    var normalized = value.trim();
    if (normalized.length >= 2) {
      final first = normalized[0];
      final last = normalized[normalized.length - 1];
      if ((first == "'" && last == "'") || (first == '"' && last == '"')) {
        normalized = normalized.substring(1, normalized.length - 1).trim();
      }
    }
    return normalized;
  }

  /// Returns a localized issue key, or null when the pair is well-formed.
  static String? validateCredentials({
    required String url,
    required String key,
  }) {
    final cleanUrl = normalizeCredential(url);
    final cleanKey = normalizeCredential(key);

    if (cleanUrl.isEmpty) return 'backend_missing_url';
    if (cleanKey.isEmpty) return 'backend_missing_key';

    final uri = Uri.tryParse(cleanUrl);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return 'backend_invalid_url';
    }

    // Supabase client apps must use a publishable key or the legacy anon JWT.
    // Never accept a server-only secret/service_role key in a mobile app.
    if (cleanKey.startsWith('sb_secret_') ||
        !(cleanKey.startsWith('sb_publishable_') || cleanKey.startsWith('eyJ'))) {
      return 'backend_invalid_key';
    }

    return null;
  }
}

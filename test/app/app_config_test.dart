import 'package:flutter_test/flutter_test.dart';

import '../../lib/app/app_config.dart';

void main() {
  test('NAVA auth callback uses the registered native deep link', () {
    expect(AppConfig.authRedirectUrl, 'com.nava.newsapp://auth-callback/');
  });

  test('normalizes whitespace and surrounding copied quotes', () {
    expect(
      AppConfig.normalizeCredential("  'https://demo.supabase.co'  "),
      'https://demo.supabase.co',
    );
    expect(
      AppConfig.normalizeCredential('"sb_publishable_example"'),
      'sb_publishable_example',
    );
  });

  test('requires the Supabase project URL', () {
    expect(
      AppConfig.validateCredentials(url: '', key: 'sb_publishable_example'),
      'backend_missing_url',
    );
  });

  test('requires a publishable key', () {
    expect(
      AppConfig.validateCredentials(url: 'https://demo.supabase.co', key: ''),
      'backend_missing_key',
    );
  });

  test('rejects non-HTTPS project URLs', () {
    expect(
      AppConfig.validateCredentials(url: 'http://demo.supabase.co', key: 'sb_publishable_example'),
      'backend_invalid_url',
    );
  });

  test('accepts a valid HTTPS URL and publishable key', () {
    expect(
      AppConfig.validateCredentials(url: 'https://demo.supabase.co', key: 'sb_publishable_example'),
      isNull,
    );
  });

  test('accepts the legacy anon JWT key format', () {
    expect(
      AppConfig.validateCredentials(url: 'https://demo.supabase.co', key: 'eyJlegacyAnonKey'),
      isNull,
    );
  });

  test('rejects a server-only secret key in a mobile app', () {
    expect(
      AppConfig.validateCredentials(url: 'https://demo.supabase.co', key: 'sb_secret_do_not_use'),
      'backend_invalid_key',
    );
  });
}

import 'package:flutter_test/flutter_test.dart';

import '../../lib/app/app_config.dart';

void main() {
  test('NAVA auth callback uses the registered native deep link', () {
    expect(AppConfig.authRedirectUrl, 'com.nava.newsapp://auth-callback/');
  });
}

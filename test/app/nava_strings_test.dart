import 'package:flutter_test/flutter_test.dart';

import '../../lib/l10n/nava_strings.dart';

void main() {
  test('missing translations fall back to Pashto', () {
    expect(NavaStrings('ps').get('retry'), 'بیا هڅه');
  });

  test('login errors are translated into Pashto', () {
    expect(
      NavaStrings('ps').errorMessage(Exception('Invalid login credentials')),
      'برېښنالیک یا پټنوم ناسم دی.',
    );
  });

  test('Supabase default SMTP authorization failures are explained', () {
    expect(
      NavaStrings('en').errorMessage(Exception('email_address_not_authorized')),
      contains('custom SMTP'),
    );
  });

  test('Supabase email rate limits are explained', () {
    expect(
      NavaStrings('ps').errorMessage(Exception('over_email_send_rate_limit')),
      contains('لږ وروسته'),
    );
  });

  test('network failures show a friendly message', () {
    expect(
      NavaStrings('ps').errorMessage(Exception('SocketException: failed host lookup')),
      'انټرنېټ یا سرور ته اړیکه ټینګه نه شوه. اړیکه وګورئ او بیا هڅه وکړئ.',
    );
  });

  test('other supported languages keep their local error message', () {
    expect(
      NavaStrings('en').errorMessage(Exception('Invalid login credentials')),
      'The email or password is incorrect.',
    );
  });
}

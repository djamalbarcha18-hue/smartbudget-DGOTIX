import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/features/settings/presentation/settings_page.dart';
import 'package:smartbudget/features/shell/account_menu.dart';

void main() {
  group('masked e-mail in the account menu', () {
    test('only the first letters of the handle are shown, then the domain',
        () {
      expect(maskEmail('helloticno99@gmail.com'), 'he•••@gmail.com');
      expect(maskEmail('  helloticno99@gmail.com '), 'he•••@gmail.com');
    });

    test('the handle taken from the e-mail never appears', () {
      const String email = 'helloticno99@gmail.com';
      expect(maskEmail(email).contains('helloticno99'), isFalse);
      expect(maskEmail(email).contains('ticno'), isFalse);
    });

    test('short handles keep a single letter', () {
      expect(maskEmail('ab@x.io'), 'a•••@x.io');
      expect(maskEmail('abc@x.io'), 'a•••@x.io');
      expect(maskEmail('a@x.io'), 'a•••@x.io');
    });

    test('non-Latin handles are cut by letter, not by byte', () {
      expect(maskEmail('جمال123@mail.dz'), 'جم•••@mail.dz');
    });

    test('something that is not an address shows only dots', () {
      expect(maskEmail(''), '•••');
      expect(maskEmail('no-at-sign'), '•••');
      expect(maskEmail('@domain.com'), '•••');
    });
  });

  test('the security link opens the existing settings section', () {
    expect(accountSettingsRoute, '/settings');
    expect(Uri.parse(accountSecurityRoute).path, '/settings');
    expect(Uri.parse(accountSecurityRoute).queryParameters['section'],
        SettingsPage.securitySection);
  });
}

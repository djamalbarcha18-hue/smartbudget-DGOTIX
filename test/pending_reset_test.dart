import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/design_system/theme/ds_theme.dart';
import 'package:smartbudget/features/auth/application/pending_reset.dart';
import 'package:smartbudget/features/auth/presentation/forgot_password_page.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

Widget _app(Widget child) => ProviderScope(
      child: MaterialApp(
        locale: const Locale('en'),
        theme: DsTheme.light(),
        localizationsDelegates: const <LocalizationsDelegate<Object>>[
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  group('PendingReset', () {
    test('keeps the address for the life of the code', () async {
      final DateTime t0 = DateTime(2026, 11, 28, 16);
      await PendingReset.save(' a@b.com ', now: t0);
      expect(await PendingReset.load(now: t0.add(const Duration(minutes: 14))),
          'a@b.com');
    });

    test('forgets it once the code has expired', () async {
      final DateTime t0 = DateTime(2026, 11, 28, 16);
      await PendingReset.save('a@b.com', now: t0);
      expect(await PendingReset.load(now: t0.add(const Duration(minutes: 16))),
          isNull);
      // Expired entries are removed, not kept around.
      expect(await PendingReset.load(now: t0), isNull);
    });

    test('clear removes it', () async {
      await PendingReset.save('a@b.com');
      await PendingReset.clear();
      expect(await PendingReset.load(), isNull);
    });

    test('stores no code or password, only the address and the time',
        () async {
      await PendingReset.save('a@b.com');
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String raw = prefs.getString('sb_pending_reset')!;
      expect(raw, contains('a@b.com'));
      expect(raw, isNot(contains('code')));
      expect(raw, isNot(contains('password')));
    });
  });

  testWidgets('reopens on the code step after the app was closed',
      (WidgetTester tester) async {
    await tester.runAsync(() => PendingReset.save('friend@gmail.com'));
    await tester.pumpWidget(_app(const ForgotPasswordPage()));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    final AppLocalizations l = await AppLocalizations.delegate
        .load(const Locale('en'));
    expect(find.text(l.authCodeTitle), findsWidgets);
    expect(find.text(l.authCodeSubtitle('friend@gmail.com')), findsOneWidget);
  });

  testWidgets('"I already have a code" skips to the code step without a new '
      'email', (WidgetTester tester) async {
    await tester.pumpWidget(_app(const ForgotPasswordPage()));
    await tester.pumpAndSettle();
    final AppLocalizations l = await AppLocalizations.delegate
        .load(const Locale('en'));
    await tester.enterText(find.byType(TextFormField).first, 'me@gmail.com');
    await tester.tap(find.byKey(const Key('auth-have-code')));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.text(l.authCodeSubtitle('me@gmail.com')), findsOneWidget);
    expect(await tester.runAsync(PendingReset.load), 'me@gmail.com');
  });
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/localization/fallback_localizations.dart';
import 'package:smartbudget/core/router/app_router.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_glass.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget body) =>
      tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            ...AppLocalizations.localizationsDelegates,
            ...fallbackLocalizationsDelegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(extensions: const <ThemeExtension<dynamic>>[
            DsColors.light,
            DsGlass.light,
          ]),
          home: Scaffold(body: body),
        ),
      ));

  testWidgets('a page whose code never came says so and reloads, never blank',
      (WidgetTester tester) async {
    int reloads = 0;
    await pump(
        tester,
        deferredPage(
            AsyncSnapshot<void>.withError(ConnectionState.done, 'gone'),
            () => const Text('page'),
            onReload: () => reloads++));
    await tester.pump();
    expect(find.text('page'), findsNothing);
    expect(find.text("Couldn't load. Check your connection and try again."),
        findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(reloads, 1);
  });

  testWidgets('its code is here: the page', (WidgetTester tester) async {
    await pump(
        tester,
        deferredPage(const AsyncSnapshot<void>.withData(ConnectionState.done, null),
            () => const Text('page')));
    await tester.pump();
    expect(find.text('page'), findsOneWidget);
  });

  test('the deploy names the code parts after the build, and keeps only its own', () {
    final String sw = File('web/sw.js').readAsStringSync();
    final String finish = File('tool/finish_web_build.sh').readAsStringSync();
    expect(sw.split('const PARTS = [];').length - 1, 1);
    expect(finish, contains('const PARTS = [];'));
    expect(finish, contains(r'$BUILD_ID.part.js'));
    expect(sw, contains("path.endsWith('.part.js')"));
  });
}

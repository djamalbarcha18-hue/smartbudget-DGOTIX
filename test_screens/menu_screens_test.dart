// ignore_for_file: invalid_use_of_visible_for_testing_member
// Screenshots of the side menu ordered by how often features are used, for
// review before "publish". Not part of the normal test run (screenshots.yml).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/l10n/latin_digits.dart';
import 'package:smartbudget/design_system/theme/ds_theme.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/shell/nav_sidebar.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

Future<void> _loadFonts() async {
  final List<dynamic> manifest = json.decode(
      await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final dynamic f in manifest) {
    final FontLoader loader = FontLoader(f['family'] as String);
    for (final dynamic a in f['fonts'] as List<dynamic>) {
      loader.addFont(rootBundle.load(a['asset'] as String));
    }
    await loader.load();
  }
}

ThemeData _theme(Locale locale, {required bool dark}) {
  final AppLang lang = locale.languageCode == 'ar' ? AppLang.ar : AppLang.en;
  final ThemeData t =
      dark ? DsTheme.dark(lang: lang) : DsTheme.light(lang: lang);
  return t.copyWith(
    textTheme: t.textTheme
        .apply(fontFamily: 'SbPlexArabic', fontFamilyFallback: <String>['SbInter']),
  );
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    LatinDigits.enforce();
    await _loadFonts();
  });

  for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
    for (final bool dark in const <bool>[false, true]) {
      final String name =
          'menu_${locale.languageCode}_${dark ? 'dark' : 'light'}';
      testWidgets(name, (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        SharedPreferences.setMockInitialValues(<String, Object>{});
        await tester.pumpWidget(ProviderScope(
          overrides: <Override>[
            currentAccountIdProvider.overrideWithValue('preview'),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: locale,
            localizationsDelegates: const <LocalizationsDelegate<Object>>[
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            theme: _theme(locale, dark: dark),
            home: Scaffold(
              body: Align(
                alignment: AlignmentDirectional.centerStart,
                child: NavSidebar(
                  currentRoute: '/dashboard',
                  onSelect: (_) {},
                  width: 288,
                ),
              ),
            ),
          ),
        ));
        await tester.runAsync(() =>
            Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(seconds: 1));
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/$name.png'));
      });
    }
  }
}

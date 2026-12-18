// ignore_for_file: invalid_use_of_visible_for_testing_member
// Screenshots of the settings list and one of its areas, for review.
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
import 'package:smartbudget/features/billing/application/entitlement_controller.dart';
import 'package:smartbudget/features/billing/domain/plan.dart';
import 'package:smartbudget/features/referrals/application/referrals_controller.dart';
import 'package:smartbudget/features/referrals/data/referral_service.dart';
import 'package:smartbudget/features/settings/presentation/settings_page.dart';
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

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    LatinDigits.enforce();
    await _loadFonts();
  });

  for (final SettingsArea? area in <SettingsArea?>[
    null,
    SettingsArea.appearance,
    SettingsArea.categories,
    SettingsArea.security,
    SettingsArea.account,
  ]) {
    final String name = 'settings_${area?.name ?? 'list'}_ar';
    testWidgets(name, (WidgetTester tester) async {
      // The account area runs long: invite card, then sign out and delete.
      tester.view.physicalSize = Size(
          1080, area == SettingsArea.account ? 3900 : 2600);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues(
          <String, Object>{'sb_base_currency': 'EUR'});
      await tester.pumpWidget(ProviderScope(
        overrides: <Override>[
          currentAccountIdProvider.overrideWithValue('preview'),
          effectivePlanProvider.overrideWithValue(Plan.free),
          // A signed-in member with one friend so far: the whole invite card.
          referralCodeProvider.overrideWith((Ref ref) async => 'AB23CD45'),
          referralProgressProvider.overrideWith((Ref ref) async =>
              const ReferralProgress(joined: 1, activated: 1)),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          localizationsDelegates: const <LocalizationsDelegate<Object>>[
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: DsTheme.light(lang: AppLang.ar).copyWith(
              textTheme: DsTheme.light(lang: AppLang.ar).textTheme.apply(
                  fontFamily: 'SbPlexArabic',
                  fontFamilyFallback: <String>['SbInter'])),
          home: Scaffold(body: SettingsPage(area: area)),
        ),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
    });
  }

  testWidgets('settings_search_ar', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(
        <String, Object>{'sb_base_currency': 'EUR'});
    await tester.pumpWidget(ProviderScope(
      overrides: <Override>[
        currentAccountIdProvider.overrideWithValue('preview'),
        effectivePlanProvider.overrideWithValue(Plan.free),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        localizationsDelegates: const <LocalizationsDelegate<Object>>[
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DsTheme.light(lang: AppLang.ar).copyWith(
            textTheme: DsTheme.light(lang: AppLang.ar).textTheme.apply(
                fontFamily: 'SbPlexArabic',
                fontFamilyFallback: <String>['SbInter'])),
        home: const Scaffold(body: SettingsPage()),
      ),
    ));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('settings-search')));
    await tester.pumpAndSettle();
    // "نسخة": backup, export and import, all in data and sync.
    await tester.enterText(find.byType(TextField), 'نسخة');
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/settings_search_ar.png'));
  });
}

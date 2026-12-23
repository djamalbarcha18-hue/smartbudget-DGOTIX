// ignore_for_file: invalid_use_of_visible_for_testing_member
// Screenshots of what the Google Play app shows about Pro, for review. The
// locked-feature sheet needs the store build settings:
//   flutter test test_screens/store_pro_screens_test.dart --update-goldens \
//     --dart-define=STORE_BUILD=true --dart-define=BETA_ALL_ACCESS=false
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show debugDisableShadows;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/l10n/latin_digits.dart';
import 'package:smartbudget/design_system/theme/ds_theme.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/billing/application/entitlement_controller.dart';
import 'package:smartbudget/features/billing/domain/entitlement.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/domain/feature_gate.dart';
import 'package:smartbudget/features/billing/domain/plan.dart';
import 'package:smartbudget/features/billing/presentation/store_pro_page.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';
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

Widget _app(Widget home, {bool dark = false, AppLang lang = AppLang.ar}) {
  final ThemeData base =
      dark ? DsTheme.dark(lang: lang) : DsTheme.light(lang: lang);
  return ProviderScope(
    overrides: <Override>[
      effectivePlanProvider.overrideWithValue(Plan.free),
      remoteEntitlementProvider
          .overrideWith((Ref ref) async => Entitlement.free),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: Locale(lang.name),
      localizationsDelegates: const <LocalizationsDelegate<Object>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: base.copyWith(
          textTheme: base.textTheme.apply(
              fontFamily: 'SbPlexArabic',
              fontFamilyFallback: <String>['SbInter'])),
      home: Scaffold(body: home),
    ),
  );
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    LatinDigits.enforce();
    await _loadFonts();
  });

  for (final (String name, bool dark, AppLang lang) in <(String, bool, AppLang)>[
    ('store_pro_page_ar', false, AppLang.ar),
    ('store_pro_page_dark_ar', true, AppLang.ar),
    ('store_pro_page_de', false, AppLang.de),
  ]) {
    testWidgets(name, (WidgetTester tester) async {
      // Real, soft shadows (tests draw them as solid blocks).
      debugDisableShadows = false;
      tester.view.physicalSize = const Size(1080, 3120);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await tester.pumpWidget(_app(
          const SingleChildScrollView(
              padding: EdgeInsets.all(DsSpacing.lg), child: StoreProContent()),
          dark: dark,
          lang: lang));
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
      debugDisableShadows = true;
    });
  }

  testWidgets('store_pro_locked_ar', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 1900);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(_app(Builder(
        builder: (BuildContext context) => TextButton(
            onPressed: () => UpgradeSheet.show(context,
                FeatureGate.evaluate(Feature.healthDetails, plan: Plan.free)),
            child: const Text('·')))));
    await tester.tap(find.byType(TextButton));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/store_pro_locked_ar.png'));
  }, skip: !AppEnv.storeFreeMode);
}

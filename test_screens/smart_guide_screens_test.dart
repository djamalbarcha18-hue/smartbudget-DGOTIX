// ignore_for_file: invalid_use_of_visible_for_testing_member
// Screenshots of the guided tour with Jo, for review.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/l10n/latin_digits.dart';
import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/design_system/theme/ds_theme.dart';
import 'package:smartbudget/features/smart_guide/application/smart_guide_controller.dart';
import 'package:smartbudget/features/smart_guide/domain/smart_guide.dart';
import 'package:smartbudget/features/smart_guide/presentation/smart_guide_layer.dart';
import 'package:smartbudget/features/smart_guide/presentation/smart_guide_target.dart';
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

Widget _box(String text, {double h = 56, Color? color}) => Container(
      height: h,
      alignment: Alignment.center,
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color ?? const Color(0xFFE8EEF8),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(text),
    );

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    LatinDigits.enforce();
    await _loadFonts();
    SmartGuideLayer.live = false;
  });

  for (final String lang in <String>['ar', 'en', 'fr']) {
  testWidgets('guide $lang', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{
      SmartGuideController.prefsKey: true,
      'sb_base_currency': 'DZD',
    });

    final GoRouter router = GoRouter(
      initialLocation: '/dashboard',
      routes: <RouteBase>[
        ShellRoute(
          builder: (BuildContext context, GoRouterState state, Widget child) =>
              Scaffold(
            body: SafeArea(
              child: Stack(children: <Widget>[
                Positioned.fill(
                  child: Column(children: <Widget>[
                    Row(children: <Widget>[
                      SmartGuideTarget(
                          anchor: GuideAnchor.navMenu,
                          child: SizedBox(
                              width: 64, child: _box('DG', h: 44))),
                      const Spacer(),
                      SmartGuideTarget(
                          anchor: GuideAnchor.currencyChip,
                          child: SizedBox(
                              width: 90, child: _box('DZD', h: 40))),
                      SmartGuideTarget(
                          anchor: GuideAnchor.accountMenu,
                          child: SizedBox(
                              width: 56, child: _box('👤', h: 44))),
                    ]),
                    Expanded(child: child),
                  ]),
                ),
                Positioned.fill(child: SmartGuideLayer(route: state.uri.path)),
              ]),
            ),
          ),
          routes: <RouteBase>[
            GoRoute(
              path: '/dashboard',
              builder: (BuildContext context, GoRouterState state) => Stack(
                children: <Widget>[
                  ListView(children: <Widget>[
                    SmartGuideTarget(
                        anchor: GuideAnchor.homeTabs,
                        child: _box('الرئيسية | الأداء', h: 44)),
                    SmartGuideTarget(
                        anchor: GuideAnchor.dashboardKpis,
                        child: _box('بطاقة الشهر',
                            h: 260, color: const Color(0xFF0B2A55))),
                    _box('…', h: 200),
                    SmartGuideTarget(
                        anchor: GuideAnchor.shortcuts,
                        child: _box('اختصارات', h: 110)),
                  ]),
                  PositionedDirectional(
                    end: 20,
                    bottom: 20,
                    child: SmartGuideTarget(
                      anchor: GuideAnchor.addButton,
                      child: FloatingActionButton(
                          onPressed: () {}, child: const Icon(Icons.add)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    late WidgetRef refOut;
    await tester.pumpWidget(ProviderScope(
      child: Consumer(builder: (BuildContext context, WidgetRef ref, _) {
        refOut = ref;
        return MaterialApp.router(
          debugShowCheckedModeBanner: false,
          locale: Locale(lang),
          localizationsDelegates: const <LocalizationsDelegate<Object>>[
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: DsTheme.light(lang: AppLang.fromCode(lang)).copyWith(
              textTheme: DsTheme.light().textTheme.apply(
                  fontFamily: 'SbPlexArabic',
                  fontFamilyFallback: <String>['SbInter'])),
          routerConfig: router,
        );
      }),
    ));
    await tester.runAsync(() async {
      final BuildContext ctx = tester.element(find.byType(Scaffold).first);
      for (final GuideStepId id in GuideStepId.values) {
        await precacheImage(
            AssetImage(BrandAssets.owlPose(guideStepPose(id))), ctx);
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();

    refOut.read(smartGuideProvider.notifier).start();
    await tester.pumpAndSettle();
    for (int i = 0; i < kSmartGuideSteps.length; i++) {
      if (i > 0) {
        refOut.read(smartGuideProvider.notifier).next();
        await tester.pumpAndSettle();
      }
      if ((lang == 'ar' ? <int>{0, 1, 3, 4, 7, 8} : <int>{4}).contains(i)) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump();
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/guide_${lang}_${i + 1}.png'));
      }
    }
  });
  }
}

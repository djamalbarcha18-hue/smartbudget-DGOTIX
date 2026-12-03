// ignore_for_file: invalid_use_of_visible_for_testing_member
// Pictures of the Digital Store's savings cards (screen and PDF), for review
// before "publish". Not part of the normal test run: the Screenshots
// workflow runs `flutter test test_screens --update-goldens` and uploads the
// PNGs and the sample PDFs.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/l10n/latin_digits.dart';
import 'package:smartbudget/core/money/currency.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/design_system/theme/ds_theme.dart';
import 'package:smartbudget/features/digital_store/presentation/digital_store_page.dart';
import 'package:smartbudget/features/digital_store/prints/data/print_files.dart';
import 'package:smartbudget/features/digital_store/prints/data/print_pdf.dart';
import 'package:smartbudget/features/digital_store/prints/data/sticker_svg.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_themes.dart';
import 'package:smartbudget/features/digital_store/prints/domain/print_design.dart';
import 'package:smartbudget/features/digital_store/prints/presentation/prints_studio_page.dart';
import 'package:smartbudget/features/digital_store/savings_jars/data/jar_card_pdf.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_allocator.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_card.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_cells.dart';
import 'package:smartbudget/features/digital_store/savings_jars/presentation/cell_painter.dart';
import 'package:smartbudget/features/digital_store/savings_jars/presentation/jar_card_view.dart';
import 'package:smartbudget/features/digital_store/savings_jars/presentation/jar_studio_page.dart';
import 'package:smartbudget/features/reports/data/report_fonts.dart';
import 'package:smartbudget/features/share/domain/share_qr.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

class _Dzd extends BaseCurrencyController {
  @override
  String build() => 'DZD';
}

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

ThemeData _theme(AppLang lang, {bool dark = false}) {
  final ThemeData t =
      dark ? DsTheme.dark(lang: lang) : DsTheme.light(lang: lang);
  return t.copyWith(
    textTheme: t.textTheme.apply(
        fontFamily: lang.naskh ? 'SbNaskh' : 'SbTajawal',
        fontFamilyFallback: <String>['SbTajawal', 'SbInter']),
  );
}

Widget _app(Locale locale, Widget home, {bool dark = false}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      localizationsDelegates: const <LocalizationsDelegate<Object>>[
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: _theme(AppLang.fromCode(locale.languageCode), dark: dark),
      home: home,
    );

/// A sample card, with [ticked] jars saved.
JarCard _sample({
  required String theme,
  required String code,
  required int units,
  required int count,
  required String lang,
  JarSplit split = JarSplit.equal,
  List<int> ticked = const <int>[],
  int? accent,
  bool landscape = false,
  String name = '',
  int? jarMm,
  JarGoal goal = JarGoal.none,
  JarCellShape? shape,
  String goalText = '',
}) {
  JarCard c = JarCard.create(
    id: 'jar-$theme-$lang',
    name: name,
    currencyCode: code,
    targetMinor: units * Currencies.byCode(code).minorPerUnit,
    count: count,
    split: split,
    seed: 2026,
    now: DateTime(2026, 12, 2),
    themeId: theme,
    jarMm: jarMm,
  );
  for (final int i in ticked) {
    c = c.toggle(i, DateTime(2026, 12, 2));
  }
  return c.copyWith(
      goal: goal,
      goalText: goalText,
      shape: shape,
      lang: lang,
      accent: accent,
      landscape: landscape,
      owner: lang == 'ar' ? 'سارة' : '',
      note: lang == 'ar' ? 'سيارة العائلة' : '');
}

final List<(String, JarCard)> _cards = <(String, JarCard)>[
  ('1_blue_ar', _sample(theme: 'classicBlue', code: 'DZD', units: 10000000,
      count: 100, lang: 'ar', ticked: <int>[0, 1, 2, 3, 10, 11, 42])),
  ('0_blue_ar_1cm', _sample(theme: 'classicBlue', code: 'DZD', units: 10000000,
      count: 100, lang: 'ar', jarMm: 10, goal: JarGoal.car)),
  ('0_dark_en_pen', _sample(theme: 'premiumDark', code: 'USD', units: 2000,
      count: 50, lang: 'en', jarMm: 10, goal: JarGoal.travel)),
  ('0_kids_ar_coin', _sample(theme: 'kids', code: 'DZD', units: 20000,
      count: 50, lang: 'ar', jarMm: 10, goal: JarGoal.other,
      goalText: 'دراجة نارية')),
  ('0_green_fr_jar', _sample(theme: 'greenGrowth', code: 'EUR', units: 3000,
      count: 50, lang: 'fr', jarMm: 10, goal: JarGoal.house)),
  ('0_pink_ar_1cm_25', _sample(theme: 'pink', code: 'DZD', units: 50000,
      count: 25, lang: 'ar', jarMm: 10, goal: JarGoal.wedding)),
  ('0_usd_en_1cm', _sample(theme: 'classicBlue', code: 'USD', units: 1000,
          count: 50, lang: 'en', jarMm: 10)
      .regroup(
          build: JarBuild.perJar,
          groups: const <JarGroup>[JarGroup(20 * 100, 50)],
          now: DateTime(2026, 12, 2))),
  ('0_eur_fr_1cm', _sample(theme: 'dgotix', code: 'EUR', units: 2000,
          count: 50, lang: 'fr', jarMm: 10)
      .regroup(
          build: JarBuild.mix,
          groups: const <JarGroup>[
            JarGroup(5 * 100, 20),
            JarGroup(10 * 100, 20),
            JarGroup(20 * 100, 20),
            JarGroup(50 * 100, 14),
          ],
          order: JarOrder.mixed,
          now: DateTime(2026, 12, 2))),
  ('0_eur_ar_1cm_pink', _sample(theme: 'pink', code: 'EUR', units: 1000,
      count: 50, lang: 'ar', jarMm: 10)),
  ('2_pink_ar', _sample(theme: 'pink', code: 'DZD', units: 1000000,
      count: 50, lang: 'ar', split: JarSplit.varied,
      ticked: <int>[0, 4, 9, 17, 23])),
  ('3_dark_en', _sample(theme: 'premiumDark', code: 'USD', units: 1000,
      count: 25, lang: 'en', ticked: <int>[0, 1, 2])),
  ('4_dgotix_fr_landscape', _sample(theme: 'dgotix', code: 'EUR', units: 5000,
      count: 100, lang: 'fr', split: JarSplit.varied, landscape: true,
      name: 'Vacances d’été')),
  ('5_kids_es', _sample(theme: 'kids', code: 'GBP', units: 500, count: 25,
      lang: 'es', ticked: <int>[2, 3])),
  ('6_green_tr', _sample(theme: 'greenGrowth', code: 'TRY', units: 200000,
      count: 50, lang: 'tr')),
  ('7_white_ur', _sample(theme: 'minimalWhite', code: 'SAR',
      units: 100000, count: 100, lang: 'ur')),
  ('8_pink_teal_ar', _sample(theme: 'pink', code: 'AED', units: 50000,
      count: 100, lang: 'ar', accent: 0xFF0D9488, ticked: <int>[5, 6])),
  ('9_mix_dzd_ar', _sample(theme: 'dgotix', code: 'DZD', units: 100000,
          count: 50, lang: 'ar', ticked: <int>[0, 1, 2])
      .regroup(
          build: JarBuild.mix,
          groups: const <JarGroup>[
            JarGroup(500 * 100, 10),
            JarGroup(1000 * 100, 20),
            JarGroup(2000 * 100, 10),
          ],
          order: JarOrder.mixed,
          now: DateTime(2026, 12, 2))),
];

Future<Uint8List> _pdf(JarCard c) async {
  final AppLang lang = AppLang.fromCode(c.lang!);
  final ReportFontSet faces =
      ReportFonts.forLanguage(lang, currencySymbol: c.currency.symbol);
  pw.Font open(String p) =>
      pw.Font.ttf(ByteData.view(File(p).readAsBytesSync().buffer));
  return JarCardPdf.build(
    c,
    jarTextsOf(c, lang),
    base: open(faces.base),
    bold: open(faces.bold),
    fallback: <pw.Font>[for (final String p in faces.fallback) open(p)],
    art: JarPdfArt(
      logoSvg: File(BrandAssets.dgotixColored).readAsStringSync(),
      logoMonoSvg: File(BrandAssets.dgotixMono).readAsStringSync(),
      owlPng: File(BrandAssets.owlSaver).readAsBytesSync(),
      qrSvg: ShareQr.svg('https://smartbudget.dgotix.com/'),
    ),
  );
}

Future<Uint8List> _printPdf(PrintDesign d, AppLang lang) async {
  final ReportFontSet faces = ReportFonts.forLanguage(lang);
  pw.Font open(String p) =>
      pw.Font.ttf(ByteData.view(File(p).readAsBytesSync().buffer));
  return PrintPdf.build(
    d,
    printTextsOf(lang),
    base: open(faces.base),
    bold: open(faces.bold),
    fallback: <pw.Font>[for (final String p in faces.fallback) open(p)],
    art: PrintArt(
      logoSvg: File(BrandAssets.dgotixColored).readAsStringSync(),
      logoMonoSvg: File(BrandAssets.dgotixMono).readAsStringSync(),
      owlPng: File(BrandAssets.owlHero).readAsBytesSync(),
      qrSvg: ShareQr.svg('https://smartbudget.dgotix.com/'),
      poses: <OwlPose, Uint8List>{
        for (final OwlPose p in d.poses)
          p: File(p.asset(logo: d.owlLogo)).readAsBytesSync(),
      },
    ),
    sheetNote: printSheetNote(d, lang),
  );
}

/// Sample owl prints: (file name, design, language).
final List<(String, PrintDesign, AppLang)> _prints =
    <(String, PrintDesign, AppLang)>[
  ('stickers_ar', const PrintDesign(islamic: true), AppLang.ar),
  ('stickers_fr_pink', const PrintDesign(themeId: 'pink', stickerMm: 30),
      AppLang.fr),
  ('labels_ar', const PrintDesign(format: PrintFormat.labels, name: 'أمين'),
      AppLang.ar),
  ('labels_en_green',
      const PrintDesign(format: PrintFormat.labels, themeId: 'greenGrowth'),
      AppLang.en),
  ('bookmarks_ar',
      const PrintDesign(format: PrintFormat.bookmarks, themeId: 'dgotix'),
      AppLang.ar),
  ('mug_ar', const PrintDesign(format: PrintFormat.mug, name: 'أمين'),
      AppLang.ar),
  ('mug_en_dark',
      const PrintDesign(format: PrintFormat.mug, themeId: 'premiumDark', phrase: 1),
      AppLang.en),
  ('phone_ar', const PrintDesign(format: PrintFormat.phone, name: 'سارة', themeId: 'pink', phrase: 4),
      AppLang.ar),
];

/// Lets the owl picture and the SVG logos finish loading, then settles.
Future<void> _settleImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final Element e in find.byType(Image).evaluate()) {
      final Image img = e.widget as Image;
      await precacheImage(img.image, e);
    }
    await Future<void>.delayed(const Duration(milliseconds: 400));
  });
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    LatinDigits.enforce();
    await _loadFonts();
  });

  for (final (String name, JarCard card) in _cards) {
    testWidgets('card $name', (WidgetTester tester) async {
      final double w = card.landscape ? 1684 : 1190;
      final double h = card.landscape ? 1190 : 1684;
      tester.view.physicalSize = Size(w, h);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final AppLang lang = AppLang.fromCode(card.lang!);
      await tester.pumpWidget(_app(
          Locale(lang.code),
          Scaffold(
            backgroundColor: Colors.white,
            body: JarCardView(card: card, texts: jarTextsOf(card, lang)),
          )));
      await _settleImages(tester);
      await expectLater(find.byType(JarCardView),
          matchesGoldenFile('goldens/store_$name.png'));

      // The same card as a PDF, for printing tests.
      final Uint8List bytes = (await tester.runAsync(() => _pdf(card)))!;
      await tester.runAsync(() async {
        final File f = File('test_screens/goldens/store_$name.pdf');
        await f.parent.create(recursive: true);
        await f.writeAsBytes(bytes);
      });
    });
  }

  testWidgets('goal icons', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 760);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(
        const Locale('ar'),
        Scaffold(
          backgroundColor: const Color(0xFF1D4ED8),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 14,
              runSpacing: 14,
              children: <Widget>[
                for (final JarGoal g in JarGoal.values)
                  if (g != JarGoal.none)
                    Container(
                      width: 64,
                      height: 64,
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                          color: Colors.white, shape: BoxShape.circle),
                      child: CustomPaint(
                        painter: PiecesPainter(
                            g.art,
                            (InkRole r) => goalInk(r,
                                main: const Color(0xFF1D4ED8),
                                gold: const Color(0xFFFFC21A))),
                      ),
                    ),
              ],
            ),
          ),
        )));
    await tester.pumpAndSettle();
    await expectLater(
        find.byType(Scaffold), matchesGoldenFile('goldens/store_goals.png'));
  });

  for (final (String code, bool dark) in <(String, bool)>[
    ('ar', false),
    ('en', true),
    ('fr', false),
  ]) {
    testWidgets('studio $code', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1170, 6000);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final ProviderContainer c = ProviderContainer(overrides: <Override>[
        baseCurrencyProvider.overrideWith(_Dzd.new),
      ]);
      addTearDown(c.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: c,
        child: _app(
            Locale(code),
            const Scaffold(
                body: SafeArea(child: JarStudioPage(cardId: 'new'))),
            dark: dark),
      ));
      await _settleImages(tester);
      final AppLocalizations l = lookupAppLocalizations(Locale(code));
      // Each step of the wizard, then the free mix.
      for (int step = 0; step < 5; step++) {
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/store_studio_${code}_$step.png'));
        if (step == 1) {
          await tester.tap(find.text(l.jarBuildMix));
          await tester.pumpAndSettle();
          for (final String v in <String>['500', '2,000']) {
            await tester.tap(find.widgetWithText(ChoiceChip, v).first);
            await tester.pumpAndSettle();
          }
          await expectLater(find.byType(MaterialApp),
              matchesGoldenFile('goldens/store_studio_mix_$code.png'));
        }
        if (step < 4) {
          await tester.tap(find.text(l.jarNext));
          await _settleImages(tester);
        }
      }
    });
  }

  for (final (String name, PrintDesign d, AppLang lang) in _prints) {
    test('print $name', () async {
      final Uint8List bytes = await _printPdf(d, lang);
      final File f = File('test_screens/goldens/store_print_$name.pdf');
      await f.parent.create(recursive: true);
      await f.writeAsBytes(bytes);
    });
  }

  testWidgets('store home ar', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const Locale('ar'),
        const Scaffold(body: SafeArea(child: DigitalStorePage()))));
    await _settleImages(tester);
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/store_home_ar.png'));
  });

  testWidgets('prints studio ar', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 9000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const Locale('ar'),
        const Scaffold(body: SafeArea(child: PrintsStudioPage()))));
    // The sticker sheet's preview is drawn from the SVGs (the other
    // formats' PDF preview needs the browser; see the sample PDFs).
    for (int i = 0; i < 4; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)));
      await tester.pump(const Duration(milliseconds: 200));
    }
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/store_prints_studio_ar.png'));
  });

  // Sample sticker files: transparent PNGs drawn from the SVGs, a few SVGs,
  // and the GoodNotes sticker book.
  testWidgets('sticker files', (WidgetTester tester) async {
    final Uint8List owl = File(BrandAssets.owlHero).readAsBytesSync();
    final String qr = ShareQr.svg('https://smartbudget.dgotix.com/');
    const PrintDesign d = PrintDesign(islamic: true);
    final Map<OwlPose, Uint8List> poses = <OwlPose, Uint8List>{
      for (final OwlPose p in d.poses)
        p: File(p.asset(logo: true)).readAsBytesSync(),
    };
    await tester.runAsync(() async {
      for (final (String theme, AppLang lang) in <(String, AppLang)>[
        ('classicBlue', AppLang.ar),
        ('pink', AppLang.fr),
      ]) {
        final StickerSvg draw = StickerSvg(
            texts: printTextsOf(lang),
            theme: JarThemes.byId(theme),
            owlPng: owl,
            qrSvg: qr,
            poses: poses,
            fontFamily: PrintFiles.drawFont(lang),
            physicalSize: false);
        final StickerSvg file = StickerSvg(
            texts: printTextsOf(lang),
            theme: JarThemes.byId(theme),
            owlPng: owl,
            qrSvg: qr,
            fontFamily: PrintFiles.fileFonts(lang));
        for (final (String name, PrintPiece p) in StickerSvg.pieces(d)) {
          if (!<String>[
            'owl-hello',
            'owl-love',
            'owl-travel',
            'owl-megaphone',
            'brand-brandOwl',
            'brand-brandQr',
            'brand-brandWide',
            'goal-car',
            'goal-umrah',
            'goal-other',
            'envelope-rent',
            'envelope-food',
            'motivation-1',
            'milestone-50',
            'milestone-100',
          ].contains(name)) {
            continue;
          }
          final Uint8List png =
              await PrintFiles.toPng(draw.of(p), p.w, p.h, dpi: 150);
          await File('test_screens/goldens/store_sticker_${theme}_$name.png')
              .writeAsBytes(png);
          if (theme == 'classicBlue' && name.startsWith('goal-car')) {
            await File('test_screens/goldens/store_sticker_$name.svg')
                .writeAsString(file.of(p));
          }
        }
      }
      final ReportFontSet faces = ReportFonts.forLanguage(AppLang.ar);
      pw.Font open(String p) =>
          pw.Font.ttf(ByteData.view(File(p).readAsBytesSync().buffer));
      final Uint8List book = await PrintPdf.build(
        d,
        printTextsOf(AppLang.ar),
        base: open(faces.base),
        bold: open(faces.bold),
        fallback: <pw.Font>[for (final String p in faces.fallback) open(p)],
        art: PrintArt(
          logoSvg: File(BrandAssets.dgotixColored).readAsStringSync(),
          logoMonoSvg: File(BrandAssets.dgotixMono).readAsStringSync(),
          owlPng: owl,
          qrSvg: qr,
          poses: poses,
        ),
        sheetNote: 'دفتر ملصقات SmartBudget',
        digital: true,
      );
      await File('test_screens/goldens/store_print_goodnotes_ar.pdf')
          .writeAsBytes(book);
    });
  });
}

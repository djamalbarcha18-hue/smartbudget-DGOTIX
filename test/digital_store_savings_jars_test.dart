/// DGOTIX Digital Store · Savings Jars: the split always adds up to the
/// target, a card survives saving and reopening, and the PDF is made for
/// every paper, orientation and both reading directions.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/money/currency.dart';
import 'package:smartbudget/core/print/print_layout.dart';
import 'package:smartbudget/features/digital_store/savings_jars/data/jar_card_pdf.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_allocator.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_card.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_cells.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_denominations.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_layout.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_texts.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_themes.dart';
import 'package:smartbudget/features/reports/data/report_fonts.dart';
import 'package:smartbudget/features/share/domain/share_qr.dart';
import 'package:smartbudget/features/shell/nav_destinations.dart';

int _sum(List<int> xs) => xs.fold<int>(0, (int a, int b) => a + b);

int _per(String code) => Currencies.byCode(code).minorPerUnit;

List<int> _split(int units, int count, String code,
        {JarSplit mode = JarSplit.equal, int seed = 7}) =>
    JarAllocator.split(
      targetMinor: units * _per(code),
      count: count,
      minorPerUnit: _per(code),
      mode: mode,
      seed: seed,
    );

JarCard _card({
  int units = 10000000,
  int count = 100,
  String code = 'DZD',
  JarSplit split = JarSplit.equal,
}) =>
    JarCard.create(
      id: 'jar-test',
      name: 'تحدي 10 ملايين',
      currencyCode: code,
      targetMinor: units * _per(code),
      count: count,
      split: split,
      seed: 42,
      now: DateTime(2026, 12, 2),
    );

void main() {
  group('split', () {
    test('1. 10,000,000 DZD in 100 jars: 100,000 each, exact', () {
      final List<int> jars = _split(10000000, 100, 'DZD');
      expect(jars.length, 100);
      expect(jars.toSet(), <int>{100000 * 100});
      expect(_sum(jars), 10000000 * 100);
    });

    test('2. 1,000 USD in 25 jars: 40 each', () {
      final List<int> jars = _split(1000, 25, 'USD');
      expect(jars.toSet(), <int>{40 * 100});
      expect(_sum(jars), 1000 * 100);
    });

    test('3. a target that does not divide evenly still adds up exactly', () {
      for (final (int units, int n) in <(int, int)>[
        (999, 50),
        (73, 25),
        (1000003, 7),
        (12345, 33),
      ]) {
        final List<int> jars = _split(units, n, 'USD');
        expect(_sum(jars), units * 100, reason: '$units / $n');
        expect(jars.every((int j) => j > 0), isTrue);
        // Whole amounts: no cents appear from the split itself.
        expect(jars.where((int j) => j % 100 != 0), isEmpty,
            reason: '$units / $n');
      }
      // 999 in 50: 49 jars of 20 and one of 19.
      expect(_split(999, 50, 'USD').toSet(), <int>{2000, 1900});
    });

    test('4. varied amounts: round, different, and exact', () {
      final List<int> jars =
          _split(10000000, 100, 'DZD', mode: JarSplit.varied);
      expect(_sum(jars), 10000000 * 100);
      expect(jars.toSet().length, greaterThan(3));
      // Multiples of 10,000 DZD (the step for 100,000 a jar).
      expect(jars.where((int j) => j % (10000 * 100) != 0), isEmpty);
      // The same seed gives the same card; another seed reorders it.
      expect(_split(10000000, 100, 'DZD', mode: JarSplit.varied), jars);
      expect(
          _split(10000000, 100, 'DZD', mode: JarSplit.varied, seed: 99),
          isNot(jars));
    });

    test('varied jars are round for small targets too', () {
      // 5,000 EUR in 100 jars: steps of 5, never 13 or 38.
      final List<int> jars = _split(5000, 100, 'EUR', mode: JarSplit.varied);
      expect(_sum(jars), 5000 * 100);
      expect(jars.where((int j) => j % 500 != 0), isEmpty);
      expect(JarAllocator.variedStepFor(100000 * 100, 100), 10000 * 100);
      expect(JarAllocator.variedStepFor(40 * 100, 100), 5 * 100);
    });

    test('every count, currency and target adds up (sweep)', () {
      for (final String code in <String>['DZD', 'USD', 'KWD', 'JPY']) {
        if (!Currencies.isKnown(code)) continue;
        for (final int n in <int>[5, 25, 50, 77, 100, 200]) {
          for (final int units in <int>[n, n * 3 + 1, 98765, 10000000]) {
            for (final JarSplit mode in JarSplit.values) {
              final List<int> jars = _split(units, n, code, mode: mode);
              expect(jars.length, n);
              expect(_sum(jars), units * _per(code),
                  reason: '$code $units/$n $mode');
              expect(jars.every((int j) => j > 0), isTrue);
            }
          }
        }
      }
    });

    test('impossible splits say why', () {
      expect(JarAllocator.check(0, 25, 100), JarSplitError.noTarget);
      expect(JarAllocator.check(100000, 4, 100), JarSplitError.badCount);
      expect(JarAllocator.check(100000, 201, 100), JarSplitError.badCount);
      expect(JarAllocator.check(24 * 100, 25, 100), JarSplitError.tooSmall);
      expect(() => _split(10, 25, 'USD'), throwsA(isA<JarSplitException>()));
    });
  });

  group('card', () {
    test('5. changing the currency keeps the number and stays exact', () {
      final JarCard dzd = _card(units: 10000, count: 25);
      final JarCard usd = dzd.resplit(
          currencyCode: 'USD',
          targetMinor: dzd.targetIn('USD'),
          now: DateTime(2026, 12, 3));
      expect(usd.currencyCode, 'USD');
      expect(usd.targetMinor, 10000 * 100);
      expect(_sum(usd.jars), usd.targetMinor);
      if (Currencies.isKnown('KWD')) {
        final JarCard kwd = dzd.resplit(
            currencyCode: 'KWD',
            targetMinor: dzd.targetIn('KWD'),
            now: DateTime(2026, 12, 3));
        expect(kwd.targetMinor, 10000 * 1000); // three decimals
        expect(_sum(kwd.jars), kwd.targetMinor);
      }
    });

    test('6. changing the count keeps the ticks that still exist', () {
      JarCard c = _card();
      for (final int i in <int>[0, 10, 60, 99]) {
        c = c.toggle(i, DateTime(2026, 12, 2));
      }
      expect(c.lostBy(50), 2);
      final JarCard fifty = c.resplit(count: 50, now: DateTime(2026, 12, 3));
      expect(fifty.count, 50);
      expect(fifty.done, <int>{0, 10});
      expect(_sum(fifty.jars), fifty.targetMinor);
      expect(fifty.id, c.id);
    });

    test('ticking: saved and remaining follow, a second tap undoes', () {
      JarCard c = _card(units: 1000, count: 25, code: 'USD');
      c = c.toggle(0, DateTime(2026, 12, 2)).toggle(1, DateTime(2026, 12, 2));
      expect(c.saved.minorUnits, 8000);
      expect(c.remaining.minorUnits, 92000);
      expect(c.progress, closeTo(0.08, 1e-9));
      c = c.toggle(1, DateTime(2026, 12, 2));
      expect(c.done, <int>{0});
      for (int i = 0; i < 25; i++) {
        if (!c.done.contains(i)) c = c.toggle(i, DateTime(2026, 12, 2));
      }
      expect(c.complete, isTrue);
      expect(c.remaining.isZero, isTrue);
    });

    test('9/10. saved and reopened: the same card, ticks and all', () {
      final JarCard c = _card(split: JarSplit.varied)
          .toggle(3, DateTime(2026, 12, 2))
          .toggle(42, DateTime(2026, 12, 2))
          .copyWith(
              themeId: 'premiumDark',
              lang: 'fr',
              accent: 0xFF0D9488,
              owner: 'Djamal',
              note: 'سيارة',
              paper: JarPaper.a3,
              landscape: true);
      final JarCard back = JarCard.fromJson(
          jsonDecode(jsonEncode(c.toJson())) as Map<String, dynamic>);
      expect(back.toJson(), c.toJson());
      expect(back.jars, c.jars);
      expect(back.done, <int>{3, 42});
      expect(back.paper, JarPaper.a3);
      expect(back.lang, 'fr');
      expect(back.accent, 0xFF0D9488);
      expect(back.decor, isTrue);
      // Cards saved before the options existed read with them on.
      final Map<String, dynamic> old = _card().toJson()
        ..remove('decor')
        ..remove('lang');
      final JarCard o = JarCard.fromJson(old);
      expect(o.decor, isTrue);
      expect(o.lang, isNull);
      expect(back.landscape, isTrue);
    });

    test('a damaged tick index is dropped on reading, not kept', () {
      final Map<String, dynamic> j = _card(units: 1000, count: 25, code: 'USD')
          .toJson()
        ..['done'] = <int>[1, 25, -1];
      expect(JarCard.fromJson(j).done, <int>{1});
    });
  });

  group('layout', () {
    test('the grid always fits the box', () {
      for (final int n in <int>[5, 25, 50, 100, 150, 200]) {
        for (final (double w, double h) in <(double, double)>[
          (539, 560),
          (786, 320),
          (300, 900),
        ]) {
          final JarGrid g = JarLayout.grid(n, w, h, gap: 5);
          expect(g.columns * g.rows, greaterThanOrEqualTo(n));
          expect(g.columns * g.cellWidth + (g.columns - 1) * 5,
              lessThanOrEqualTo(w + 0.001));
          expect(g.rows * g.cellHeight + (g.rows - 1) * 5,
              lessThanOrEqualTo(h + 0.001));
        }
      }
    });

    test('seven themes, each found by its id', () {
      expect(JarThemes.all.length, 7);
      for (final JarTheme t in JarThemes.all) {
        expect(JarThemes.byId(t.id), same(t));
      }
      expect(JarThemes.byId('unknown'), same(JarThemes.classicBlue));
    });
  });

  group('7/8. PDF', () {
    pw.Font open(String path) =>
        pw.Font.ttf(ByteData.view(File(path).readAsBytesSync().buffer));

    Future<Uint8List> build(JarCard c, AppLang lang) {
      final ReportFontSet faces =
          ReportFonts.forLanguage(lang, currencySymbol: c.currency.symbol);
      return JarCardPdf.build(
        c,
        JarCardTexts(
          title: lang.rtl ? 'تحدي 10 مليون' : '10 million challenge',
          toSave: 'Save ${JarMoney.inLine(c.target, rtl: lang.rtl)}',
          jarsLabel: '${c.count}',
          saved: lang.rtl ? 'تم ادخاره' : 'Saved',
          remaining: lang.rtl ? 'المتبقي' : 'Remaining',
          nameLine: lang.rtl ? 'الاسم' : 'Name',
          notesLine: lang.rtl ? 'ملاحظات' : 'Notes',
          footer: lang.rtl ? 'تحدي الحصالة مع DGOTIX' : 'Savings jar challenge',
          promo: lang.rtl ? 'تابع تقدّمك في SmartBudget' : 'Track it',
          tagline: lang.rtl ? 'ادّخر بذكاء، حقّق أهدافك' : 'Save smart',
          rtl: lang.rtl,
        ),
        base: open(faces.base),
        bold: open(faces.bold),
        fallback: <pw.Font>[for (final String p in faces.fallback) open(p)],
        art: JarPdfArt(
          logoSvg: File('assets/brand/dgotix-logo.svg').readAsStringSync(),
          logoMonoSvg:
              File('assets/brand/dgotix-logo-mono.svg').readAsStringSync(),
          owlPng: File('assets/brand/dgotix-owl-saver.png').readAsBytesSync(),
          qrSvg: ShareQr.svg('https://smartbudget.dgotix.com/'),
        ),
      );
    }

    for (final AppLang lang in <AppLang>[AppLang.ar, AppLang.en]) {
      for (final JarPaper paper in JarPaper.values) {
        for (final bool landscape in <bool>[false, true]) {
          test('${lang.name} ${paper.name} ${landscape ? 'landscape' : 'portrait'}',
              () async {
            final JarCard c = _card(split: JarSplit.varied)
                .toggle(0, DateTime(2026, 12, 2))
                .copyWith(paper: paper, landscape: landscape);
            final Uint8List bytes = await build(c, lang);
            expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
            expect(bytes.length, greaterThan(2000));
          });
        }
      }
    }

    test('every theme, its own colour, and 200 jars lay out', () async {
      for (final JarTheme t in JarThemes.all) {
        final JarCard c = _card(count: 200).copyWith(themeId: t.id);
        final Uint8List bytes = await build(c, AppLang.ar);
        expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
        final JarCard own = _card(count: 25)
            .toggle(3, DateTime(2026, 12, 2))
            .copyWith(themeId: t.id, accent: JarThemes.accents[2]);
        expect(String.fromCharCodes((await build(own, AppLang.en)).take(5)),
            '%PDF-');
      }
    });

    test('without decorations and footer (the owl stays)', () async {
      final JarCard c =
          _card().copyWith(decor: false, landscape: true);
      final Uint8List bytes = await build(c, AppLang.ur);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });

    for (final int mm in JarCard.jarSizesMm) {
      test('real size ${mm}mm, Arabic and English', () async {
        for (final AppLang lang in <AppLang>[AppLang.ar, AppLang.en]) {
          final JarCard c = _card(count: 50).copyWith(jarMm: mm);
          final Uint8List bytes = await build(c, lang);
          expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
        }
      });
    }

    for (final JarCellShape shape in JarCellShape.values) {
      test('jars as ${shape.name}, with a goal icon', () async {
        for (final AppLang lang in <AppLang>[AppLang.ar, AppLang.en]) {
          final JarCard c = _card(count: 50)
              .toggle(1, DateTime(2026, 12, 2))
              .copyWith(jarMm: 10, shape: shape, goal: JarGoal.values[
                  1 + shape.index % (JarGoal.values.length - 1)]);
          final Uint8List bytes = await build(c, lang);
          expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
        }
      });
    }

    test('every goal icon draws in the PDF', () async {
      for (final JarGoal g in JarGoal.values) {
        final JarCard c = _card(count: 25)
            .copyWith(jarMm: 10, goal: g, goalText: 'Moto');
        final Uint8List bytes = await build(c, AppLang.ar);
        expect(String.fromCharCodes(bytes.take(5)), '%PDF-', reason: g.name);
      }
      expect(JarGoal.values.where((JarGoal g) => g.islamic).toSet(),
          <JarGoal>{JarGoal.umrah, JarGoal.hajj, JarGoal.adha});
    });

    group('print engine on the card', () {
      test('fit to page: one card fills the sheet, proportions kept', () {
        final JarCard c = _card().copyWith(
            jarMm: 10,
            layout: const PrintSetup(fit: PrintFit.fitPage, marginMm: 10));
        expect(JarCardPdf.tiles(c), isFalse);
        final PdfPageFormat f = JarCardPdf.formatOf(c);
        expect(f.width, closeTo(PdfPageFormat.a4.width, 0.01));
        final JarPageMetrics m = JarCardPdf.metricsOf(c);
        final PrintPlacement at = JarCardPdf.placementOf(c);
        // Bigger than real size, nothing past the 10 mm margins.
        expect(at.scale, greaterThan(m.pt));
        expect(at.fits, isTrue);
        expect(at.left, greaterThanOrEqualTo(10 * PrintLayout.ptPerMm - 0.01));
        expect(at.width / at.height, closeTo(m.width / m.height, 1e-9));
        // It touches the margins on one side at least (it really fills).
        final bool fillsW = (at.width - at.safeWidth).abs() < 0.01;
        final bool fillsH = (at.height - at.safeHeight).abs() < 0.01;
        expect(fillsW || fillsH, isTrue);
      });

      test('custom scale: a share of real size, never past the sheet', () {
        final JarCard c25 = _card(count: 25).copyWith(
            jarMm: 10,
            layout: const PrintSetup(fit: PrintFit.custom, scalePct: 150));
        final JarPageMetrics m = JarCardPdf.metricsOf(c25);
        final PrintPlacement at = JarCardPdf.placementOf(c25);
        expect(at.scale, closeTo(m.pt * 1.5, 1e-9));
        expect(at.fits, isTrue);
        final int max = JarCardPdf.maxScalePct(c25);
        expect(max, greaterThanOrEqualTo(150));
        final JarCard tooBig = c25.copyWith(
            layout: c25.layout.copyWith(scalePct: max + 5));
        expect(JarCardPdf.placementOf(tooBig).fits, isFalse);
        expect(JarCardPdf.fits(tooBig, JarPaper.a4), isFalse);
      });

      test('a full page keeps its margins and fills Letter centred', () {
        final JarCard c = _card().copyWith(
            paper: JarPaper.letter,
            layout: const PrintSetup(marginMm: 5));
        final PrintPlacement at = JarCardPdf.placementOf(c);
        expect(at.fits, isTrue);
        expect(at.pageWidth, PdfPageFormat.letter.width);
        // Centred: the same space left and right.
        expect(at.left, closeTo(at.pageWidth - at.left - at.width, 1e-6));
        // Margins drawn as a guide in the preview, none without margins.
        expect(JarCardPdf.safeArea(c), isNotNull);
        expect(JarCardPdf.safeArea(_card()), isNull);
      });

      test('print settings are saved with the card (old cards unchanged)', () {
        final JarCard c = _card().copyWith(
            jarMm: 15,
            layout: const PrintSetup(
                fit: PrintFit.custom, marginMm: 10, scalePct: 120));
        final JarCard back = JarCard.fromJson(
            jsonDecode(jsonEncode(c.toJson())) as Map<String, dynamic>);
        expect(back.layout, c.layout);
        expect(_card().toJson().containsKey('print'), isFalse);
        final Map<String, dynamic> old = _card().toJson()..remove('print');
        expect(JarCard.fromJson(old).layout, const PrintSetup());
      });

      for (final AppLang lang in <AppLang>[AppLang.ar, AppLang.en]) {
        test('every paper, fit and orientation builds (${lang.code})',
            () async {
          for (final JarPaper p in JarPaper.values) {
            for (final bool land in <bool>[false, true]) {
              for (final PrintSetup s in <PrintSetup>[
                const PrintSetup(fit: PrintFit.fitPage, marginMm: 10),
                const PrintSetup(fit: PrintFit.custom, scalePct: 50),
              ]) {
                final JarCard c = _card(count: 25).copyWith(
                    jarMm: 10, paper: p, landscape: land, layout: s);
                final Uint8List bytes = await build(c, lang);
                expect(String.fromCharCodes(bytes.take(5)), '%PDF-',
                    reason: '${p.label} $land ${s.fit}');
              }
              final Uint8List full = await build(
                  _card(count: 50).copyWith(
                      paper: p,
                      landscape: land,
                      layout: const PrintSetup(marginMm: 5)),
                  lang);
              expect(String.fromCharCodes(full.take(5)), '%PDF-');
            }
          }
        });
      }
    });

    test('A3 is the bigger page, landscape turns it', () {
      final JarCard a3 = _card().copyWith(paper: JarPaper.a3);
      expect(JarCardPdf.formatOf(a3).width, PdfPageFormat.a3.width);
      final JarCard a4l = _card().copyWith(landscape: true);
      expect(JarCardPdf.formatOf(a4l).width, PdfPageFormat.a4.height);
    });
  });

  group('the user\'s own values', () {
    test('same value in every jar: 50 × 2,000 DZD = 100,000', () {
      final JarCard c = _card().regroup(
          build: JarBuild.perJar,
          groups: const <JarGroup>[JarGroup(2000 * 100, 50)],
          now: DateTime(2026, 12, 3));
      expect(c.count, 50);
      expect(c.jars.toSet(), <int>{2000 * 100});
      expect(c.targetMinor, 100000 * 100);
      expect(c.build, JarBuild.perJar);
    });

    test('a mix adds up, smallest first or mixed', () {
      const List<JarGroup> mix = <JarGroup>[
        JarGroup(1000 * 100, 20),
        JarGroup(2000 * 100, 10),
        JarGroup(500 * 100, 10),
      ];
      final JarCard c = _card().regroup(
          build: JarBuild.mix, groups: mix, now: DateTime(2026, 12, 3));
      expect(c.count, 40);
      expect(c.targetMinor, (20000 + 20000 + 5000) * 100);
      expect(c.jars.first, 500 * 100);
      expect(c.jars.last, 2000 * 100);
      final JarCard mixed = c.regroup(
          build: JarBuild.mix,
          groups: mix,
          order: JarOrder.mixed,
          now: DateTime(2026, 12, 3));
      expect(_sum(mixed.jars), c.targetMinor);
      expect(mixed.jars, isNot(c.jars));
      // Saved and reopened, the mix is kept.
      final JarCard back = JarCard.fromJson(
          jsonDecode(jsonEncode(mixed.toJson())) as Map<String, dynamic>);
      expect(back.groups, mix);
      expect(back.order, JarOrder.mixed);
      expect(back.jars, mixed.jars);
    });

    test('a mix outside 5 to 200 jars, or with no value, says why', () {
      expect(JarGroups.check(const <JarGroup>[JarGroup(100, 4)]),
          JarSplitError.badCount);
      expect(JarGroups.check(const <JarGroup>[JarGroup(0, 10)]),
          JarSplitError.noTarget);
      expect(JarGroups.check(const <JarGroup>[]), JarSplitError.noTarget);
    });

    test('one jar changed by hand: the target follows, ticks stay', () {
      final JarCard c = _card(units: 1000, count: 25, code: 'USD')
          .toggle(0, DateTime(2026, 12, 2))
          .withJar(0, 100 * 100, DateTime(2026, 12, 3));
      expect(c.jars.first, 100 * 100);
      expect(c.targetMinor, (1000 - 40 + 100) * 100);
      expect(c.done, <int>{0});
    });

    test('notes and coins per currency (DZD as the owner chose)', () {
      expect(JarDenominations.of('DZD'),
          <int>[50, 100, 200, 500, 1000, 2000]);
      expect(JarDenominations.isKnown('EUR'), isTrue);
      expect(JarDenominations.of('XYZ'), isNotEmpty);
    });
  });

  group('real-size jars (1 cm squares)', () {
    test('every jar is exactly 1 cm square on paper', () {
      for (final int n in <int>[25, 50, 100, 200]) {
        final JarPageMetrics m = JarPageMetrics.realSize(n, 10);
        final JarGrid g = m.grid(n);
        expect(g.cellWidth * m.pt, closeTo(72 / 2.54, 0.001), reason: '$n');
        expect(g.cellHeight, g.cellWidth);
        expect(g.columns * g.rows, greaterThanOrEqualTo(n));
        // The grid fits the card.
        expect(g.columns * g.cellWidth + (g.columns - 1) * m.jarGap,
            lessThanOrEqualTo(m.innerW + 0.001));
        expect(g.rows * g.cellHeight + (g.rows - 1) * m.jarGap,
            lessThanOrEqualTo(m.gridH + 0.001));
      }
      expect(JarPageMetrics.columnsFor(100), 10);
      expect(JarPageMetrics.columnsFor(50), 10);
      expect(JarPageMetrics.columnsFor(25), 5);
      // 100 jars of 1 cm: a card about 12 cm wide, never under 9 cm.
      final JarPageMetrics m = JarPageMetrics.realSize(100, 10);
      expect(m.widthPt / (72 / 2.54), inInclusiveRange(10.5, 13.5));
      expect(JarPageMetrics.realSize(25, 10).widthPt / (72 / 2.54),
          closeTo(9, 0.01));
    });

    test('the card prints on A4 at real size, as many copies as fit', () {
      final JarCard c = _card().copyWith(jarMm: 10);
      final PdfPageFormat f = JarCardPdf.formatOf(c);
      expect(f.width, PdfPageFormat.a4.width);
      final (int cols, int rows) =
          JarCardPdf.copiesOn(f, JarCardPdf.metricsOf(c));
      expect(cols * rows, inInclusiveRange(1, 4));
      // 2 cm jars x 200 do not fit A4: the next sheet up.
      final JarCard big = _card(count: 200).copyWith(jarMm: 20);
      expect(JarCardPdf.formatOf(big).width,
          greaterThan(PdfPageFormat.a4.width));
    });

    test('papers and sizes that cannot hold the card are refused', () {
      final JarCard c100 = _card().copyWith(jarMm: 10); // 11.9 × 19 cm
      expect(JarCardPdf.fits(c100, JarPaper.a4), isTrue);
      expect(JarCardPdf.fits(c100, JarPaper.letter), isTrue);
      expect(JarCardPdf.fits(c100, JarPaper.a5), isFalse);
      final JarCard c25 = _card(count: 25).copyWith(jarMm: 10); // 9 × 11.6
      expect(JarCardPdf.fits(c25, JarPaper.a5), isTrue);
      // 200 jars of 2 cm (34 × 53 cm) do not fit even A3.
      expect(JarCardPdf.sizeFits(_card(count: 200), 20), isFalse);
      expect(JarCardPdf.sizeFits(_card(count: 200), 10), isTrue);
      // A full-page card fills any paper, Letter included (centred).
      expect(JarCardPdf.fits(_card(), JarPaper.letter), isTrue);
      expect(JarCardPdf.formatOf(_card().copyWith(paper: JarPaper.letter)).width,
          PdfPageFormat.letter.width);
      expect(JarCardPdf.fits(_card(), JarPaper.a5), isTrue);
      // The chosen paper is the sheet.
      expect(JarCardPdf.formatOf(c25.copyWith(paper: JarPaper.letter)).width,
          PdfPageFormat.letter.width);
    });

    test('each template has its own jar shape until one is picked', () {
      expect(_card().cellShape, JarCellShape.owl); // classic blue
      expect(_card().copyWith(themeId: 'pink').cellShape, JarCellShape.heart);
      expect(_card().copyWith(themeId: 'kids').cellShape, JarCellShape.coin);
      expect(_card().copyWith(themeId: 'greenGrowth').cellShape,
          JarCellShape.jar);
      final JarCard c = _card()
          .copyWith(shape: JarCellShape.coin, goal: JarGoal.house);
      final JarCard back = JarCard.fromJson(
          jsonDecode(jsonEncode(c.toJson())) as Map<String, dynamic>);
      expect(back.cellShape, JarCellShape.coin);
      expect(back.goal, JarGoal.house);
      final JarCard own = _card()
          .copyWith(goal: JarGoal.other, goalText: 'دراجة نارية');
      final JarCard ownBack = JarCard.fromJson(
          jsonDecode(jsonEncode(own.toJson())) as Map<String, dynamic>);
      expect(ownBack.goal, JarGoal.other);
      expect(ownBack.goalText, 'دراجة نارية');
      for (final JarGoal g in JarGoal.values) {
        expect(g.art.isEmpty, g == JarGoal.none);
      }
    });

    test('pen or app, and the jar size, are kept', () {
      final JarCard c = _card().copyWith(jarMm: 15, pen: false);
      final JarCard back = JarCard.fromJson(
          jsonDecode(jsonEncode(c.toJson())) as Map<String, dynamic>);
      expect(back.jarMm, 15);
      expect(back.pen, isFalse);
      expect(back.copyWith(fullPage: true).jarMm, isNull);
    });
  });

  group('titles and colours', () {
    test('a round target is titled in words, others in full', () {
      final JarCard c = _card();
      expect(JarMoney.short(c.target, 'en'), '10 million');
      expect(JarMoney.short(c.target, 'ar'), contains('10'));
      expect(JarMoney.short(c.target, 'ar'), isNot(contains('١')));
      expect(JarMoney.short(_card(units: 12345678).target, 'en'),
          '12,345,678');
      expect(JarMoney.short(_card(units: 1000, count: 25).target, 'en'),
          '1,000');
      expect(JarMoney.roundish(2500000), isTrue);
      expect(JarMoney.roundish(2510000), isFalse);
    });

    test("the title's numbers are found so they can stand out", () {
      final List<TitleRun> runs = TitleRun.split('تحدي 10 مليون');
      expect(runs.map((TitleRun r) => r.text).join(), 'تحدي 10 مليون');
      expect(runs.where((TitleRun r) => r.number).single.text, '10');
      expect(TitleRun.split('1,000 USD challenge').first.text, '1,000');
    });

    test("an amount reads in the line's direction", () {
      final JarCard c = _card();
      expect(JarMoney.inLine(c.target, rtl: true), '10,000,000 د.ج');
      expect(JarMoney.inLine(c.target, rtl: false), 'د.ج 10,000,000');
    });

    test("a template in the user's colour keeps its page", () {
      final JarTheme t = JarThemes.resolve('pink', 0xFF0D9488);
      expect(t.header, 0xFF0D9488);
      expect(t.doneFill, 0xFF0D9488);
      expect(t.page, JarThemes.pink.page);
      expect(JarThemes.resolve('pink', null), same(JarThemes.pink));
    });
  });

  group('isolation', () {
    test('the store is not launched and never in the Google Play build', () {
      final NavDestination d = AppNav.all
          .firstWhere((NavDestination x) => x.section == AppSection.digitalStore);
      expect(d.route, '/store');
      expect(d.isNew, isFalse);
      expect(AppNav.isLaunched(d), isFalse);
      // Tests run as a debug, non-store build: shown for testing.
      expect(AppEnv.storeBuild, isFalse);
      expect(AppEnv.digitalStore, isTrue);
    });
  });
}

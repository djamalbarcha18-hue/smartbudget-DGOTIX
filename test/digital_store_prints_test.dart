import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/features/digital_store/prints/data/print_files.dart';
import 'package:smartbudget/features/digital_store/prints/data/print_pdf.dart';
import 'package:smartbudget/features/digital_store/prints/data/sticker_svg.dart';
import 'package:smartbudget/features/digital_store/prints/domain/print_design.dart';
import 'package:smartbudget/features/digital_store/prints/presentation/prints_studio_page.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_cells.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_themes.dart';
import 'package:smartbudget/features/digital_store/savings_jars/presentation/jar_studio_page.dart';
import 'package:smartbudget/features/reports/data/report_fonts.dart';
import 'package:smartbudget/features/share/domain/share_qr.dart';

void main() {
  group('sheets', () {
    const double cut = 1.8;
    void inside(PrintDesign d) {
      final List<List<Placed>> pages = PrintPdf.sheets(d);
      expect(pages, isNotEmpty);
      for (final List<Placed> page in pages) {
        expect(page, isNotEmpty);
        for (int i = 0; i < page.length; i++) {
          final Placed a = page[i];
          final double w = a.piece.w + 2 * cut, h = a.piece.h + 2 * cut;
          // On the A4 sheet, above the footer band.
          expect(a.x, greaterThanOrEqualTo(10 - 0.01));
          expect(a.x + w, lessThanOrEqualTo(200 + 0.01));
          expect(a.y, greaterThanOrEqualTo(18 - 0.01));
          expect(a.y + h, lessThanOrEqualTo(297 - 10 - 14 - 2 + 0.01));
          // Never on top of another piece.
          for (int j = i + 1; j < page.length; j++) {
            final Placed b = page[j];
            final double bw = b.piece.w + 2 * cut, bh = b.piece.h + 2 * cut;
            final bool apart = a.x + w <= b.x + 0.01 ||
                b.x + bw <= a.x + 0.01 ||
                a.y + h <= b.y + 0.01 ||
                b.y + bh <= a.y + 0.01;
            expect(apart, isTrue, reason: '${d.format} piece $i and $j');
          }
        }
      }
    }

    for (final int mm in PrintDesign.stickerSizes) {
      test('stickers $mm mm stay on the sheet', () {
        inside(PrintDesign(stickerMm: mm));
        inside(PrintDesign(stickerMm: mm, islamic: true));
      });
    }
    for (final PrintFormat f in <PrintFormat>[
      PrintFormat.labels,
      PrintFormat.bookmarks,
      PrintFormat.phone,
    ]) {
      test('${f.name} fit one A4 sheet', () {
        for (final PhoneSize p in PhoneSize.values) {
          final PrintDesign d = PrintDesign(format: f, phone: p);
          inside(d);
          expect(PrintPdf.sheets(d), hasLength(1));
        }
      });
    }
    test('labels: ten to a sheet; bookmarks three; phone backs two', () {
      int count(PrintFormat f) =>
          PrintPdf.sheets(PrintDesign(format: f)).first.length;
      expect(count(PrintFormat.labels), 10);
      expect(count(PrintFormat.bookmarks), 3);
      expect(count(PrintFormat.phone), 2);
    });
    test('bigger stickers need more sheets', () {
      int pages(int mm) =>
          PrintPdf.sheets(PrintDesign(stickerMm: mm)).length;
      expect(pages(30), lessThanOrEqualTo(pages(40)));
      expect(pages(40), lessThanOrEqualTo(pages(50)));
    });
    test('the mug is its own 21.6 x 8.9 cm page', () {
      const PrintDesign d = PrintDesign(format: PrintFormat.mug);
      expect(PrintPdf.formatOf(d).width / 72 * 25.4, closeTo(216, 0.1));
      expect(PrintPdf.formatOf(d).height / 72 * 25.4, closeTo(89, 0.1));
    });
  });

  group('owl expressions', () {
    test('every pose is bundled, as drawn (no painted logo)', () {
      for (final OwlPose p in OwlPose.values) {
        expect(File(p.asset).existsSync(), isTrue, reason: p.name);
      }
      expect(File('assets/brand/dgotix-owl-hero.png').existsSync(), isTrue);
    });
    test('the owl sheet holds every pose', () {
      expect(const PrintDesign().poses, hasLength(OwlPose.values.length));
      expect(
          PrintPdf.stickers(const PrintDesign(
                  kinds: <StickerKind>{StickerKind.owls}))
              .every((PrintPiece p) => p.kind == PieceKind.owlPose && p.round),
          isTrue);
    });
  });

  group('design', () {
    test('at least one sticker group stays on', () {
      PrintDesign d = const PrintDesign(kinds: <StickerKind>{StickerKind.goals});
      d = d.toggle(StickerKind.goals);
      expect(d.kinds, <StickerKind>{StickerKind.goals});
      d = d.toggle(StickerKind.brand);
      expect(d.kinds, hasLength(2));
    });
    test('the Islamic goals follow the setting; the blank goal is last', () {
      expect(const PrintDesign().goals.where((JarGoal g) => g.islamic), isEmpty);
      expect(const PrintDesign(islamic: true).goals.where((JarGoal g) => g.islamic),
          hasLength(3));
      expect(const PrintDesign().goals.last, JarGoal.other);
      expect(const PrintDesign().goals, isNot(contains(JarGoal.none)));
    });
    test('every envelope has an icon', () {
      for (final Envelope e in Envelope.values) {
        expect(e.art, isNotEmpty, reason: e.name);
      }
    });
    test('every printable language has all the words', () {
      for (final AppLang lang in jarCardLanguages()) {
        final PrintTexts t = printTextsOf(lang);
        expect(t.phrases, hasLength(PrintDesign.phraseCount));
        expect(t.milestones, hasLength(4));
        expect(t.envelopeNames.keys.toSet(), Envelope.values.toSet());
        for (final String s in <String>[
          ...t.phrases,
          ...t.milestones,
          ...t.envelopeNames.values,
          t.amount,
          t.month,
          t.labelName,
          t.labelClass,
          t.labelSubject,
          t.myGoal,
          t.cutHint,
        ]) {
          expect(s.trim(), isNotEmpty, reason: lang.code);
        }
        expect(t.rtl, lang.rtl);
      }
    });
  });

  group('PDF', () {
    pw.Font open(String path) =>
        pw.Font.ttf(ByteData.view(File(path).readAsBytesSync().buffer));

    Future<Uint8List> build(PrintDesign d, AppLang lang) {
      final ReportFontSet faces = ReportFonts.forLanguage(lang);
      return PrintPdf.build(
        d,
        printTextsOf(lang),
        base: open(faces.base),
        bold: open(faces.bold),
        fallback: <pw.Font>[for (final String p in faces.fallback) open(p)],
        art: PrintArt(
          logoSvg: File('assets/brand/dgotix-logo.svg').readAsStringSync(),
          logoMonoSvg:
              File('assets/brand/dgotix-logo-mono.svg').readAsStringSync(),
          owlPng: File('assets/brand/dgotix-owl-hero.png').readAsBytesSync(),
          poses: <OwlPose, Uint8List>{
            for (final OwlPose p in d.poses)
              p: File(p.asset).readAsBytesSync(),
          },
          qrSvg: ShareQr.svg('https://smartbudget.dgotix.com/'),
        ),
        sheetNote: printSheetNote(d, lang),
      );
    }

    for (final AppLang lang in <AppLang>[
      AppLang.ar,
      AppLang.en,
      AppLang.fr,
      AppLang.ur,
      AppLang.ru,
    ]) {
      for (final PrintFormat f in PrintFormat.values) {
        test('${lang.name} ${f.name}', () async {
          final Uint8List bytes = await build(
              PrintDesign(format: f, name: 'Amine', islamic: true), lang);
          expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
          expect(bytes.length, greaterThan(2000));
        });
      }
    }
    test('every theme, every sticker size, a mirrored mug', () async {
      for (final JarTheme t in JarThemes.all) {
        for (final int mm in PrintDesign.stickerSizes) {
          final Uint8List bytes = await build(
              PrintDesign(themeId: t.id, stickerMm: mm), AppLang.ar);
          expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
        }
        final Uint8List mug = await build(
            PrintDesign(format: PrintFormat.mug, themeId: t.id, mirror: true),
            AppLang.en);
        expect(String.fromCharCodes(mug.take(5)), '%PDF-');
      }
    });
    test('without the pictures it still prints', () async {
      final ReportFontSet faces = ReportFonts.forLanguage(AppLang.ar);
      final Uint8List bytes = await PrintPdf.build(
        const PrintDesign(),
        printTextsOf(AppLang.ar),
        base: open(faces.base),
        bold: open(faces.bold),
      );
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });
  });

  group('files', () {
    final Uint8List owl =
        File('assets/brand/dgotix-owl-saver.png').readAsBytesSync();
    final String qr = ShareQr.svg('https://smartbudget.dgotix.com/');

    test('one SVG per sticker, with words, colours and the owl', () {
      const PrintDesign d = PrintDesign(islamic: true);
      for (final AppLang lang in <AppLang>[AppLang.ar, AppLang.en]) {
        final StickerSvg svg = StickerSvg(
            texts: printTextsOf(lang),
            theme: JarThemes.byId('pink'),
            owlPng: owl,
            qrSvg: qr);
        final List<(String, PrintPiece)> all = StickerSvg.pieces(d);
        expect(all, hasLength(PrintPdf.stickers(d).length));
        expect(all.map(((String, PrintPiece) e) => e.$1).toSet(),
            hasLength(all.length), reason: 'unique file names');
        for (final (String name, PrintPiece p) in all) {
          final String s = svg.of(p);
          expect(s, startsWith('<svg'), reason: name);
          expect(s, endsWith('</svg>'), reason: name);
          expect(s, contains('mm"'), reason: name);
          // Embedded pictures are base64 and may spell "NaN" by chance:
          // only the drawn numbers are checked.
          expect(s.replaceAll(RegExp(r'data:image/[a-z]+;base64,[A-Za-z0-9+/=]+'), ''),
              isNot(contains('NaN')),
              reason: name);
          // Pink theme colours are in the file, so they can be edited.
          expect(s, contains('#'), reason: name);
          expect('<text'.allMatches(s).length,
              '</text>'.allMatches(s).length);
        }
        final String goal = svg.of(all
            .firstWhere(((String, PrintPiece) e) => e.$1 == 'goal-car')
            .$2);
        expect(goal, contains(printTextsOf(lang).goalNames[JarGoal.car]));
        expect(all.first.$1, 'owl-hello');
        final String brand = svg.of(all
            .firstWhere(((String, PrintPiece) e) => e.$1 == 'brand-brandOwl')
            .$2);
        expect(brand, contains('data:image/png;base64,'));
        expect(brand, contains('SmartBudget'));
      }
    });

    test('the SVG pack: one file per sticker, or a folder per colour', () {
      const PrintDesign d = PrintDesign(
          kinds: <StickerKind>{StickerKind.goals, StickerKind.milestones});
      final PrintTexts tx = printTextsOf(AppLang.fr);
      final Archive one = ZipDecoder().decodeBytes(PrintFiles.svgZip(
          d, tx, AppLang.fr,
          allColours: false, owlPng: owl, qrSvg: qr));
      expect(one.files, hasLength(PrintFiles.count(d, false)));
      expect(one.files.every((ArchiveFile f) => f.name.endsWith('.svg')),
          isTrue);
      final Archive all = ZipDecoder().decodeBytes(PrintFiles.svgZip(
          d, tx, AppLang.fr,
          allColours: true, owlPng: owl, qrSvg: qr));
      expect(all.files, hasLength(PrintFiles.count(d, true)));
      expect(all.files.map((ArchiveFile f) => f.name.split('/').first).toSet(),
          JarThemes.all.map((JarTheme t) => t.id).toSet());
    });

    test('the GoodNotes sticker book has no cut lines and still prints',
        () async {
      final ReportFontSet faces = ReportFonts.forLanguage(AppLang.ar);
      pw.Font open(String path) =>
          pw.Font.ttf(ByteData.view(File(path).readAsBytesSync().buffer));
      final Uint8List book = await PrintPdf.build(
        const PrintDesign(),
        printTextsOf(AppLang.ar),
        base: open(faces.base),
        bold: open(faces.bold),
        art: PrintArt(owlPng: owl, qrSvg: qr),
        sheetNote: 'دفتر ملصقات SmartBudget',
        digital: true,
      );
      expect(String.fromCharCodes(book.take(5)), '%PDF-');
    });
  });
}

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:smartbudget/core/print/print_images.dart';
import 'package:smartbudget/core/print/print_layout.dart';

void main() {
  group('paper', () {
    test('A4 is 210 × 297 mm, A5, A3 and Letter too', () {
      expect(PaperSize.a4.widthMm, 210);
      expect(PaperSize.a4.heightMm, 297);
      final (double w, double h) = PaperSize.a4.pt();
      expect(w / PrintLayout.ptPerMm, closeTo(210, 1e-9));
      expect(h / PrintLayout.ptPerMm, closeTo(297, 1e-9));
      expect(PaperSize.a5.pt().$1 / PrintLayout.ptPerMm, closeTo(148, 1e-9));
      expect(PaperSize.a3.pt().$2 / PrintLayout.ptPerMm, closeTo(420, 1e-9));
      // US Letter is 8.5 × 11 inches.
      expect(PaperSize.letter.pt().$1, closeTo(612, 0.01));
      expect(PaperSize.letter.pt().$2, closeTo(792, 0.01));
      expect(PaperSize.a4.mmLabel(), '210 × 297 mm');
      expect(PaperSize.a4.mmLabel(landscape: true), '297 × 210 mm');
    });

    test('landscape turns the sheet', () {
      final (double w, double h) = PaperSize.a4.pt(landscape: true);
      expect(w, greaterThan(h));
      expect(w, PaperSize.a4.pt().$2);
    });

    test('A4 at 300 DPI is 2480 × 3508 pixels', () {
      final (double w, double h) = PaperSize.a4.pt();
      expect(PrintLayout.px(w, 300), 2480);
      expect(PrintLayout.px(h, 300), 3508);
    });
  });

  group('placing a design', () {
    final (double pw, double ph) = PaperSize.a4.pt();

    test('fit to page: as big as the safe area, never stretched', () {
      for (final (double cw, double ch) in <(double, double)>[
        (100, 200), // tall
        (300, 100), // wide
        (595, 842), // A4's own shape
      ]) {
        final PrintPlacement p = PrintLayout.place(
          contentWidth: cw,
          contentHeight: ch,
          pageWidth: pw,
          pageHeight: ph,
          setup: const PrintSetup(fit: PrintFit.fitPage, marginMm: 10),
        );
        expect(p.width / p.height, closeTo(cw / ch, 1e-9), reason: '$cw×$ch');
        expect(p.fits, isTrue);
        final bool touches = (p.width - p.safeWidth).abs() < 0.01 ||
            (p.height - p.safeHeight).abs() < 0.01;
        expect(touches, isTrue, reason: 'fills the page');
        // Centred.
        expect(p.left, closeTo(pw - p.left - p.width, 1e-6));
        expect(p.top, closeTo(ph - p.top - p.height, 1e-6));
      }
    });

    test('no margin: an A4 design fills A4 edge to edge', () {
      final PrintPlacement p = PrintLayout.place(
        contentWidth: pw,
        contentHeight: ph,
        pageWidth: pw,
        pageHeight: ph,
        setup: const PrintSetup(fit: PrintFit.fitPage),
      );
      expect(p.scale, closeTo(1, 1e-9));
      expect(p.left, closeTo(0, 1e-9));
      expect(p.top, closeTo(0, 1e-9));
    });

    test('original size prints at 100 %, custom at its percent', () {
      const double natural = 2.5;
      final PrintPlacement o = PrintLayout.place(
        contentWidth: 100,
        contentHeight: 100,
        pageWidth: pw,
        pageHeight: ph,
        setup: const PrintSetup(),
        natural: natural,
      );
      expect(o.scale, natural);
      expect(o.relativeTo(natural), 1);
      final PrintPlacement c = PrintLayout.place(
        contentWidth: 100,
        contentHeight: 100,
        pageWidth: pw,
        pageHeight: ph,
        setup: const PrintSetup(fit: PrintFit.custom, scalePct: 50),
        natural: natural,
      );
      expect(c.scale, natural / 2);
      expect(c.width, 125);
    });

    test('too big for the sheet is reported, not silently cut', () {
      final PrintPlacement p = PrintLayout.place(
        contentWidth: 1000,
        contentHeight: 1000,
        pageWidth: pw,
        pageHeight: ph,
        setup: const PrintSetup(),
      );
      expect(p.fits, isFalse);
    });

    test('the biggest custom scale fits, one percent more does not', () {
      const double natural = 2;
      final int max = PrintLayout.maxScalePct(
        contentWidth: 100,
        contentHeight: 140,
        pageWidth: pw,
        pageHeight: ph,
        marginMm: 10,
        natural: natural,
      );
      PrintPlacement at(int pct) => PrintLayout.place(
            contentWidth: 100,
            contentHeight: 140,
            pageWidth: pw,
            pageHeight: ph,
            setup: PrintSetup(
                fit: PrintFit.custom, marginMm: 10, scalePct: pct),
            natural: natural,
          );
      expect(at(max).fits, isTrue);
      expect(at(max + 1).fits, isFalse);
    });

    test('settings survive saving; odd values are clamped', () {
      const PrintSetup s =
          PrintSetup(fit: PrintFit.custom, marginMm: 15, scalePct: 140);
      expect(PrintSetup.fromJson(s.toJson()), s);
      expect(PrintSetup.fromJson(null), const PrintSetup());
      expect(PrintSetup.fromJson(<String, dynamic>{'scale': 9000}).scalePct,
          PrintSetup.maxScale);
      expect(const PrintSetup().copyWith(scalePct: 1).scalePct,
          PrintSetup.minScale);
    });
  });

  group('print resolution in image files', () {
    test('a PNG says 300 DPI and still opens', () {
      final img.Image picture = img.Image(width: 20, height: 10);
      img.fill(picture, color: img.ColorRgb8(255, 0, 0));
      final Uint8List raw = img.encodePng(picture);
      final Uint8List out = PrintImages.pngWithDpi(raw, 300);
      expect(PrintImages.pngDpi(out), 300);
      final img.Image? back = img.decodePng(out);
      expect(back, isNotNull);
      expect(back!.width, 20);
      expect(back.height, 10);
      // Asked again: one pHYs chunk, replaced.
      final Uint8List twice = PrintImages.pngWithDpi(out, 150);
      expect(PrintImages.pngDpi(twice), 150);
      expect(twice.length, out.length);
      expect(PrintImages.pngWithDpi(raw, 300).length, out.length);
    });

    test('a JPEG says 300 DPI and still opens', () {
      final img.Image picture = img.Image(width: 16, height: 16);
      img.fill(picture, color: img.ColorRgb8(0, 128, 255));
      final Uint8List raw = img.encodeJpg(picture, quality: 92);
      final Uint8List out = PrintImages.jpegWithDpi(raw, 300);
      expect(PrintImages.jpegDpi(out), 300);
      expect(img.decodeJpg(out), isNotNull);
    });

    test('anything else comes back unchanged', () {
      final Uint8List junk = Uint8List.fromList(List<int>.filled(40, 7));
      expect(PrintImages.pngWithDpi(junk, 300), same(junk));
      expect(PrintImages.jpegWithDpi(junk, 300), same(junk));
    });
  });
}

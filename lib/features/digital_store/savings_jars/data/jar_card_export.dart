import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/print/print_images.dart';
import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/features/digital_store/savings_jars/data/jar_card_pdf.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_card.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_texts.dart';
import 'package:smartbudget/features/reports/data/pdf_pages/pdf_pages.dart';
import 'package:smartbudget/features/reports/data/report_fonts.dart';
import 'package:smartbudget/features/share/domain/share_qr.dart';

/// Makes the card's PDF on the device (bundled fonts and logos, no network,
/// nothing uploaded) and hands it to the system: preview and print, or
/// download / share.
abstract final class JarCardExport {
  static Future<Uint8List> bytes(
      JarCard card, JarCardTexts texts, AppLang lang) async {
    // The same faces as the reports: Arabic joined properly, currency signs
    // like ﷼ covered by a fallback.
    final ReportFontSet faces =
        ReportFonts.forLanguage(lang, currencySymbol: card.currency.symbol);
    Future<pw.Font> face(String path) async =>
        pw.Font.ttf(await rootBundle.load(path));
    final pw.Font base = await face(faces.base);
    final pw.Font bold = await face(faces.bold);
    final List<pw.Font> fallback = <pw.Font>[
      for (final String path in faces.fallback) await face(path),
    ];
    Future<String?> svg(String path) async {
      try {
        return await rootBundle.loadString(path);
      } catch (_) {
        return null;
      }
    }

    Uint8List? owl;
    try {
      owl = (await rootBundle.load(BrandAssets.owlSaver)).buffer.asUint8List();
    } catch (_) {
      // The card is made without the owl rather than not at all.
    }

    return JarCardPdf.build(
      card,
      texts,
      base: base,
      bold: bold,
      fallback: fallback,
      art: JarPdfArt(
        logoSvg: await svg(BrandAssets.dgotixColored),
        logoMonoSvg: await svg(BrandAssets.dgotixMono),
        owlPng: owl,
        qrSvg: ShareQr.svg(AppConfig.appShareUrl, branded: false),
      ),
    );
  }

  static String fileName(JarCard c, {String ext = 'pdf'}) {
    final String size = c.paper.label;
    return 'SmartBudget-Savings-Jars-${c.count}-$size.$ext';
  }

  /// Picture exports are drawn from the PDF itself (what prints is what
  /// you get) at print resolution.
  static const int imageDpi = 300;

  /// The biggest picture a browser canvas draws everywhere (iOS Safari's
  /// limit); an A3 sheet at 300 DPI is just over it.
  static const int _webMaxPixels = 16000000;

  /// The DPI a sheet of [f] is drawn at: [imageDpi], or a little less on
  /// the web when the sheet would pass the canvas limit.
  static int dpiFor(PdfPageFormat f) {
    if (!kIsWeb) return imageDpi;
    final double px = f.width / 72 * imageDpi * (f.height / 72 * imageDpi);
    if (px <= _webMaxPixels) return imageDpi;
    final double k = _webMaxPixels / px;
    return (imageDpi * math.sqrt(k)).floor();
  }

  /// The card's sheet as a PNG at [dpiFor] (declared in the file).
  static Future<Uint8List> png(Uint8List pdf, PdfPageFormat f) async {
    final int dpi = dpiFor(f);
    final Uint8List raw = await pdfPagesPng(pdf, scale: dpi / 72).first;
    return PrintImages.pngWithDpi(raw, dpi);
  }

  /// The card's sheet as a JPEG at [dpiFor] and [quality] (1–100).
  static Future<Uint8List> jpeg(Uint8List pdf, PdfPageFormat f,
      {int quality = 92}) async {
    final int dpi = dpiFor(f);
    final Uint8List raw = await pdfPagesPng(pdf, scale: dpi / 72).first;
    final img.Image? picture = img.decodePng(raw);
    if (picture == null) throw StateError('page not drawn');
    final Uint8List out = img.encodeJpg(picture, quality: quality.clamp(1, 100));
    return PrintImages.jpegWithDpi(out, dpi);
  }

  /// The system's print preview (also "Save as PDF").
  static Future<void> printPreview(
      JarCard card, JarCardTexts texts, AppLang lang) async {
    final Uint8List data = await bytes(card, texts, lang);
    await Printing.layoutPdf(
      name: fileName(card),
      format: JarCardPdf.formatOf(card),
      onLayout: (PdfPageFormat _) async => data,
    );
  }

  /// Downloads the file on the web, opens the share sheet on a phone.
  static Future<void> share(
      JarCard card, JarCardTexts texts, AppLang lang) async {
    final Uint8List data = await bytes(card, texts, lang);
    await Printing.sharePdf(bytes: data, filename: fileName(card));
  }
}

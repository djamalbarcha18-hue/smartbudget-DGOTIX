import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/features/digital_store/savings_jars/data/jar_card_pdf.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_card.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_texts.dart';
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
    if (card.mascot) {
      try {
        owl = (await rootBundle.load(BrandAssets.owlSaver)).buffer.asUint8List();
      } catch (_) {
        // The card is made without the owl rather than not at all.
      }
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
        qrSvg: card.promo ? ShareQr.svg(AppConfig.appShareUrl) : null,
      ),
    );
  }

  static String fileName(JarCard c) {
    final String size = c.paper == JarPaper.a3 ? 'A3' : 'A4';
    return 'SmartBudget-Savings-Jars-${c.count}-$size.pdf';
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

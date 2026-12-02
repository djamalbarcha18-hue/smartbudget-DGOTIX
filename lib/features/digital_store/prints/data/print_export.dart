import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/features/digital_store/prints/data/print_pdf.dart';
import 'package:smartbudget/features/digital_store/prints/domain/print_design.dart';
import 'package:smartbudget/features/reports/data/report_fonts.dart';
import 'package:smartbudget/features/share/domain/share_qr.dart';

/// Makes an owl print's PDF on the device (bundled fonts and pictures, no
/// network, nothing uploaded) and hands it to the system.
abstract final class PrintExport {
  static Future<Uint8List> bytes(PrintDesign design, PrintTexts texts,
      AppLang lang, {String sheetNote = '', bool digital = false}) async {
    final ReportFontSet faces = ReportFonts.forLanguage(lang);
    Future<pw.Font> face(String path) async =>
        pw.Font.ttf(await rootBundle.load(path));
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
      // Printed without the owl rather than not at all.
    }
    return PrintPdf.build(
      design,
      texts,
      base: await face(faces.base),
      bold: await face(faces.bold),
      fallback: <pw.Font>[
        for (final String path in faces.fallback) await face(path),
      ],
      art: PrintArt(
        logoSvg: await svg(BrandAssets.dgotixColored),
        logoMonoSvg: await svg(BrandAssets.dgotixMono),
        owlPng: owl,
        qrSvg: ShareQr.svg(AppConfig.appShareUrl),
      ),
      sheetNote: sheetNote,
      digital: digital,
    );
  }

  static String fileName(PrintDesign d, {bool digital = false}) =>
      'SmartBudget-Owl-${digital ? 'sticker-book-goodnotes' : d.format.name}.pdf';

  /// The owl picture and the QR code, for the SVG and PNG files.
  static Future<Uint8List?> owl() async {
    try {
      return (await rootBundle.load(BrandAssets.owlSaver)).buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  static String qr() => ShareQr.svg(AppConfig.appShareUrl);

  static Future<void> printNow(Uint8List data, PrintDesign d) =>
      Printing.layoutPdf(
        name: fileName(d),
        format: PrintPdf.formatOf(d),
        onLayout: (PdfPageFormat _) async => data,
      );

  /// Downloads the file on the web, opens the share sheet on a phone.
  static Future<void> share(Uint8List data, PrintDesign d) =>
      Printing.sharePdf(bytes: data, filename: fileName(d));
}

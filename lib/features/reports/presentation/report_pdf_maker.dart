import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/widgets.dart' as pw;

import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/reports/data/report_document.dart';
import 'package:smartbudget/features/reports/data/report_fonts.dart';
import 'package:smartbudget/features/reports/data/report_pdf.dart';
import 'package:smartbudget/features/reports/domain/report_figures.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Lays a report out as its PDF: the one path for the live preview on the
/// reports page and for the exported file, so what is previewed is exactly
/// what is exported. Faces are read from the bundle once and kept.
abstract final class ReportPdfMaker {
  static final Map<String, pw.Font> _faces = <String, pw.Font>{};
  static String? _logo;

  static Future<pw.Font> _face(String path) async =>
      _faces[path] ??= pw.Font.ttf(await rootBundle.load(path));

  static Future<Uint8List> bytes({
    required ReportFigures figures,
    required AppLocalizations l,
    required AppLang lang,
    String? insight,
    bool compare = true,
  }) async {
    final ReportPdfData data = ReportDocument.build(
      figures: figures,
      l: l,
      lang: lang,
      now: AppClock.now(),
      logoSvg: _logo ??= await ReportDocument.logo(),
      insight: insight,
      compare: compare,
    );
    // Which faces this language and currency need, from the bundle (an
    // export works with no network).
    final ReportFontSet faces = ReportFonts.forLanguage(lang,
        currencySymbol: figures.summary.income.currency.symbol);
    final pw.Font base = await _face(faces.base);
    final pw.Font bold = await _face(faces.bold);
    final List<pw.Font> fallback = <pw.Font>[
      for (final String path in faces.fallback) await _face(path),
    ];
    return ReportPdfBuilder.build(data,
        base: base, bold: bold, fallback: fallback);
  }
}

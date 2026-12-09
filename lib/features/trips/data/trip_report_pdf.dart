import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:smartbudget/features/reports/data/report_pdf.dart' show pdfSafe;

/// One expense line of the trip report, already in the reader's words.
class TripPdfExpense {
  const TripPdfExpense({
    required this.date,
    required this.item,
    required this.description,
    required this.paid,
    required this.value,
    this.rate,
  });

  final String date;
  final String item;
  final String description;

  /// As paid ("1,250.00 TRY").
  final String paid;

  /// In the report's currency ("31.40 EUR"), or "—" with no value there.
  final String value;

  /// "1 EUR = 39.81 TRY" when paid in another currency.
  final String? rate;
}

/// A label and its value (the summary, the items).
typedef TripPdfLine = (String label, String value);

/// Everything the trip report says, worded and formatted by the caller.
class TripPdfData {
  const TripPdfData({
    required this.title,
    required this.tripName,
    required this.details,
    required this.generated,
    required this.summaryTitle,
    required this.summary,
    required this.itemsTitle,
    required this.items,
    required this.expensesTitle,
    required this.headDate,
    required this.headItem,
    required this.headPaid,
    required this.headValue,
    required this.expenses,
    required this.qrNote,
    required this.qrLink,
    required this.isRtl,
    this.logoSvg,
  });

  /// "Trip expense report".
  final String title;
  final String tripName;

  /// "Istanbul · 3 – 12 Dec 2026 · 2 travellers".
  final String details;

  /// "Created on 9 Dec 2026 with SmartBudget".
  final String generated;

  final String summaryTitle;
  final List<TripPdfLine> summary;
  final String itemsTitle;
  final List<TripPdfLine> items;
  final String expensesTitle;
  final String headDate;
  final String headItem;
  final String headPaid;
  final String headValue;
  final List<TripPdfExpense> expenses;
  final String qrNote;
  final String qrLink;
  final bool isRtl;
  final String? logoSvg;
}

/// The trip as a formal expense report (for an employer, an accountant, the
/// family): figures and tables only, no photos (that is the share card's
/// job). Made on the device; real text, embedded fonts, A4, as many pages
/// as the expenses need. The DGOTIX logo and dgotix.com are on every page,
/// and a QR code to the app closes the report.
abstract final class TripReportPdf {
  static const PdfColor _brand = PdfColor(0.08627, 0.50196, 0.96863);
  static const PdfColor _ink = PdfColor(0.05882, 0.09020, 0.16471);
  static const PdfColor _muted = PdfColor(0.39216, 0.45490, 0.54510);
  static const PdfColor _line = PdfColor(0.88627, 0.90980, 0.94118);
  static const PdfColor _zebra = PdfColor(0.96863, 0.97647, 0.98824);
  static const PdfColor _tint = PdfColor(0.92690, 0.96016, 0.99749);

  static Future<Uint8List> build(
    TripPdfData d, {
    required pw.Font base,
    required pw.Font bold,
    List<pw.Font> fallback = const <pw.Font>[],
  }) async {
    final pw.Document doc = pw.Document(
      title: '${d.title} · ${d.tripName}',
      author: 'DGOTIX · SmartBudget',
      creator: 'SmartBudget · dgotix.com',
      theme:
          pw.ThemeData.withFont(base: base, bold: bold, fontFallback: fallback),
    );
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(36, 30, 36, 30),
        textDirection: d.isRtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        header: (pw.Context ctx) => _brandBar(d, ctx),
        footer: (pw.Context ctx) => _footer(d, ctx),
        build: (pw.Context ctx) => <pw.Widget>[
          _head(d),
          pw.SizedBox(height: 14),
          _section(d.summaryTitle),
          _pairs(d.summary),
          if (d.items.isNotEmpty) ...<pw.Widget>[
            pw.SizedBox(height: 14),
            _section(d.itemsTitle),
            _pairs(d.items),
          ],
          pw.SizedBox(height: 14),
          _section(d.expensesTitle),
          _table(d),
          pw.SizedBox(height: 18),
          _qr(d),
        ],
      ),
    );
    return doc.save();
  }

  static pw.TextStyle _s(double size,
          {PdfColor color = _ink, bool bold = false}) =>
      pw.TextStyle(
          color: color,
          fontSize: size,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal);

  /// On every page: the DGOTIX logo and dgotix.com.
  static pw.Widget _brandBar(TripPdfData d, pw.Context ctx) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 6),
      margin: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: _line, width: 0.5))),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: <pw.Widget>[
          _mark(d),
          pw.Text('dgotix.com', style: _s(9, color: _brand, bold: true)),
        ],
      ),
    );
  }

  /// The DGOTIX logo; the wordmark in type when the drawing didn't load.
  static pw.Widget _mark(TripPdfData d) {
    final String? svg = d.logoSvg;
    if (svg != null && svg.trim().isNotEmpty) {
      try {
        return pw.SvgImage(svg: svg, height: 15);
      } catch (_) {
        // Falls through to the wordmark.
      }
    }
    return pw.Text('DGOTIX',
        style: const pw.TextStyle(
            color: _brand,
            fontWeight: pw.FontWeight.bold,
            fontSize: 13,
            letterSpacing: 1.5));
  }

  static pw.Widget _head(TripPdfData d) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(pdfSafe(d.title), style: _s(10, color: _brand, bold: true)),
          pw.SizedBox(height: 3),
          pw.Text(pdfSafe(d.tripName), style: _s(19, bold: true)),
          pw.SizedBox(height: 3),
          pw.Text(pdfSafe(d.details), style: _s(9.5, color: _muted)),
          pw.SizedBox(height: 2),
          pw.Text(pdfSafe(d.generated), style: _s(8, color: _muted)),
          pw.SizedBox(height: 8),
          pw.Container(height: 2, color: _brand),
        ],
      );

  static pw.Widget _section(String title) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 6),
        child: pw.Text(pdfSafe(title), style: _s(12, bold: true)),
      );

  static pw.Widget _pairs(List<TripPdfLine> lines) => pw.Container(
        decoration: pw.BoxDecoration(
            border: pw.Border.all(color: _line, width: 0.5),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4))),
        child: pw.Column(
          children: <pw.Widget>[
            for (int i = 0; i < lines.length; i++)
              pw.Container(
                color: i.isOdd ? _zebra : null,
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: pw.Row(
                  children: <pw.Widget>[
                    pw.Expanded(
                        child: pw.Text(pdfSafe(lines[i].$1),
                            style: _s(9.5, color: _muted))),
                    pw.Text(pdfSafe(lines[i].$2), style: _s(10, bold: true)),
                  ],
                ),
              ),
          ],
        ),
      );

  static pw.Widget _cell(String text,
          {bool head = false, bool end = false, PdfColor? color}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 4),
        child: pw.Text(pdfSafe(text),
            textAlign: end ? pw.TextAlign.end : pw.TextAlign.start,
            style: head
                ? _s(8.5, color: _ink, bold: true)
                : _s(8.5, color: color ?? _ink)),
      );

  /// Every expense, by date; repeats its header on each page.
  static pw.Widget _table(TripPdfData d) {
    return pw.Table(
      border: const pw.TableBorder(
          horizontalInside: pw.BorderSide(color: _line, width: 0.5),
          bottom: pw.BorderSide(color: _line, width: 0.5)),
      columnWidths: const <int, pw.TableColumnWidth>{
        0: pw.FlexColumnWidth(1.5),
        1: pw.FlexColumnWidth(3),
        2: pw.FlexColumnWidth(2.2),
        3: pw.FlexColumnWidth(2),
      },
      children: <pw.TableRow>[
        pw.TableRow(
          repeat: true,
          decoration: const pw.BoxDecoration(color: _tint),
          children: <pw.Widget>[
            _cell(d.headDate, head: true),
            _cell(d.headItem, head: true),
            _cell(d.headPaid, head: true, end: true),
            _cell(d.headValue, head: true, end: true),
          ],
        ),
        for (final TripPdfExpense e in d.expenses)
          pw.TableRow(
            children: <pw.Widget>[
              _cell(e.date),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  _cell(e.item),
                  if (e.description.isNotEmpty)
                    pw.Padding(
                      padding: const pw.EdgeInsets.fromLTRB(5, 0, 5, 4),
                      child: pw.Text(pdfSafe(e.description),
                          style: _s(7.5, color: _muted)),
                    ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: <pw.Widget>[
                  _cell(e.paid, end: true),
                  if (e.rate != null)
                    pw.Padding(
                      padding: const pw.EdgeInsets.fromLTRB(5, 0, 5, 4),
                      child: pw.Text(pdfSafe(e.rate!),
                          textAlign: pw.TextAlign.end,
                          style: _s(7, color: _muted)),
                    ),
                ],
              ),
              _cell(e.value, end: true),
            ],
          ),
      ],
    );
  }

  /// On every page: dgotix.com and the page number.
  static pw.Widget _footer(TripPdfData d, pw.Context ctx) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 8),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: <pw.Widget>[
            pw.Text('SmartBudget · DGOTIX · dgotix.com',
                style: _s(8, color: _muted)),
            pw.Text('${ctx.pageNumber} / ${ctx.pagesCount}',
                style: _s(8, color: _muted)),
          ],
        ),
      );

  /// Closing the report: a code to the app, for the next reader.
  static pw.Widget _qr(TripPdfData d) => pw.Inseparable(
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: <pw.Widget>[
            pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: d.qrLink,
              width: 46,
              height: 46,
              color: _ink,
              drawText: false,
            ),
            pw.SizedBox(width: 10),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  pw.Text(pdfSafe(d.qrNote), style: _s(9, bold: true)),
                  pw.SizedBox(height: 2),
                  pw.Text('dgotix.com', style: _s(9, color: _brand)),
                ],
              ),
            ),
          ],
        ),
      );
}

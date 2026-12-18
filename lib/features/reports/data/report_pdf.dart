import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Any character written in the Arabic script (Arabic, Persian, Urdu).
final RegExp _arabicScript = RegExp(r'[؀-ۿݐ-ݿﭐ-﻿]');

/// Drops invisible direction marks (LRM, RLM, embeddings, isolates), and
/// widens the gaps in Arabic-script text.
///
/// **The gap.** The PDF library shapes Arabic itself, and for some words it
/// emits the letters unshaped; where it does, the space that follows collapses
/// and two words print as one — "دار السلام" comes out "دارالسلام". It is the
/// library's bug, not ours: 3.13.1 is its newest release and still has it.
///
/// Doubling the space is the one remedy that works. A non-breaking space, a
/// zero-width space and a ZWNJ were each tried: the first changes nothing, and
/// the other two print as a missing-glyph box, because the bundled fonts have
/// no glyph for them.
///
/// The cost is that gaps between words the library sets correctly — most of
/// them — come out a little wide. That is the trade taken deliberately: a
/// slightly airy line is a blemish, two words run together is an error, and
/// which words are affected could not be predicted reliably enough to treat
/// them differently (see docs/REPORTS.md).
///
/// Latin, Cyrillic and CJK reports are untouched: the doubling applies only
/// where the text is in the Arabic script.
String pdfSafe(String s) {
  final String clean =
      s.replaceAll(RegExp('[\u200E\u200F\u202A-\u202E\u2066-\u2069]'), '');
  if (!_arabicScript.hasMatch(clean)) return clean;
  // Only single spaces, so running it twice changes nothing.
  return _figuresRtl(clean.replaceAll(RegExp('(?<! ) (?! )'), '  '));
}

/// In an Arabic-script line the PDF library sets a figure's "%" and its
/// leading sign on the wrong side of the digits ("%89", "7.6+"): they are
/// written on the other side here so they print where they belong ("89%",
/// "+7.6"). Its own output is left alone, so running it twice changes
/// nothing; a date's or a range's dash (a digit before it) is not a sign.
String _figuresRtl(String s) => s
    .replaceAllMapped(
        RegExp(r'(?<![\d\p{L}%])([+\-−])(\d[\d,]*(?:\.\d+)?)%', unicode: true),
        (Match m) => '%${m[2]}${m[1]}')
    .replaceAllMapped(RegExp(r'(?<![\d%])(\d[\d,]*(?:\.\d+)?)%(?![\d+\-−])'),
        (Match m) => '%${m[1]}')
    .replaceAllMapped(
        RegExp(r'(?<![\d\p{L}%])([+\-−])(\d[\d,]*(?:\.\d+)?)(?![\d%+\-−])',
            unicode: true),
        (Match m) => '${m[2]}${m[1]}');

/// A single label/value line in the report.
class ReportRow {
  const ReportRow(this.label, this.value,
      {this.share, this.change, this.changeUp});
  final String label;
  final String value;

  /// Its share of the table's total ("61%"), or null.
  final String? share;

  /// Against the period before ("+40.0%"), or null; [changeUp] colours it.
  final String? change;
  final bool? changeUp;
}

/// A line of the comparison table: this period against the one before it.
class ReportComparisonRow {
  const ReportComparisonRow(this.label, this.now, this.before, this.change,
      {this.up, this.yearAgo, this.yearAgoUp});

  final String label;
  final String now;
  final String before;

  /// Already formatted and signed by the caller ("+12.5%", "-3,000 DZD").
  final String change;

  /// true up, false down, null flat or not a direction worth colouring.
  /// Colour is never the only carrier: the sign is in [change] too, for a
  /// reader printing in black and white.
  final bool? up;

  /// The change against the same period a year earlier ("+8.0%"), or null
  /// when there is no such period; [yearAgoUp] colours it like [up].
  final String? yearAgo;
  final bool? yearAgoUp;
}

/// A small titled panel: the budget, the debts, the health score.
class ReportPanel {
  const ReportPanel({
    required this.title,
    required this.rows,
    this.meter,
    this.meterLabel,
    this.overMeter = false,
  });

  final String title;
  final List<ReportRow> rows;

  /// 0..1, drawn as a bar under the rows. Null leaves the panel plain.
  final double? meter;
  final String? meterLabel;

  /// Draws the meter in the warning colour: a budget already spent past its
  /// plan, for instance.
  final bool overMeter;
}

/// One month of the year chart.
class ReportTrendPoint {
  const ReportTrendPoint(this.label, this.income, this.expense, this.net);

  final String label;

  /// Minor units. The chart only ever compares them with each other, so no
  /// currency is needed.
  final int income;
  final int expense;

  /// Income minus expenses. Negative in a month that spent more than it
  /// took in, and the chart draws that below the line rather than hiding it.
  final int net;
}

/// A proportional bar in the "largest categories" strip.
class ReportBar {
  const ReportBar(this.label, this.value, this.ratio, {this.share});

  final String label;
  final String value;

  /// 0..1 of the largest bar in the set.
  final double ratio;

  /// The category's share of all spending, already formatted ("32%"). Null
  /// leaves it off.
  final String? share;
}

/// One line of the month-by-month table.
class ReportMonthRow {
  const ReportMonthRow(this.label, this.income, this.expense, this.saved,
      {this.savedSoFar, this.deficit = false});

  final String label;
  final String income;
  final String expense;

  /// Income minus expenses that month.
  final String saved;

  /// Running total of [saved] since the start of the period; null when the
  /// table has no such column.
  final String? savedSoFar;

  /// The month spent more than it took in: its saved figure prints red.
  final bool deficit;
}

/// One financial goal: how far it has come.
class ReportGoalRow {
  const ReportGoalRow(this.name, this.value, this.ratio);

  final String name;

  /// "saved / target", already formatted.
  final String value;

  /// saved / target, 0..1 (clamped by the drawing).
  final double ratio;
}

/// Everything the PDF needs, already localized & formatted by the caller so the
/// builder stays free of Flutter/context/l10n dependencies.
class ReportPdfData {
  const ReportPdfData({
    required this.title,
    required this.subtitle,
    required this.generatedLabel,
    required this.kpis,
    required this.incomeTitle,
    required this.income,
    required this.expenseTitle,
    required this.expenses,
    required this.emptyLabel,
    required this.footer,
    required this.isRtl,
    this.insightTitle,
    this.insight,
    this.logoSvg,
    this.comparisonTitle,
    this.comparison = const <ReportComparisonRow>[],
    this.noComparisonLabel,
    this.panels = const <ReportPanel>[],
    this.trendTitle,
    this.trend = const <ReportTrendPoint>[],
    this.trendLegend = const <String>[],
    this.topTitle,
    this.top = const <ReportBar>[],
    this.excludedNote,
    this.risksTitle,
    this.risks = const <String>[],
    this.headline,
    this.comparisonHeaders = const <String>[],
    this.trendHeight = 52,
    this.monthsTitle,
    this.monthsHeaders = const <String>[],
    this.months = const <ReportMonthRow>[],
    this.bestMonth,
    this.goalsTitle,
    this.goals = const <ReportGoalRow>[],
    this.showExpenseTable = true,
    this.summary,
    this.summaryWarning = false,
    this.qrLink,
    this.qrNote,
    this.renewalsTitle,
    this.renewals = const <ReportRow>[],
    this.givingTitle,
    this.giving = const <ReportRow>[],
    this.largestTitle,
    this.largest = const <ReportRow>[],
    this.incomeNote,
  });

  /// Under the income table: how many sources, and the largest one's
  /// share (half-year and year reports), or null.
  final String? incomeNote;

  /// The period's largest expenses (date · category · note, amount).
  final String? largestTitle;
  final List<ReportRow> largest;

  bool get hasLargest => largestTitle != null && largest.isNotEmpty;

  final String title; // functional report title
  final String subtitle; // period · year
  final String generatedLabel; // "Generated: yyyy-MM-dd"
  final List<ReportRow> kpis;
  final String incomeTitle;
  final List<ReportRow> income;
  final String expenseTitle;
  final List<ReportRow> expenses;
  final String emptyLabel;
  final String footer;
  final bool isRtl;

  /// The heading above the written commentary, and the commentary itself.
  /// Both null on a report without one — which is every report until the
  /// reader asks for it, and any report where the request did not come back.
  /// The rest of the page is identical either way.
  final String? insightTitle;
  final String? insight;

  /// The DGOTIX mark, as SVG source. Null falls back to the wordmark set in
  /// type, so a report is never blocked on an asset that failed to load.
  final String? logoSvg;

  /// This period against the one before it. Empty when there is no earlier
  /// period; [noComparisonLabel] then says so rather than leaving a gap.
  final String? comparisonTitle;
  final List<ReportComparisonRow> comparison;
  final String? noComparisonLabel;

  /// Budget, debts, health — whichever the account has anything to say about.
  final List<ReportPanel> panels;

  /// The twelve months of the year, as grouped bars.
  final String? trendTitle;
  final List<ReportTrendPoint> trend;

  /// The three words under the title that say which colour is which:
  /// income, expenses, left over, in that order. Colour is never the only
  /// carrier — every figure is also in the tables.
  final List<String> trendLegend;

  /// The largest expense categories, as proportional bars.
  final String? topTitle;
  final List<ReportBar> top;

  /// One line stating what the totals could not include. Null on the
  /// ordinary report, where nothing was left out.
  final String? excludedNote;

  /// The standing risks worth printing, already written as sentences in the
  /// report's language. Empty on an account with none, and the block is
  /// then not drawn at all.
  final String? risksTitle;
  final List<String> risks;

  bool get hasRisks => risksTitle != null && risks.isNotEmpty;

  /// The period in large type at the top ("December 2026", "Q4 2026").
  /// Null falls back to [title].
  final String? headline;

  /// Column titles over the comparison: this period, the one before, the
  /// change. Empty prints the table without them.
  final List<String> comparisonHeaders;

  /// Height of the income/expense chart, in points: small for a month,
  /// larger where there are months to compare.
  final double trendHeight;

  /// Each month of the period on its own line (quarter, half, year).
  final String? monthsTitle;

  /// Month, income, expenses, saved [, saved so far].
  final List<String> monthsHeaders;
  final List<ReportMonthRow> months;

  /// One highlighted sentence naming the best month for saving. Null on
  /// periods that do not show it or have no month that saved anything.
  final String? bestMonth;

  /// The account's financial goals and how far each has come.
  final String? goalsTitle;
  final List<ReportGoalRow> goals;

  /// Whether the full expense table prints. The largest categories already
  /// carry every amount on shorter reports; the year shows the whole list.
  final bool showExpenseTable;

  /// One or two plain sentences under the figures saying what they mean
  /// ("You kept 77% of your income… Better than the period before.").
  /// Worked out from the figures, not written by the assistant, so every
  /// reader gets it. Null when the period holds nothing.
  final String? summary;

  /// The period spent more than it took in: the summary is set in the
  /// expense colour rather than the brand's.
  final bool summaryWarning;

  /// A small QR code closing the report, leading to [qrLink], with
  /// [qrNote] beside it. Reports are printed and passed on; this is
  /// how the next reader finds the app. Null leaves the footer plain.
  final String? qrLink;
  final String? qrNote;

  bool get hasQr =>
      (qrLink?.isNotEmpty ?? false) && (qrNote?.isNotEmpty ?? false);

  /// Subscription charges due next month (monthly report): service, then
  /// date and amount.
  final String? renewalsTitle;
  final List<ReportRow> renewals;

  bool get hasRenewals => renewalsTitle != null && renewals.isNotEmpty;

  /// The year's zakat and charity (or giving): each amount, then its share
  /// of the income. Yearly report only.
  final String? givingTitle;
  final List<ReportRow> giving;

  bool get hasGiving => givingTitle != null && giving.isNotEmpty;

  bool get hasMonths => monthsTitle != null && months.isNotEmpty;

  bool get hasGoals => goalsTitle != null && goals.isNotEmpty;

  bool get hasInsight =>
      (insight?.trim().isNotEmpty ?? false) &&
      (insightTitle?.trim().isNotEmpty ?? false);

  bool get hasComparison =>
      comparisonTitle != null &&
      (comparison.isNotEmpty || noComparisonLabel != null);

  bool get hasTrend =>
      trendTitle != null &&
      trend.any((ReportTrendPoint p) => p.income > 0 || p.expense > 0);

  bool get hasTop => topTitle != null && top.isNotEmpty;
}

/// Builds a branded (DGOTIX) A4 PDF for a report. The caller supplies an
/// Arabic-capable font (bundled IBM Plex Sans Arabic) so Arabic renders and shapes correctly.
abstract final class ReportPdfBuilder {
  // Const PdfColor(r,g,b) with normalized channels (0xFF1680F7 etc.).
  static const PdfColor _brand = PdfColor(0.08627, 0.50196, 0.96863);
  static const PdfColor _ink = PdfColor(0.05882, 0.09020, 0.16471);
  static const PdfColor _muted = PdfColor(0.39216, 0.45490, 0.54510);
  static const PdfColor _line = PdfColor(0.88627, 0.90980, 0.94118);

  /// The brand at 8% over white, worked out here rather than written as an
  /// alpha: a PDF fill does not blend, so an alpha colour prints solid.
  static const PdfColor _tint = PdfColor(0.92690, 0.96016, 0.99749);

  /// Income green and expense red, dark enough to read on white and to stay
  /// legible when the page is printed in grey.
  static const PdfColor _up = PdfColor(0.08627, 0.53725, 0.32157);
  static const PdfColor _down = PdfColor(0.80392, 0.21569, 0.21569);

  /// The expense red at 7% over white, blended here because a PDF fill does
  /// not blend an alpha.
  static const PdfColor _warnTint = PdfColor(0.98627, 0.94510, 0.94510);

  /// The income green at 7% over white, blended for the same reason.
  static const PdfColor _upTint = PdfColor(0.93604, 0.96761, 0.95251);

  /// The soft blue-grey of the app's page, for alternate table rows.
  static const PdfColor _zebra = PdfColor(0.96863, 0.97647, 0.98824);

  /// [base]/[bold] are Arabic-capable fonts supplied by the caller (bundled
  /// TTFs), so export works fully offline. [fallback] covers letters they
  /// lack (Turkish ğ ş İ in Plex Sans Arabic).
  static Future<Uint8List> build(
    ReportPdfData data, {
    required pw.Font base,
    required pw.Font bold,
    List<pw.Font> fallback = const <pw.Font>[],
  }) async {
    final pw.Document doc = pw.Document(
      theme:
          pw.ThemeData.withFont(base: base, bold: bold, fontFallback: fallback),
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: data.isRtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        margin: const pw.EdgeInsets.fromLTRB(32, 28, 32, 28),
        header: (pw.Context ctx) => _header(data),
        footer: (pw.Context ctx) => _footer(data, ctx),
        build: (pw.Context ctx) => <pw.Widget>[
          _kpis(data),
          if (data.summary != null) ...<pw.Widget>[
            pw.SizedBox(height: 10),
            _summary(data.summary!, warning: data.summaryWarning),
          ],
          if (data.excludedNote != null) ...<pw.Widget>[
            pw.SizedBox(height: 8),
            _excluded(data.excludedNote!),
          ],
          pw.SizedBox(height: 14),
          if (data.hasComparison) ...<pw.Widget>[
            _comparison(data),
            pw.SizedBox(height: 13),
          ],
          // A month is read against the one before it, so its small chart
          // sits right under that comparison; longer periods draw theirs
          // after the month-by-month table it illustrates.
          if (data.hasTrend && !data.hasMonths) ...<pw.Widget>[
            _trend(data),
            pw.SizedBox(height: 13),
          ],
          if (data.hasMonths) ...<pw.Widget>[
            _monthsTable(data),
            pw.SizedBox(height: 14),
          ],
          if (data.hasTrend && data.hasMonths) ...<pw.Widget>[
            _trend(data),
            pw.SizedBox(height: 14),
          ],
          if (data.bestMonth != null) ...<pw.Widget>[
            _highlight(data.bestMonth!),
            pw.SizedBox(height: 13),
          ],
          if (data.panels.isNotEmpty) ...<pw.Widget>[
            _panels(data),
            pw.SizedBox(height: 13),
          ],
          if (data.hasTop) ...<pw.Widget>[
            // Kept on one page: the ranking split in two reads as two lists.
            pw.Inseparable(child: _top(data)),
            pw.SizedBox(height: 14),
          ],
          if (data.hasLargest) ...<pw.Widget>[
            _table(data.largestTitle!, data.largest, ''),
            pw.SizedBox(height: 13),
          ],
          if (data.hasRisks) ...<pw.Widget>[
            _risks(data),
            pw.SizedBox(height: 13),
          ],
          if (data.hasGiving) ...<pw.Widget>[
            _table(data.givingTitle!, data.giving, ''),
            pw.SizedBox(height: 13),
          ],
          if (data.hasGoals) ...<pw.Widget>[
            _goals(data),
            pw.SizedBox(height: 13),
          ],
          if (data.hasRenewals) ...<pw.Widget>[
            _table(data.renewalsTitle!, data.renewals, ''),
            pw.SizedBox(height: 13),
          ],
          _table(data.incomeTitle, data.income, data.emptyLabel,
              note: data.incomeNote),
          if (data.showExpenseTable) ...<pw.Widget>[
            pw.SizedBox(height: 13),
            _table(data.expenseTitle, data.expenses, data.emptyLabel),
          ],
          // The written analysis is its own part of the report, after the
          // figures and never mixed in with them. Kept whole: it starts on
          // the next page only when it does not fit on this one, so a short
          // report does not end on a near-empty page.
          if (data.hasInsight) ...<pw.Widget>[
            pw.SizedBox(height: 18),
            pw.Inseparable(child: _insight(data)),
          ],
          // Last thing on the last page: where the app can be found.
          if (data.hasQr) ...<pw.Widget>[
            pw.SizedBox(height: 18),
            _qr(data),
          ],
        ],
      ),
    );
    return doc.save();
  }

  static pw.Widget _header(ReportPdfData d) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: <pw.Widget>[
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: <pw.Widget>[
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  _mark(d),
                  pw.SizedBox(height: 4),
                  pw.Text(pdfSafe(d.headline ?? d.title),
                      style: const pw.TextStyle(
                          color: _ink,
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 20)),
                ],
              ),
            ),
            pw.SizedBox(width: 12),
            pw.Column(
              crossAxisAlignment: d.isRtl
                  ? pw.CrossAxisAlignment.start
                  : pw.CrossAxisAlignment.end,
              children: <pw.Widget>[
                if (d.headline != null) ...<pw.Widget>[
                  pw.Text(pdfSafe(d.title),
                      style: const pw.TextStyle(
                          color: _brand,
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 10)),
                  pw.SizedBox(height: 2),
                ],
                pw.Text(pdfSafe(d.subtitle),
                    style: const pw.TextStyle(color: _muted, fontSize: 9)),
                pw.SizedBox(height: 2),
                pw.Text(pdfSafe(d.generatedLabel),
                    style: const pw.TextStyle(color: _muted, fontSize: 8)),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Container(height: 2, color: _brand),
        pw.SizedBox(height: 14),
      ],
    );
  }

  /// The DGOTIX mark. The drawn logo when it was loaded, the wordmark set in
  /// type when it was not — an asset that failed to load must not cost the
  /// reader their report.
  static pw.Widget _mark(ReportPdfData d) {
    final String? svg = d.logoSvg;
    if (svg != null && svg.trim().isNotEmpty) {
      try {
        return pw.SvgImage(svg: svg, height: 17);
      } catch (_) {
        // A malformed asset falls through to the wordmark below.
      }
    }
    return pw.Text('DGOTIX',
        style: const pw.TextStyle(
            color: _brand,
            fontWeight: pw.FontWeight.bold,
            fontSize: 15,
            letterSpacing: 1.5));
  }

  /// What the totals could not include, stated under them rather than left
  /// for the reader to discover by adding the tables up themselves.
  static pw.Widget _excluded(String note) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: pw.BoxDecoration(
        color: _warnTint,
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Text(pdfSafe(note),
          style: const pw.TextStyle(color: _down, fontSize: 8)),
    );
  }

  /// This period beside the one before it.
  static pw.Widget _comparison(ReportPdfData d) {
    if (d.comparison.isEmpty) {
      return _section(
        d.comparisonTitle!,
        pw.Text(pdfSafe(d.noComparisonLabel ?? ''),
            style: const pw.TextStyle(color: _muted, fontSize: 9)),
      );
    }
    return _section(
      d.comparisonTitle!,
      pw.Column(
        children: <pw.Widget>[
          if (d.comparisonHeaders.length == 3)
            _headerRow(<String>['', ...d.comparisonHeaders],
                flex: const <int>[4, 3, 3, 2]),
          // With the same period a year earlier: a fifth column.
          if (d.comparisonHeaders.length == 4)
            _headerRow(<String>['', ...d.comparisonHeaders],
                flex: const <int>[4, 3, 3, 2, 2]),
          for (int i = 0; i < d.comparison.length; i++)
            _comparisonRow(d.comparison[i],
                last: i == d.comparison.length - 1,
                yearAgo: d.comparisonHeaders.length == 4),
        ],
      ),
    );
  }

  /// Column titles over a table, in small muted type on a tinted band.
  static pw.Widget _headerRow(List<String> cells, {required List<int> flex}) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      decoration: pw.BoxDecoration(
        color: _tint,
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Row(
        children: <pw.Widget>[
          for (int i = 0; i < cells.length; i++)
            pw.Expanded(
              flex: flex[i],
              child: pw.Text(pdfSafe(cells[i]),
                  style: const pw.TextStyle(
                      color: _muted,
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 8)),
            ),
        ],
      ),
    );
  }

  /// Each month of the period on its own line: what came in, what went
  /// out, what was left — and, over a half or a year, the running total.
  static pw.Widget _monthsTable(ReportPdfData d) {
    final bool running =
        d.months.any((ReportMonthRow r) => r.savedSoFar != null);
    final List<int> flex =
        running ? const <int>[3, 3, 3, 3, 3] : const <int>[3, 3, 3, 3];
    pw.Widget cell(String text, int f,
            {PdfColor colour = _ink, bool bold = false}) =>
        pw.Expanded(
          flex: f,
          child: pw.Text(pdfSafe(text),
              style: pw.TextStyle(
                  color: colour,
                  fontSize: 9,
                  fontWeight:
                      bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        );
    return _sectionRows(
      d.monthsTitle!,
      <pw.Widget>[
        if (d.monthsHeaders.length == flex.length)
          _headerRow(d.monthsHeaders, flex: flex),
        for (int i = 0; i < d.months.length; i++)
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 3, horizontal: 4),
            color: i.isOdd ? _zebra : null,
            child: pw.Row(
              children: <pw.Widget>[
                cell(d.months[i].label, flex[0], bold: true),
                cell(d.months[i].income, flex[1], colour: _up),
                cell(d.months[i].expense, flex[2], colour: _down),
                cell(d.months[i].saved, flex[3],
                    colour: d.months[i].deficit ? _down : _brand, bold: true),
                if (running) cell(d.months[i].savedSoFar ?? '', flex[4]),
              ],
            ),
          ),
      ],
      lead: 3,
    );
  }

  /// What the figures mean, in a sentence or two, on a soft band: blue for
  /// an ordinary period, red for one that spent more than it took in.
  static pw.Widget _summary(String text, {bool warning = false}) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: pw.BoxDecoration(
        color: warning ? _warnTint : _tint,
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Text(pdfSafe(text),
          style: pw.TextStyle(
              color: warning ? _down : _ink,
              fontWeight: pw.FontWeight.bold,
              fontSize: 10.5,
              lineSpacing: 2)),
    );
  }

  /// One sentence worth noticing, set on a soft green band.
  static pw.Widget _highlight(String text) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: pw.BoxDecoration(
        color: _upTint,
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Text(pdfSafe(text),
          style: const pw.TextStyle(
              color: _up, fontWeight: pw.FontWeight.bold, fontSize: 10)),
    );
  }

  /// The account's goals: name, saved against target, and a meter.
  static pw.Widget _goals(ReportPdfData d) {
    return _sectionRows(d.goalsTitle!, <pw.Widget>[
      for (final ReportGoalRow g in d.goals)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 7),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: <pw.Widget>[
              pw.Row(
                children: <pw.Widget>[
                  pw.Expanded(
                    child: pw.Text(pdfSafe(g.name),
                        style: const pw.TextStyle(color: _ink, fontSize: 9)),
                  ),
                  pw.Text(pdfSafe(g.value),
                      style: const pw.TextStyle(
                          color: _ink,
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 9)),
                ],
              ),
              pw.SizedBox(height: 3),
              _meter(g.ratio, colour: g.ratio >= 1 ? _up : _brand),
            ],
          ),
        ),
    ]);
  }

  static pw.Widget _comparisonRow(ReportComparisonRow r,
      {required bool last, bool yearAgo = false}) {
    final PdfColor tone = r.up == null ? _muted : (r.up! ? _up : _down);
    final PdfColor yaTone =
        r.yearAgoUp == null ? _muted : (r.yearAgoUp! ? _up : _down);
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      decoration: last
          ? null
          : const pw.BoxDecoration(
              border:
                  pw.Border(bottom: pw.BorderSide(color: _line, width: 0.5)),
            ),
      child: pw.Row(
        children: <pw.Widget>[
          pw.Expanded(
            flex: 4,
            child: pw.Text(pdfSafe(r.label),
                style: const pw.TextStyle(color: _ink, fontSize: 9)),
          ),
          pw.Expanded(
            flex: 3,
            child: pw.Text(pdfSafe(r.now),
                style: const pw.TextStyle(
                    color: _ink, fontWeight: pw.FontWeight.bold, fontSize: 9)),
          ),
          pw.Expanded(
            flex: 3,
            child: pw.Text(pdfSafe(r.before),
                style: const pw.TextStyle(color: _muted, fontSize: 9)),
          ),
          pw.Expanded(
            flex: 2,
            child: pw.Text(pdfSafe(r.change),
                style: pw.TextStyle(
                    color: tone, fontWeight: pw.FontWeight.bold, fontSize: 9)),
          ),
          if (yearAgo)
            pw.Expanded(
              flex: 2,
              child: pw.Text(pdfSafe(r.yearAgo ?? '—'),
                  style: pw.TextStyle(
                      color: yaTone,
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 9)),
            ),
        ],
      ),
    );
  }

  /// Budget, debts and health side by side.
  static pw.Widget _panels(ReportPdfData d) {
    return pw.Inseparable(
        child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: <pw.Widget>[
        for (int i = 0; i < d.panels.length; i++) ...<pw.Widget>[
          if (i > 0) pw.SizedBox(width: 10),
          pw.Expanded(child: _panel(d.panels[i])),
        ],
      ],
    ));
  }

  static pw.Widget _panel(ReportPanel p) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _line, width: 0.8),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(pdfSafe(p.title),
              style: const pw.TextStyle(
                  color: _muted, fontSize: 8, letterSpacing: 0.3)),
          pw.SizedBox(height: 6),
          for (final ReportRow r in p.rows)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 3),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: <pw.Widget>[
                  pw.Expanded(
                    child: pw.Text(pdfSafe(r.label),
                        style: const pw.TextStyle(color: _muted, fontSize: 8)),
                  ),
                  pw.Text(pdfSafe(r.value),
                      style: const pw.TextStyle(
                          color: _ink,
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 9)),
                ],
              ),
            ),
          if (p.meter != null) ...<pw.Widget>[
            pw.SizedBox(height: 5),
            _meter(p.meter!, over: p.overMeter),
            if (p.meterLabel != null) ...<pw.Widget>[
              pw.SizedBox(height: 3),
              pw.Text(pdfSafe(p.meterLabel!),
                  style: const pw.TextStyle(color: _muted, fontSize: 7)),
            ],
          ],
        ],
      ),
    );
  }

  /// A filled bar, clamped so a budget spent twice over still fits the panel.
  ///
  /// Built from two flexed halves rather than a fraction of the width: the
  /// PDF library has no fractional box, and integer flex divides exactly.
  /// The library mirrors a row's children on a right-to-left page, so the
  /// fill starts at the right there without anything being reversed here.
  static pw.Widget _meter(double ratio, {bool over = false, PdfColor? colour}) {
    final double v = ratio.isNaN ? 0 : ratio.clamp(0.0, 1.0);
    final int filled = (v * 1000).round();
    final List<pw.Widget> parts = <pw.Widget>[
      if (filled > 0)
        pw.Expanded(
          flex: filled,
          child: pw.Container(
            decoration: pw.BoxDecoration(
              color: colour ?? (over ? _down : _brand),
              borderRadius: pw.BorderRadius.circular(3),
            ),
          ),
        ),
      if (filled < 1000) pw.Expanded(flex: 1000 - filled, child: pw.SizedBox()),
    ];
    return pw.Container(
      height: 5,
      decoration: pw.BoxDecoration(
        color: _line,
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Row(children: parts),
    );
  }

  /// Twelve months, income and expense as paired columns.
  ///
  /// Drawn rather than charted: the chart widgets place their own axes and
  /// do not mirror for a right-to-left page. Drawn from rows, the library
  /// mirrors it for us, so January sits at the right in Arabic and at the
  /// left in English with one list and no special case.
  static pw.Widget _trend(ReportPdfData d) {
    final double height = d.trendHeight;
    final double deficit = (height / 4).clamp(13.0, 30.0);

    final List<ReportTrendPoint> points = d.trend;
    // Fewer months, wider bars: two months side by side should not look
    // like twelve.
    final double w = points.length <= 3
        ? 16
        : points.length <= 6
            ? 9
            : 5.5;
    final double gap = w < 8 ? 1.5 : 3;

    final int peak = points.fold<int>(
        1,
        (int m, ReportTrendPoint p) => <int>[
              m,
              p.income,
              p.expense,
              p.net.abs()
            ].reduce((int a, int b) => a > b ? a : b));

    // A month that spent more than it took in: its bar hangs below the line.
    final bool anyDeficit = points.any((ReportTrendPoint p) => p.net < 0);

    double up(int v) => v <= 0 ? 0 : (v / peak) * height;
    double down(int v) => v >= 0 ? 0 : (v.abs() / peak) * height;

    pw.Widget bar(double h, PdfColor colour) => pw.Container(
          width: w,
          height: h < 0.6 ? 0.6 : h,
          decoration: pw.BoxDecoration(
            color: colour,
            borderRadius: w >= 9
                ? const pw.BorderRadius.vertical(top: pw.Radius.circular(2))
                : null,
          ),
        );

    return _section(
      d.trendTitle!,
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: <pw.Widget>[
          if (d.trendLegend.length == 3) ...<pw.Widget>[
            _legend(d.trendLegend),
            pw.SizedBox(height: 8),
          ],
          pw.SizedBox(
            height: height,
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: <pw.Widget>[
                for (final ReportTrendPoint p in points)
                  pw.Expanded(
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.center,
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: <pw.Widget>[
                        bar(up(p.income), _up),
                        pw.SizedBox(width: gap),
                        bar(up(p.expense), _down),
                        pw.SizedBox(width: gap),
                        bar(up(p.net), _brand),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Container(height: 0.6, color: _line),
          if (anyDeficit)
            pw.SizedBox(
              height: deficit,
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  for (final ReportTrendPoint p in points)
                    pw.Expanded(
                      child: pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.center,
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: <pw.Widget>[
                          // The group above is three bars and two gaps wide
                          // and centred; this spacer makes this row the same
                          // width, so the deficit hangs exactly under its
                          // month's left-over bar.
                          pw.SizedBox(width: 2 * w + 2 * gap),
                          pw.Container(
                            width: w,
                            height: p.net < 0
                                ? down(p.net).clamp(0.6, deficit)
                                : 0,
                            color: _brand,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          pw.SizedBox(height: 4),
          pw.Row(
            children: <pw.Widget>[
              for (final ReportTrendPoint p in points)
                pw.Expanded(
                  child: pw.Center(
                    child: pw.Text(pdfSafe(p.label),
                        style: pw.TextStyle(
                            color: _muted,
                            fontSize: points.length <= 6 ? 8.5 : 7)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Income, expenses, left over — the three words that say which colour is
  /// which, in the report's own language.
  static pw.Widget _legend(List<String> labels) {
    const List<PdfColor> colours = <PdfColor>[_up, _down, _brand];
    return pw.Row(
      children: <pw.Widget>[
        for (int i = 0; i < 3; i++) ...<pw.Widget>[
          if (i > 0) pw.SizedBox(width: 12),
          pw.Container(width: 7, height: 7, color: colours[i]),
          pw.SizedBox(width: 4),
          pw.Text(pdfSafe(labels[i]),
              style: const pw.TextStyle(color: _muted, fontSize: 8)),
        ],
      ],
    );
  }

  /// The largest expense categories as proportional bars.
  static pw.Widget _top(ReportPdfData d) {
    return _sectionRows(d.topTitle!, <pw.Widget>[
      for (final ReportBar b in d.top)
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 6),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: <pw.Widget>[
              pw.Row(
                children: <pw.Widget>[
                  pw.Expanded(
                    child: pw.Text(pdfSafe(b.label),
                        style: const pw.TextStyle(color: _ink, fontSize: 9.5)),
                  ),
                  if (b.share != null) ...<pw.Widget>[
                    pw.Text(pdfSafe(b.share!),
                        style: const pw.TextStyle(color: _muted, fontSize: 8.5)),
                    pw.SizedBox(width: 10),
                  ],
                  pw.Text(pdfSafe(b.value),
                      style: const pw.TextStyle(
                          color: _ink,
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 9.5)),
                ],
              ),
              pw.SizedBox(height: 3),
              // Spending, so red — the same rule the chart follows.
              _meter(b.ratio, over: true),
            ],
          ),
        ),
    ], lead: 2);
  }

  /// What the figures warn about, one sentence each.
  ///
  /// These come from the health engine, which already works them out for its
  /// own screen; the report states them rather than computing them twice.
  static pw.Widget _risks(ReportPdfData d) {
    return _section(
      d.risksTitle!,
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: <pw.Widget>[
          for (final String risk in d.risks)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 4),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  pw.Container(
                      width: 3,
                      height: 9,
                      margin: const pw.EdgeInsets.only(top: 1),
                      color: _down),
                  pw.SizedBox(width: 6),
                  pw.Expanded(
                    child: pw.Text(pdfSafe(risk),
                        style: const pw.TextStyle(color: _ink, fontSize: 9)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// A titled block, so every section on the page carries the same heading.
  /// Kept whole: a short block (a chart, a comparison) moves to the next
  /// page rather than leaving its title alone at the foot of this one.
  static pw.Widget _section(String title, pw.Widget child) {
    return pw.Inseparable(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: <pw.Widget>[
          _title(title),
          pw.SizedBox(height: 7),
          child,
        ],
      ),
    );
  }

  /// A titled list that may run onto the next page. The title always stays
  /// with the first [lead] lines, so a heading is never left on its own.
  static pw.Widget _sectionRows(String title, List<pw.Widget> rows,
      {int lead = 1}) {
    final int n = rows.length < lead ? rows.length : lead;
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: <pw.Widget>[
        pw.Inseparable(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: <pw.Widget>[
              _title(title),
              pw.SizedBox(height: 7),
              ...rows.take(n),
            ],
          ),
        ),
        ...rows.skip(n),
      ],
    );
  }

  static pw.Widget _title(String title) => pw.Text(pdfSafe(title),
      style: const pw.TextStyle(
          color: _ink, fontWeight: pw.FontWeight.bold, fontSize: 12));

  static pw.Widget _footer(ReportPdfData d, pw.Context ctx) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 8),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: <pw.Widget>[
          pw.Text(pdfSafe(d.footer),
              style: const pw.TextStyle(color: _muted, fontSize: 8)),
          // Left to right in every language ("1 / 3", not "1/ 3").
          pw.Text('${ctx.pageNumber} / ${ctx.pagesCount}',
              textDirection: pw.TextDirection.ltr,
              style: const pw.TextStyle(color: _muted, fontSize: 8)),
        ],
      ),
    );
  }

  /// A small code to the site and one line beside it, closing the report.
  /// Reports are printed and passed on; this is how the next reader finds
  /// the app.
  static pw.Widget _qr(ReportPdfData d) {
    return pw.Inseparable(
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: <pw.Widget>[
          pw.Container(height: 0.5, color: _line),
          pw.SizedBox(height: 8),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: <pw.Widget>[
              pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: d.qrLink!,
                width: 40,
                height: 40,
                color: _ink,
                drawText: false,
              ),
              pw.SizedBox(width: 10),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: <pw.Widget>[
                    pw.Text(pdfSafe(d.qrNote!),
                        style: const pw.TextStyle(
                            color: _ink,
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 8.5)),
                    pw.SizedBox(height: 2),
                    pw.Text('dgotix.com',
                        style:
                            const pw.TextStyle(color: _brand, fontSize: 8.5)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _kpis(ReportPdfData d) {
    // Income green, expenses red, the rest blue — the colours the app's own
    // cards use, in the order the figures are given.
    const List<PdfColor> accents = <PdfColor>[_up, _down, _brand, _brand];
    const List<PdfColor> tints = <PdfColor>[_upTint, _warnTint, _tint, _tint];
    return pw.Row(
      children: <pw.Widget>[
        for (int i = 0; i < d.kpis.length; i++) ...<pw.Widget>[
          if (i > 0) pw.SizedBox(width: 8),
          pw.Expanded(
            child: _kpiBox(d.kpis[i],
                accent: accents[i % accents.length],
                tint: tints[i % tints.length]),
          ),
        ],
      ],
    );
  }

  static pw.Widget _kpiBox(ReportRow r,
      {required PdfColor accent, required PdfColor tint}) {
    return pw.Container(
      padding: const pw.EdgeInsets.fromLTRB(10, 9, 10, 10),
      decoration: pw.BoxDecoration(
        color: tint,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Container(
            width: 18,
            height: 3,
            margin: const pw.EdgeInsets.only(bottom: 6),
            decoration: pw.BoxDecoration(
              color: accent,
              borderRadius: pw.BorderRadius.circular(2),
            ),
          ),
          pw.Text(pdfSafe(r.label),
              style: const pw.TextStyle(color: _muted, fontSize: 8.5)),
          pw.SizedBox(height: 5),
          pw.Text(pdfSafe(r.value),
              style: pw.TextStyle(
                  color: accent, fontWeight: pw.FontWeight.bold, fontSize: 14)),
        ],
      ),
    );
  }

  /// The written commentary, set as plain paragraphs inside a tinted block
  /// so it reads as commentary rather than as another table.
  static pw.Widget _insight(ReportPdfData d) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: _tint,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: <pw.Widget>[
          pw.Text(pdfSafe(d.insightTitle!),
              style: const pw.TextStyle(
                  color: _ink, fontWeight: pw.FontWeight.bold, fontSize: 14)),
          pw.SizedBox(height: 4),
          pw.Text('DGOTIX AI',
              style: const pw.TextStyle(
                  color: _brand,
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 8,
                  letterSpacing: 1)),
          pw.SizedBox(height: 10),
          for (final String line in d.insight!.split('\n'))
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 6),
              child: pw.Text(pdfSafe(line),
                  style: const pw.TextStyle(
                      color: _ink, fontSize: 10.5, lineSpacing: 3)),
            ),
        ],
      ),
    );
  }

  static pw.Widget _table(String title, List<ReportRow> rows, String empty,
      {String? note}) {
    final bool extra =
        rows.any((ReportRow r) => r.share != null || r.change != null);
    return _sectionRows(title, <pw.Widget>[
      if (rows.isEmpty)
        pw.Text(pdfSafe(empty),
            style: const pw.TextStyle(color: _muted, fontSize: 10))
      else
        for (final ReportRow r in rows)
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 4),
            decoration: const pw.BoxDecoration(
              border: pw.Border(bottom: pw.BorderSide(color: _line)),
            ),
            child: pw.Row(
              children: <pw.Widget>[
                pw.Expanded(
                  child: pw.Text(pdfSafe(r.label),
                      style: const pw.TextStyle(color: _ink, fontSize: 10)),
                ),
                pw.SizedBox(width: 10),
                // A source's weight and its move, beside its amount.
                if (extra) ...<pw.Widget>[
                  pw.SizedBox(
                    width: 38,
                    child: pw.Text(pdfSafe(r.share ?? ''),
                        style: const pw.TextStyle(color: _muted, fontSize: 9)),
                  ),
                  pw.SizedBox(
                    width: 48,
                    child: pw.Text(pdfSafe(r.change ?? ''),
                        style: pw.TextStyle(
                            color: r.changeUp == null
                                ? _muted
                                : (r.changeUp! ? _up : _down),
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 9)),
                  ),
                ],
                pw.Text(pdfSafe(r.value),
                    style: const pw.TextStyle(
                        color: _ink,
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 10)),
              ],
            ),
          ),
      if (note != null)
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 6),
          child: pw.Text(pdfSafe(note),
              style: const pw.TextStyle(color: _muted, fontSize: 9)),
        ),
    ], lead: 2);
  }
}

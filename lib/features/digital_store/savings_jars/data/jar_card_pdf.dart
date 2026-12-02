import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_card.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_layout.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_texts.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_themes.dart';

/// The savings card as a print-ready PDF: vector shapes and real text (never
/// a screenshot), one page, A4 or A3, portrait or landscape. Laid out like
/// the screen preview ([JarLayout]), scaled to the paper, so every jar stays
/// inside the page.
abstract final class JarCardPdf {
  static PdfPageFormat formatOf(JarCard c) {
    final PdfPageFormat base =
        c.paper == JarPaper.a3 ? PdfPageFormat.a3 : PdfPageFormat.a4;
    return c.landscape ? base.landscape : base.portrait;
  }

  static Future<Uint8List> build(
    JarCard card,
    JarCardTexts texts, {
    required pw.Font base,
    required pw.Font bold,
    List<pw.Font> fallback = const <pw.Font>[],
    String? logoSvg,
    String? logoMonoSvg,
  }) async {
    final PdfPageFormat format = formatOf(card);
    // Everything is drawn at A4 sizes times k (A3 is √2 bigger).
    final double k = (card.landscape ? format.height : format.width) / 595.0;
    final JarTheme t = JarThemes.byId(card.themeId);

    final pw.Document doc = pw.Document(
      title: card.name,
      author: 'DGOTIX · SmartBudget',
      theme:
          pw.ThemeData.withFont(base: base, bold: bold, fontFallback: fallback),
    );
    doc.addPage(
      pw.Page(
        pageFormat: format,
        margin: pw.EdgeInsets.zero,
        textDirection: texts.rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        build: (pw.Context ctx) => _page(card, texts, t, format, k,
            t.dark ? (logoMonoSvg ?? logoSvg) : logoSvg),
      ),
    );
    return doc.save();
  }

  static PdfColor _c(int argb) => PdfColor.fromInt(argb);

  static pw.Widget _page(JarCard card, JarCardTexts texts, JarTheme t,
      PdfPageFormat format, double k, String? logo) {
    final double padX = 28 * k;
    final double padTop = 24 * k;
    final double padBottom = 20 * k;
    final double innerW = format.width - 2 * padX;

    // Fixed bands, so the grid gets an exact height and can't overflow.
    final double brandH = 26 * k;
    final double headerH = 78 * k;
    final double progressH = 56 * k;
    final double linesH = 24 * k;
    final double footerH = 18 * k;
    final double gapS = 10 * k;
    final double gapM = 12 * k;
    final double gridH = format.height -
        padTop -
        padBottom -
        brandH -
        headerH -
        progressH -
        linesH -
        footerH -
        gapM * 3 -
        gapS * 2;

    final PdfColor ink = _c(t.ink);
    final PdfColor muted = _c(t.muted);
    final PdfColor accent = _c(t.accent);

    pw.Widget brandRow() {
      pw.Widget mark = pw.Text('DGOTIX',
          style: pw.TextStyle(
              color: accent,
              fontWeight: pw.FontWeight.bold,
              fontSize: 14 * k,
              letterSpacing: 1.4));
      if (logo != null && logo.trim().isNotEmpty) {
        try {
          mark = pw.SvgImage(svg: logo, height: 18 * k);
        } catch (_) {/* the wordmark above */}
      }
      return pw.SizedBox(
        height: brandH,
        child: pw.Row(
          children: <pw.Widget>[
            mark,
            pw.Spacer(),
            pw.Text('SmartBudget',
                textDirection: pw.TextDirection.ltr,
                style: pw.TextStyle(
                    color: t.dark ? ink : accent,
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 15 * k)),
          ],
        ),
      );
    }

    return pw.Container(
      color: _c(t.page),
      padding: pw.EdgeInsets.fromLTRB(padX, padTop, padX, padBottom),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: <pw.Widget>[
          brandRow(),
          pw.SizedBox(height: gapM),
          _header(card, texts, t, k, headerH),
          pw.SizedBox(height: gapM),
          _grid(card, t, k, innerW, gridH, texts.rtl),
          pw.SizedBox(height: gapM),
          _progress(card, texts, t, k, progressH, innerW),
          pw.SizedBox(height: gapS),
          pw.SizedBox(
            height: linesH,
            child: pw.Row(
              children: <pw.Widget>[
                pw.Expanded(
                    child: _line(texts.nameLine, card.owner, ink, muted, k)),
                pw.SizedBox(width: 16 * k),
                pw.Expanded(
                    flex: 2,
                    child: _line(texts.notesLine, card.note, ink, muted, k)),
              ],
            ),
          ),
          pw.SizedBox(height: gapS),
          pw.SizedBox(
            height: footerH,
            child: pw.Row(
              children: <pw.Widget>[
                pw.Text(texts.tagline,
                    style: pw.TextStyle(
                        color: accent,
                        fontSize: 9 * k,
                        fontWeight: pw.FontWeight.bold)),
                pw.Spacer(),
                pw.Text('dgotix.com',
                    textDirection: pw.TextDirection.ltr,
                    style: pw.TextStyle(color: muted, fontSize: 9 * k)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _header(
      JarCard card, JarCardTexts texts, JarTheme t, double k, double h) {
    final PdfColor on = _c(t.onHeader);
    final bool outlined = t.header == t.page;
    return pw.Container(
      height: h,
      padding: pw.EdgeInsets.symmetric(horizontal: 18 * k, vertical: 8 * k),
      decoration: pw.BoxDecoration(
        color: _c(t.header),
        borderRadius: pw.BorderRadius.circular(14 * k),
        border: outlined
            ? pw.Border.all(color: _c(t.jarBorder), width: 0.8)
            : null,
      ),
      child: pw.Row(
        children: <pw.Widget>[
          pw.Expanded(
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                pw.Text(texts.heading,
                    style: pw.TextStyle(color: on, fontSize: 10 * k)),
                pw.SizedBox(height: 2 * k),
                pw.Text(card.name,
                    maxLines: 1,
                    style: pw.TextStyle(
                        color: on,
                        fontSize: 19 * k,
                        fontWeight: pw.FontWeight.bold)),
              ],
            ),
          ),
          pw.SizedBox(width: 12 * k),
          pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: <pw.Widget>[
              pw.Text(JarMoney.withSymbol(card.target),
                  style: pw.TextStyle(
                      color: outlined ? _c(t.accent) : on,
                      fontSize: 19 * k,
                      fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 4 * k),
              pw.Container(
                padding: pw.EdgeInsets.symmetric(
                    horizontal: 8 * k, vertical: 2 * k),
                decoration: pw.BoxDecoration(
                  color: outlined ? _c(t.page) : _c(t.accent),
                  border: pw.Border.all(color: on, width: 0.5),
                  borderRadius: pw.BorderRadius.circular(99),
                ),
                child: pw.Text(texts.jarsLabel,
                    style: pw.TextStyle(
                        color: outlined ? on : _c(t.onHeader),
                        fontSize: 9 * k,
                        fontWeight: pw.FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The jars, each placed at its own spot (RTL pages count from the right).
  static pw.Widget _grid(JarCard card, JarTheme t, double k, double w,
      double h, bool rtl) {
    final double gap = 5 * k;
    final JarGrid g = JarLayout.grid(card.count, w, h, gap: gap);
    return pw.SizedBox(
      width: w,
      height: h,
      child: pw.Stack(
        children: <pw.Widget>[
          for (int i = 0; i < card.count; i++)
            () {
              final int col = i % g.columns;
              final int row = i ~/ g.columns;
              final double x = rtl
                  ? w - (col + 1) * g.cellWidth - col * gap
                  : col * (g.cellWidth + gap);
              final double y = row * (g.cellHeight + gap);
              return pw.Positioned(
                left: x,
                top: y,
                child: pw.SizedBox(
                  width: g.cellWidth,
                  height: g.cellHeight,
                  child: pw.Center(
                      child: _jar(card, i, t, g.cellWidth, g.cellHeight)),
                ),
              );
            }(),
        ],
      ),
    );
  }

  static pw.Widget _jar(JarCard card, int i, JarTheme t, double cw, double ch) {
    final double w =
        cw < ch / JarLayout.jarAspect ? cw : ch / JarLayout.jarAspect;
    final double h = w * JarLayout.jarAspect;
    final bool done = card.done.contains(i);
    final PdfColor fg = _c(done ? t.onDone : t.ink);
    final PdfColor fill = _c(done ? t.doneFill : t.jarFill);
    return pw.SizedBox(
      width: w,
      height: h,
      child: pw.Column(
        children: <pw.Widget>[
          pw.Container(
            width: w * 0.62,
            height: h * 0.12,
            decoration: pw.BoxDecoration(
              color: _c(t.jarLid),
              borderRadius: pw.BorderRadius.only(
                topLeft: pw.Radius.circular(w * 0.06),
                topRight: pw.Radius.circular(w * 0.06),
              ),
            ),
          ),
          pw.Container(
            width: w,
            height: h * 0.88,
            decoration: pw.BoxDecoration(
              color: fill,
              borderRadius: pw.BorderRadius.circular(w * 0.2),
              border: pw.Border.all(
                  color: _c(done ? t.doneFill : t.jarBorder),
                  width: (w * 0.025).clamp(0.5, 1.6)),
            ),
            padding: pw.EdgeInsets.symmetric(horizontal: w * 0.06),
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: <pw.Widget>[
                if (done)
                  _tick(h * 0.2, fg)
                else
                  pw.Text('${i + 1}',
                      style: pw.TextStyle(
                          color: _c(t.accent),
                          fontSize: h * 0.2,
                          fontWeight: pw.FontWeight.bold)),
                pw.FittedBox(
                  fit: pw.BoxFit.scaleDown,
                  child: pw.Text(JarMoney.jar(card, i),
                      textDirection: pw.TextDirection.ltr,
                      style: pw.TextStyle(
                          color: fg,
                          fontSize: h * 0.14,
                          fontWeight: pw.FontWeight.bold)),
                ),
                if (done)
                  pw.Text('${i + 1}',
                      style: pw.TextStyle(color: fg, fontSize: h * 0.1)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// A drawn tick (no font needed for ✓).
  static pw.Widget _tick(double size, PdfColor colour) => pw.CustomPaint(
        size: PdfPoint(size, size),
        painter: (PdfGraphics canvas, PdfPoint s) {
          canvas
            ..setStrokeColor(colour)
            ..setLineWidth(s.x * 0.14)
            ..setLineCap(PdfLineCap.round)
            ..setLineJoin(PdfLineJoin.round)
            // PDF's y axis points up.
            ..moveTo(s.x * 0.15, s.y * 0.5)
            ..lineTo(s.x * 0.42, s.y * 0.22)
            ..lineTo(s.x * 0.88, s.y * 0.8)
            ..strokePath();
        },
      );

  static pw.Widget _progress(JarCard card, JarCardTexts texts, JarTheme t,
      double k, double h, double w) {
    final double p = card.progress.clamp(0.0, 1.0);
    return pw.SizedBox(
      height: h,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: <pw.Widget>[
          pw.Row(
            children: <pw.Widget>[
              pw.Text('${texts.saved}: ${JarMoney.withSymbol(card.saved)}',
                  style: pw.TextStyle(
                      color: _c(t.ink),
                      fontSize: 10 * k,
                      fontWeight: pw.FontWeight.bold)),
              pw.Spacer(),
              pw.Text(JarMoney.percent(p),
                  textDirection: pw.TextDirection.ltr,
                  style: pw.TextStyle(
                      color: _c(t.accent),
                      fontSize: 11 * k,
                      fontWeight: pw.FontWeight.bold)),
            ],
          ),
          pw.SizedBox(height: 5 * k),
          pw.Container(
            height: 9 * k,
            decoration: pw.BoxDecoration(
              color: _c(t.jarBorder),
              borderRadius: pw.BorderRadius.circular(99),
            ),
            alignment:
                texts.rtl ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
            child: p <= 0
                ? pw.SizedBox()
                : pw.Container(
                    width: w * p,
                    height: 9 * k,
                    decoration: pw.BoxDecoration(
                      color: _c(t.accent),
                      borderRadius: pw.BorderRadius.circular(99),
                    ),
                  ),
          ),
          pw.SizedBox(height: 4 * k),
          pw.Text('${texts.remaining}: ${JarMoney.withSymbol(card.remaining)}',
              style: pw.TextStyle(color: _c(t.muted), fontSize: 9 * k)),
        ],
      ),
    );
  }

  static pw.Widget _line(
          String label, String value, PdfColor ink, PdfColor muted, double k) =>
      pw.Container(
        alignment: pw.Alignment.bottomLeft,
        padding: pw.EdgeInsets.only(bottom: 2 * k),
        decoration: pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: muted, width: 0.5)),
        ),
        child: pw.RichText(
          maxLines: 1,
          text: pw.TextSpan(children: <pw.InlineSpan>[
            pw.TextSpan(
                text: '$label: ',
                style: pw.TextStyle(color: muted, fontSize: 9 * k)),
            pw.TextSpan(
                text: value,
                style: pw.TextStyle(
                    color: ink, fontSize: 10 * k, fontWeight: pw.FontWeight.bold)),
          ]),
        ),
      );
}

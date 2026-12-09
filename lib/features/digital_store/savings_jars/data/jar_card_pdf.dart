import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:smartbudget/core/print/print_layout.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_card.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_cells.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_layout.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_texts.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_themes.dart';

/// What a card's PDF draws besides its own data: the logos, the owl and the
/// QR code, all loaded by the caller (bundled files, no network).
class JarPdfArt {
  const JarPdfArt({
    this.logoSvg,
    this.logoMonoSvg,
    this.owlPng,
    this.qrSvg,
  });

  final String? logoSvg;
  final String? logoMonoSvg;
  final Uint8List? owlPng;
  final String? qrSvg;
}

/// The savings card as a print-ready PDF: vector shapes and real text (only
/// the owl is a picture), embedded fonts, one page on A5, A4, A3 or Letter,
/// portrait or landscape. Laid out with the same bands as the screen
/// preview ([JarPageMetrics]) and placed on the sheet by the shared print
/// engine ([PrintLayout]): proportions kept, nothing past the margins.
abstract final class JarCardPdf {
  /// Real-size jars at 100 %: the card cut out at its own size, as many
  /// copies as the sheet holds. Every other case is one card placed by
  /// [placementOf].
  static bool tiles(JarCard c) =>
      c.jarMm != null && c.layout.fit == PrintFit.original;

  /// The sheet the card prints on. Tiled real-size cards: the smallest of
  /// the chosen paper and A3 that holds them, turned if wider than tall.
  /// Otherwise the chosen paper, in the chosen orientation.
  static PdfPageFormat formatOf(JarCard c) {
    if (tiles(c)) {
      return sheetFor(metricsOf(c), c.paper) ??
          sheetFor(metricsOf(c), JarPaper.a3) ??
          PdfPageFormat.a3;
    }
    final PdfPageFormat base = paperFormat(c.paper);
    return c.landscape ? base.landscape : base.portrait;
  }

  static PdfPageFormat paperFormat(JarPaper p) => switch (p) {
        JarPaper.a5 => PdfPageFormat.a5,
        JarPaper.a4 => PdfPageFormat.a4,
        JarPaper.a3 => PdfPageFormat.a3,
        JarPaper.letter => PdfPageFormat.letter,
      };

  /// Where the card sits on [formatOf] (not used for tiled cards). A
  /// full-page card fills the sheet inside its margins; a real-size card
  /// is fitted or scaled as chosen.
  static PrintPlacement placementOf(JarCard c) {
    final JarPageMetrics m = metricsOf(c);
    final PdfPageFormat f = formatOf(c);
    final PrintSetup s = c.jarMm == null
        ? c.layout.copyWith(fit: PrintFit.fitPage)
        : c.layout;
    return PrintLayout.place(
      contentWidth: m.width,
      contentHeight: m.height,
      pageWidth: f.width,
      pageHeight: f.height,
      setup: s,
      natural: m.pt,
    );
  }

  /// Whether [c] can go on paper [p] (in its orientation, or turned for
  /// tiled real-size cards) without anything cut off.
  static bool fits(JarCard c, JarPaper p) {
    if (tiles(c)) return sheetFor(metricsOf(c), p) != null;
    final JarCard on = c.copyWith(paper: p);
    return placementOf(on).fits;
  }

  /// Whether [mm] jars for [c] fit at least an A3 sheet.
  static bool sizeFits(JarCard c, int mm) =>
      sheetFor(metricsOf(c.copyWith(jarMm: mm)), JarPaper.a3) != null;

  /// The biggest custom scale (percent of real size) that fits the sheet.
  static int maxScalePct(JarCard c) {
    final JarPageMetrics m = metricsOf(c);
    final PdfPageFormat f = formatOf(c.copyWith(
        layout: c.layout.copyWith(fit: PrintFit.custom)));
    return PrintLayout.maxScalePct(
      contentWidth: m.width,
      contentHeight: m.height,
      pageWidth: f.width,
      pageHeight: f.height,
      marginMm: c.layout.marginMm,
      natural: m.pt,
    );
  }

  static JarPageMetrics metricsOf(JarCard c) => JarPageMetrics.forCard(
        count: c.count,
        jarMm: c.jarMm,
        landscape: c.landscape,
        pen: c.pen,
        // A full page is drawn at A4 (595 pt wide) and scaled to the paper.
        paperScale: c.landscape
            ? paperFormat(c.paper).height / 842
            : paperFormat(c.paper).width / 595,
      );

  /// Space around a cut-out card on its sheet.
  static const double _margin = 10 * PdfPageFormat.mm;
  static const double _between = 6 * PdfPageFormat.mm;

  /// [p] upright, or turned if only that way holds the card; null when
  /// the card is bigger than the paper.
  static PdfPageFormat? sheetFor(JarPageMetrics m, JarPaper p) {
    bool fits(PdfPageFormat f) =>
        m.widthPt + 2 * _margin <= f.width + 0.01 &&
        m.heightPt + 2 * _margin <= f.height + 0.01;
    final PdfPageFormat f = paperFormat(p);
    if (fits(f.portrait)) return f.portrait;
    if (fits(f.landscape)) return f.landscape;
    return null;
  }

  /// How many copies of a real-size card fit on its sheet (up to 4), as
  /// columns × rows.
  static (int, int) copiesOn(PdfPageFormat f, JarPageMetrics m) {
    int across(double room, double size) {
      int n = 1;
      while (n < 4 && (n + 1) * size + n * _between <= room) {
        n++;
      }
      return n;
    }

    final int cols = across(f.width - 2 * _margin, m.widthPt);
    final int rows = across(f.height - 2 * _margin, m.heightPt);
    return cols * rows > 4 ? (cols, 4 ~/ cols) : (cols, rows);
  }

  /// The printable area on the sheet, as fractions of its width and height
  /// (left, top, right, bottom), for the preview's margin guides; null
  /// when the card may run to the edge.
  static (double, double, double, double)? safeArea(JarCard c) {
    final PdfPageFormat f = formatOf(c);
    final double mPt = tiles(c)
        ? _margin
        : c.layout.marginMm * PrintLayout.ptPerMm;
    if (mPt <= 0) return null;
    return (mPt / f.width, mPt / f.height, mPt / f.width, mPt / f.height);
  }

  static Future<Uint8List> build(
    JarCard card,
    JarCardTexts texts, {
    required pw.Font base,
    required pw.Font bold,
    List<pw.Font> fallback = const <pw.Font>[],
    JarPdfArt art = const JarPdfArt(),
  }) async {
    final PdfPageFormat format = formatOf(card);
    final JarPageMetrics m = metricsOf(card);
    final bool tiled = tiles(card);
    final PrintPlacement? at = tiled ? null : placementOf(card);
    // Everything is laid out in design units times k (points per unit).
    final double k = at?.scale ?? m.pt;
    final JarTheme t = JarThemes.resolve(card.themeId, card.accent);

    final pw.Document doc = pw.Document(
      title: texts.title,
      author: 'DGOTIX · SmartBudget',
      creator: 'SmartBudget',
      theme:
          pw.ThemeData.withFont(base: base, bold: bold, fontFallback: fallback),
    );
    final _Draw d = _Draw(card, texts, t, m, k, art);
    doc.addPage(
      pw.Page(
        pageFormat: format,
        margin: pw.EdgeInsets.zero,
        textDirection: texts.rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        build: (pw.Context ctx) {
          if (at != null) {
            return pw.Stack(
              children: <pw.Widget>[
                pw.Positioned(left: at.left, top: at.top, child: d.page()),
              ],
            );
          }
          // Real size: the card as many times as the sheet holds, each in
          // a dashed cut line, printed at 100 %.
          final (int cols, int rows) = copiesOn(format, m);
          final double w = m.widthPt;
          final double h = m.heightPt;
          final double left0 = (format.width - cols * w - (cols - 1) * _between) / 2;
          return pw.Stack(
            children: <pw.Widget>[
              for (int r = 0; r < rows; r++)
                for (int c = 0; c < cols; c++)
                  pw.Positioned(
                    left: left0 + c * (w + _between),
                    top: _margin + r * (h + _between),
                    child: pw.Container(
                      width: w,
                      height: h,
                      foregroundDecoration: pw.BoxDecoration(
                        border: pw.Border.all(
                          color: PdfColors.grey600,
                          width: 0.6,
                          style: pw.BorderStyle.dashed,
                        ),
                      ),
                      child: d.page(),
                    ),
                  ),
            ],
          );
        },
      ),
    );
    return doc.save();
  }
}

PdfColor _c(int argb) => PdfColor.fromInt(argb);

class _Draw {
  _Draw(this.card, this.texts, this.t, this.m, this.k, this.art);
  final JarCard card;
  final JarCardTexts texts;
  final JarTheme t;
  final JarPageMetrics m;
  final double k;
  final JarPdfArt art;

  bool get rtl => texts.rtl;

  /// A small real-size card: footer and lines drawn smaller to fit.
  bool get compact => m.realSize;
  double get f => compact ? 0.75 : 1;
  double get w => m.width * k;
  double get h => m.height * k;

  /// [x] measured from the start side (right in RTL) to a left offset.
  double _left(double x, double width, double box) =>
      rtl ? box - x - width : x;

  pw.Widget page() {
    final double pad = m.pad * k;
    final double gap = m.gap * k;
    return pw.Container(
      width: w,
      height: h,
      decoration: pw.BoxDecoration(
        gradient: pw.LinearGradient(
          begin: pw.Alignment.topCenter,
          end: pw.Alignment.bottomCenter,
          colors: <PdfColor>[_c(t.page), _c(t.pageAlt)],
        ),
      ),
      child: pw.Stack(
        children: <pw.Widget>[
          if (card.decor && t.decor != JarDecor.none)
            for (final DecorSpot s in DecorSpot.page)
              pw.Positioned(
                left: _left(s.x * w - s.size * k / 2, s.size * k, w),
                top: s.y * h - s.size * k / 2,
                child: _shape(
                    t.decor,
                    s.size * k,
                    s.strong
                        ? _c(t.accent)
                        : _c(JarTheme.mix(t.accent, t.page, 0.45))),
              ),
          pw.Positioned(
            left: pad,
            top: pad,
            child: pw.SizedBox(
              width: m.innerW * k,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: <pw.Widget>[
                  pw.SizedBox(height: m.headerH * k, child: _header()),
                  pw.SizedBox(height: gap),
                  _grid(),
                  if (m.trackH > 0) ...<pw.Widget>[
                    pw.SizedBox(height: gap),
                    pw.SizedBox(height: m.trackH * k, child: _track()),
                  ],
                  pw.SizedBox(height: gap),
                  pw.SizedBox(height: m.footerH * k, child: _footer()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _logo(double height) {
    final String? svg = t.dark ? (art.logoMonoSvg ?? art.logoSvg) : art.logoSvg;
    if (svg != null && svg.trim().isNotEmpty) {
      try {
        return pw.SvgImage(svg: svg, height: height);
      } catch (_) {/* the wordmark below */}
    }
    return pw.Text('DGOTIX',
        style: pw.TextStyle(
            color: _c(t.accent),
            fontWeight: pw.FontWeight.bold,
            fontSize: height * 0.8,
            letterSpacing: 1.2));
  }

  pw.Widget _header() {
    final double s = m.headerScale * k;
    final pw.Widget block = pw.Column(
      children: <pw.Widget>[
        pw.SizedBox(
          height: 20 * s,
          child: pw.Row(
            children: <pw.Widget>[
              _logo(15 * s),
              pw.Spacer(),
              pw.Text('SmartBudget',
                  textDirection: pw.TextDirection.ltr,
                  style: pw.TextStyle(
                      color: t.dark ? _c(t.ink) : _c(t.accent),
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 13 * s)),
            ],
          ),
        ),
        pw.SizedBox(height: 8 * s),
        pw.Container(
          height: 70 * s,
          padding: pw.EdgeInsets.symmetric(horizontal: 22 * s),
          alignment: pw.Alignment.center,
          decoration: pw.BoxDecoration(
            color: _c(t.header),
            borderRadius: pw.BorderRadius.circular(35 * s),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: <pw.Widget>[
              // What the user saves for, in a white badge.
              if (card.goal != JarGoal.none) ...<pw.Widget>[
                pw.Container(
                  width: 50 * s,
                  height: 50 * s,
                  padding: pw.EdgeInsets.all(9 * s),
                  decoration: const pw.BoxDecoration(
                      color: PdfColors.white, shape: pw.BoxShape.circle),
                  child: _pieces(card.goal.art, 32 * s, 32 * s,
                      (InkRole role) => _c(_goalInk(role))),
                ),
                pw.SizedBox(width: 10 * s),
              ],
              pw.Flexible(
                child: pw.FittedBox(
                  fit: pw.BoxFit.scaleDown,
                  child: _say(
                    texts.title,
                    pw.TextStyle(
                        color: _c(t.onHeader),
                        fontSize: 30 * s,
                        fontWeight: pw.FontWeight.bold),
                    numbers: pw.TextStyle(
                        color: _c(t.highlight),
                        fontSize: 36 * s,
                        fontWeight: pw.FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 8 * s),
        pw.Container(
          height: 40 * s,
          padding: pw.EdgeInsets.symmetric(horizontal: 18 * s),
          alignment: pw.Alignment.center,
          decoration: pw.BoxDecoration(
            color: _c(t.ribbon),
            borderRadius: pw.BorderRadius.circular(20 * s),
            border: pw.Border.all(color: _c(t.jarBorder), width: 1.5 * k),
          ),
          child: pw.FittedBox(
            fit: pw.BoxFit.scaleDown,
            child: _say(
                texts.toSave,
                pw.TextStyle(
                    color: _c(t.onRibbon),
                    fontSize: 18 * s,
                    fontWeight: pw.FontWeight.bold)),
          ),
        ),
        pw.SizedBox(height: 6 * s),
        pw.SizedBox(
          height: 16 * s,
          child: pw.Center(
            child: _say(
                texts.jarsLabel,
                pw.TextStyle(
                    color: _c(t.accent),
                    fontSize: 10.5 * s,
                    fontWeight: pw.FontWeight.bold)),
          ),
        ),
      ],
    );
    final Uint8List? owl = art.owlPng;
    // The owl is on every card (left out only if its file can't be read).
    if (owl == null) return block;
    return pw.Row(
      children: <pw.Widget>[
        pw.SizedBox(
          width: m.mascotW * k,
          height: m.headerH * k,
          child: pw.Image(pw.MemoryImage(owl), fit: pw.BoxFit.contain),
        ),
        pw.SizedBox(width: 10 * k),
        pw.Expanded(child: block),
      ],
    );
  }

  /// The jars, each placed at its own spot (RTL pages count from the right).
  pw.Widget _grid() {
    final double gap = m.jarGap * k;
    final double gw = m.innerW * k;
    final double gh = m.gridH * k;
    final JarGrid d = m.grid(card.count);
    // In points: the design grid times k.
    final JarGrid g =
        JarGrid(d.columns, d.rows, d.cellWidth * k, d.cellHeight * k);
    final double inset = m.gridInset(d) * k;
    return pw.SizedBox(
      width: gw,
      height: gh,
      child: pw.Stack(
        children: <pw.Widget>[
          for (int i = 0; i < card.count; i++)
            pw.Positioned(
              left: _left(inset + (i % g.columns) * (g.cellWidth + gap),
                  g.cellWidth, gw),
              top: (i ~/ g.columns) * (g.cellHeight + gap),
              child: pw.SizedBox(
                width: g.cellWidth,
                height: g.cellHeight,
                child: pw.Center(child: _jar(i, g.cellWidth, g.cellHeight)),
              ),
            ),
        ],
      ),
    );
  }

  pw.Widget _jar(int i, double cw, double ch) {
    final double jw = cw < ch / JarLayout.jarAspect ? cw : ch / JarLayout.jarAspect;
    final double jh = jw * JarLayout.jarAspect;
    final bool done = card.done.contains(i);
    final JarCellShape shape = card.cellShape;
    final CellLayout lay = CellLayout.of(shape);
    final bool pen = card.pen;
    final PdfColor fg = _c(CellInk.text(t, shape, done: done, pen: pen));
    pw.Widget at(CellBox b, pw.Widget c) => pw.Positioned(
          left: _left(b.x * jw, b.w * jw, jw),
          top: b.y * jh,
          child: pw.SizedBox(width: b.w * jw, height: b.h * jh, child: c),
        );
    pw.Widget word(String text, double size, PdfColor colour,
            {bool ltr = false}) =>
        pw.Center(
          child: pw.FittedBox(
            fit: pw.BoxFit.scaleDown,
            child: pw.Text(text,
                textDirection: ltr ? pw.TextDirection.ltr : null,
                style: pw.TextStyle(
                    color: colour,
                    fontSize: size,
                    fontWeight: pw.FontWeight.bold)),
          ),
        );

    return pw.SizedBox(
      width: jw,
      height: jh,
      child: pw.Stack(
        children: <pw.Widget>[
          pw.Positioned(
            left: 0,
            top: 0,
            child: _pieces(CellArt.body(shape), jw, jh,
                (InkRole role) =>
                    _c(CellInk.of(t, role, shape, done: done, pen: pen))),
          ),
          if (shape == JarCellShape.jar)
            at(
              const CellBox(0.09, 0.34, 0.07, 0.4),
              pw.Container(
                decoration: pw.BoxDecoration(
                  color: done
                      ? _c(JarTheme.mix(t.doneFill, 0xFFFFFFFF, 0.35))
                      : _c(JarTheme.mix(
                          t.jarBorder, pen ? 0xFFFFFFFF : t.jarFill, 0.45)),
                  // A radius over half the box makes PDF curves overshoot.
                  borderRadius: pw.BorderRadius.circular(0.035 * jw),
                ),
              ),
            ),
          at(
              lay.number,
              word('${i + 1}', lay.number.h * jh * 0.85,
                  _c(CellInk.number(t, shape, done: done)),
                  ltr: true)),
          at(lay.amount,
              word(JarMoney.jar(card, i), lay.amount.h * jh * 0.66, fg, ltr: true)),
          at(lay.symbol,
              word(card.currency.symbol, lay.symbol.h * jh * 0.7, fg)),
          if (done)
            at(lay.mark,
                pw.Center(child: _tick(lay.mark.h * jh, fg)))
          // A pen card: nothing small in the way of the pen's cross.
          else if (card.decor && !pen && t.decor != JarDecor.none)
            at(
                lay.mark,
                pw.Center(
                    child: _shape(
                        t.decor, lay.mark.h * jh * 0.7, _c(t.accent)))),
        ],
      ),
    );
  }

  int _goalInk(InkRole role) => switch (role) {
        InkRole.main || InkRole.border => t.header,
        InkRole.fill || InkRole.white => 0xFFFFFFFF,
        InkRole.gold => t.highlight,
        InkRole.dark => 0xFF0F172A,
      };

  /// [pieces] ([CellArt], [JarGoal.art]) in a [w] × [h] box. PDF's y axis
  /// points up, the pieces' down.
  pw.Widget _pieces(List<Piece> pieces, double w, double h,
          PdfColor Function(InkRole) ink) =>
      pw.CustomPaint(
        size: PdfPoint(w, h),
        painter: (PdfGraphics g, PdfPoint box) {
          double y(double v) => box.y - v * h;
          for (final Piece p in pieces) {
            final PdfColor c = ink(p.role);
            switch (p) {
              case RRectPiece():
                final double sw = p.stroke * w;
                final double rad = p.r * w;
                final double rw = p.w * w - sw;
                final double rh = p.h * h - sw;
                // Never more than half the box (curves overshoot).
                final double rr = rad.clamp(0.0, (rw < rh ? rw : rh) / 2);
                g.drawRRect(p.x * w + sw / 2, y(p.y + p.h) + sw / 2, rw, rh,
                    rr, rr);
                if (sw > 0) {
                  g
                    ..setStrokeColor(c)
                    ..setLineWidth(sw)
                    ..strokePath();
                } else {
                  g
                    ..setFillColor(c)
                    ..fillPath();
                }
              case CirclePiece():
                final double sw = p.stroke * w;
                final double rad = p.r * (w < h ? w : h) - sw / 2;
                g.drawEllipse(p.cx * w, y(p.cy), rad, rad);
                if (sw > 0) {
                  g
                    ..setStrokeColor(c)
                    ..setLineWidth(sw)
                    ..strokePath();
                } else {
                  g
                    ..setFillColor(c)
                    ..fillPath();
                }
              case PolyPiece():
                for (int k = 0; k + 1 < p.points.length; k += 2) {
                  if (k == 0) {
                    g.moveTo(p.points[k] * w, y(p.points[k + 1]));
                  } else {
                    g.lineTo(p.points[k] * w, y(p.points[k + 1]));
                  }
                }
                g
                  ..closePath()
                  ..setFillColor(c)
                  ..fillPath();
              case HeartPiece():
                g.moveTo(JarShapes.heartStart[0] * w, y(JarShapes.heartStart[1]));
                for (final List<double> q in JarShapes.heartCurves) {
                  g.curveTo(q[0] * w, y(q[1]), q[2] * w, y(q[3]), q[4] * w,
                      y(q[5]));
                }
                g.closePath();
                if (p.stroke > 0) {
                  g
                    ..setStrokeColor(c)
                    ..setLineWidth(p.stroke * w)
                    ..setLineJoin(PdfLineJoin.round)
                    ..strokePath();
                } else {
                  g
                    ..setFillColor(c)
                    ..fillPath();
                }
            }
          }
        },
      );

  /// A heart, a sparkle or a coin, from [JarShapes] (PDF's y axis points up).
  pw.Widget _shape(JarDecor kind, double size, PdfColor colour) =>
      pw.CustomPaint(
        size: PdfPoint(size, size),
        painter: (PdfGraphics g, PdfPoint box) {
          final double s = box.x;
          double y(double v) => box.y - v * s;
          switch (kind) {
            case JarDecor.hearts:
              g.moveTo(JarShapes.heartStart[0] * s, y(JarShapes.heartStart[1]));
              for (final List<double> c in JarShapes.heartCurves) {
                g.curveTo(c[0] * s, y(c[1]), c[2] * s, y(c[3]), c[4] * s,
                    y(c[5]));
              }
              g
                ..closePath()
                ..setFillColor(colour)
                ..fillPath();
            case JarDecor.sparkles:
              for (int i = 0; i < JarShapes.sparkle.length; i++) {
                final List<double> p = JarShapes.sparkle[i];
                if (i == 0) {
                  g.moveTo(p[0] * s, y(p[1]));
                } else {
                  g.lineTo(p[0] * s, y(p[1]));
                }
              }
              g
                ..closePath()
                ..setFillColor(colour)
                ..fillPath();
            case JarDecor.coins:
              g
                ..drawEllipse(s / 2, s / 2, s / 2, s / 2)
                ..setFillColor(_c(t.highlight))
                ..fillPath()
                ..drawEllipse(s / 2, s / 2, s * 0.36, s * 0.36)
                ..setStrokeColor(colour)
                ..setLineWidth(s * 0.08)
                ..strokePath();
            case JarDecor.none:
              break;
          }
        },
      );

  /// A drawn tick (no font needed for ✓).
  pw.Widget _tick(double size, PdfColor colour) => pw.CustomPaint(
        size: PdfPoint(size, size),
        painter: (PdfGraphics g, PdfPoint s) {
          g
            ..setStrokeColor(colour)
            ..setLineWidth(s.x * 0.14)
            ..setLineCap(PdfLineCap.round)
            ..setLineJoin(PdfLineJoin.round)
            ..moveTo(s.x * 0.15, s.y * 0.5)
            ..lineTo(s.x * 0.42, s.y * 0.22)
            ..lineTo(s.x * 0.88, s.y * 0.8)
            ..strokePath();
        },
      );

  pw.Widget _track() {
    final double p = card.progress.clamp(0.0, 1.0);
    final pw.TextStyle small =
        pw.TextStyle(color: _c(t.muted), fontSize: 9 * f * k);
    final pw.TextStyle strong = pw.TextStyle(
        color: _c(t.ink), fontSize: 10 * f * k, fontWeight: pw.FontWeight.bold);
    pw.Widget line(String label, String value) => pw.Container(
          alignment: rtl ? pw.Alignment.bottomRight : pw.Alignment.bottomLeft,
          padding: pw.EdgeInsets.only(bottom: 3 * k),
          decoration: pw.BoxDecoration(
            border: pw.Border(
                bottom: pw.BorderSide(color: _c(t.muted), width: 0.5 * k)),
          ),
          child: pw.Row(
            children: <pw.Widget>[
              pw.Text('$label: ', style: small),
              if (value.isNotEmpty)
                pw.Flexible(
                    child: pw.FittedBox(
                        fit: pw.BoxFit.scaleDown, child: _say(value, strong))),
            ],
          ),
        );
    return pw.Column(
      children: <pw.Widget>[
        pw.SizedBox(
          height: 24 * k,
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: <pw.Widget>[
              pw.Expanded(child: line(texts.nameLine, card.owner)),
              pw.SizedBox(width: 16 * k),
              pw.Expanded(flex: 2, child: line(texts.notesLine, card.note)),
            ],
          ),
        ),
        // A pen card has no progress bar: it is filled in on paper.
        if (!card.pen) pw.SizedBox(height: 6 * k),
        if (!card.pen)
        pw.SizedBox(
          height: 22 * k,
          child: pw.Row(
            children: <pw.Widget>[
              pw.Text('${texts.saved}: ', style: small),
              _say(JarMoney.inLine(card.saved, rtl: rtl), strong),
              pw.SizedBox(width: 10 * k),
              // The bar: a filled part and an empty part, sized by flex.
              pw.Expanded(
                child: pw.Container(
                  height: 8 * k,
                  decoration: pw.BoxDecoration(
                    color: _c(JarTheme.mix(t.jarBorder, t.pageAlt, 0.4)),
                    borderRadius: pw.BorderRadius.circular(4 * k),
                  ),
                  child: pw.Row(
                    children: <pw.Widget>[
                      if (p > 0)
                        pw.Expanded(
                          flex: (p * 1000).round().clamp(1, 1000),
                          // Square ends: its width can be under the radius.
                          child: pw.Container(color: _c(t.accent)),
                        ),
                      if (p < 1)
                        pw.Expanded(
                          flex: ((1 - p) * 1000).round().clamp(1, 1000),
                          child: pw.SizedBox(),
                        ),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(width: 10 * k),
              pw.Text(JarMoney.percent(p),
                  textDirection: pw.TextDirection.ltr,
                  style: strong.copyWith(color: _c(t.accent))),
              pw.SizedBox(width: 10 * k),
              pw.Text('${texts.remaining}: ', style: small),
              _say(JarMoney.inLine(card.remaining, rtl: rtl), strong),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _footer() {
    final String? qr = art.qrSvg;
    return pw.Row(
      children: <pw.Widget>[
        _logo(20 * f * k),
        pw.SizedBox(width: 12 * f * k),
        pw.Expanded(
          child: pw.Center(
            child: pw.Container(
              height: 34 * k,
              padding: pw.EdgeInsets.symmetric(horizontal: 18 * f * k),
              alignment: pw.Alignment.center,
              decoration: pw.BoxDecoration(
                color: _c(t.header),
                borderRadius: pw.BorderRadius.circular(17 * k),
              ),
              child: pw.FittedBox(
                fit: pw.BoxFit.scaleDown,
                child: _say(
                    texts.footer,
                    pw.TextStyle(
                        color: _c(t.onHeader),
                        fontSize: 12.5 * k,
                        fontWeight: pw.FontWeight.bold)),
              ),
            ),
          ),
        ),
        pw.SizedBox(width: 12 * f * k),
        // On every card (the tagline only if the QR code can't be made).
        if (qr != null) ...<pw.Widget>[
          pw.SvgImage(svg: qr, width: 46 * k, height: 46 * k),
          pw.SizedBox(width: 6 * f * k),
          pw.SizedBox(
            width: 96 * f * f * k,
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                ..._lines(
                    texts.promo,
                    pw.TextStyle(
                        color: _c(t.ink),
                        fontSize: 8.5 * k,
                        fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 2 * k),
                pw.Text('dgotix.com',
                    textDirection: pw.TextDirection.ltr,
                    style: pw.TextStyle(
                        color: _c(t.accent),
                        fontSize: 8.5 * k,
                        fontWeight: pw.FontWeight.bold)),
              ],
            ),
          ),
        ] else
          pw.SizedBox(
            width: 120 * f * k,
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: _lines(
                  texts.tagline,
                  pw.TextStyle(
                      color: _c(t.accent),
                      fontSize: 10 * k,
                      fontWeight: pw.FontWeight.bold)),
            ),
          ),
      ],
    );
  }

  /// Latin words, figures and currency signs inside a right-to-left line.
  static final RegExp _ltrRun = RegExp(
      r"[A-Za-z0-9$€£¥₺][A-Za-z0-9$€£¥₺.,'’\-\u00A0 ]*[A-Za-z0-9$€£¥₺]|[A-Za-z0-9$€£¥₺]");

  /// One line of card text. Right to left, it is laid out as a row of
  /// pieces, each in its own direction: the PDF library reverses Latin and
  /// figures that come from a fallback font (Urdu's Naskh has none), so
  /// "100,000" would print "000,001" in a single right-to-left text.
  /// [numbers] styles the figures (the title's gold numbers).
  pw.Widget _say(String raw, pw.TextStyle style, {pw.TextStyle? numbers}) {
    // The PDF library loses the space after a shadda ("تقدّمك في" would
    // print as one word); the words read the same without it.
    final String text = raw.replaceAll('\u0651', '');
    // Room above the line: the fonts' tight ascent would let a FittedBox
    // clip the accent of a capital (French É, Turkish İ).
    return pw.Padding(
      padding: pw.EdgeInsets.only(top: (style.fontSize ?? 10) * 0.22),
      child: _sayLine(text, style, numbers: numbers),
    );
  }

  pw.Widget _sayLine(String text, pw.TextStyle style,
      {pw.TextStyle? numbers}) {
    if (!rtl) {
      if (numbers == null) return pw.Text(text, maxLines: 1, style: style);
      return pw.RichText(
        maxLines: 1,
        text: pw.TextSpan(children: <pw.InlineSpan>[
          for (final TitleRun r in TitleRun.split(text))
            pw.TextSpan(text: r.text, style: r.number ? numbers : style),
        ]),
      );
    }
    final List<pw.Widget> pieces = <pw.Widget>[];
    void add(String piece, {required bool ltr}) {
      final String p = piece.trim();
      if (p.isEmpty) return;
      if (pieces.isNotEmpty) {
        pieces.add(pw.SizedBox(width: (style.fontSize ?? 10) * 0.28));
      }
      final bool figure = ltr && RegExp(r'^[0-9.,\u00A0 ]+$').hasMatch(p);
      pieces.add(pw.Text(p,
          textDirection: ltr ? pw.TextDirection.ltr : pw.TextDirection.rtl,
          style: figure && numbers != null ? numbers : style));
    }

    int at = 0;
    for (final RegExpMatch m in _ltrRun.allMatches(text)) {
      add(text.substring(at, m.start), ltr: false);
      add(m[0]!, ltr: true);
      at = m.end;
    }
    add(text.substring(at), ltr: false);
    return pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: pieces,
    );
  }

  /// A short text on up to two lines, each shrunk to fit if needed.
  List<pw.Widget> _lines(String text, pw.TextStyle style) {
    final List<String> words =
        text.split(' ').where((String w) => w.isNotEmpty).toList();
    final int half = (words.length + 1) ~/ 2;
    final List<String> lines = words.length < 3
        ? <String>[text]
        : <String>[words.take(half).join(' '), words.skip(half).join(' ')];
    return <pw.Widget>[
      for (final String l in lines)
        pw.FittedBox(fit: pw.BoxFit.scaleDown, child: _say(l, style)),
    ];
  }
}

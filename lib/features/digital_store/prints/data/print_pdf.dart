import 'dart:typed_data';

import 'package:flutter/widgets.dart' show Matrix4;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:smartbudget/features/digital_store/prints/domain/print_design.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_cells.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_layout.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_themes.dart';

/// The pictures a print uses, loaded by the caller (bundled, no network).
class PrintArt {
  const PrintArt({
    this.logoSvg,
    this.logoMonoSvg,
    this.owlPng,
    this.qrSvg,
    this.poses = const <OwlPose, Uint8List>{},
  });
  final String? logoSvg;
  final String? logoMonoSvg;
  final Uint8List? owlPng;
  final String? qrSvg;

  /// The owl expressions, for [StickerKind.owls].
  final Map<OwlPose, Uint8List> poses;
}

const double _mm = PdfPageFormat.mm;

/// Owl prints as print-ready PDFs: vector shapes and real text (only the
/// owl is a picture). Sheets are A4 with a dashed cut line round every
/// piece; the mug wrap is its own 21.6 × 8.9 cm page. The DGOTIX logo,
/// SmartBudget and the QR code are on every sheet.
abstract final class PrintPdf {
  /// The 11 oz mug's printable wrap.
  static const double mugWidthMm = 216;
  static const double mugHeightMm = 89;

  static PdfPageFormat formatOf(PrintDesign d) => d.format == PrintFormat.mug
      ? const PdfPageFormat(mugWidthMm * _mm, mugHeightMm * _mm)
      : PdfPageFormat.a4;

  /// Name labels for notebooks and books.
  static const double labelW = 88, labelH = 42;
  static const double bookmarkW = 55, bookmarkH = 180;

  static const double _margin = 10;
  static const double _gap = 5;
  static const double _cut = 1.8;
  static const double _footer = 14;

  /// Every piece a sticker sheet carries, in order, in millimetres.
  static List<PrintPiece> stickers(PrintDesign d) {
    final double s = d.stickerMm.toDouble();
    final Set<StickerKind> on = d.kinds;
    return <PrintPiece>[
      if (on.contains(StickerKind.owls))
        for (final OwlPose pose in d.poses)
          PrintPiece(PieceKind.owlPose, s, s, round: true, pose: pose),
      if (on.contains(StickerKind.brand)) ...<PrintPiece>[
        PrintPiece(PieceKind.brandOwl, s, s, round: true),
        PrintPiece(PieceKind.brandQr, s, s, round: true),
        PrintPiece(PieceKind.brandWide, s * 2, s),
      ],
      if (on.contains(StickerKind.goals))
        for (final JarGoal g in d.goals)
          PrintPiece(PieceKind.goal, s, s, round: true, goal: g),
      if (on.contains(StickerKind.envelopes))
        for (final Envelope e in Envelope.values)
          PrintPiece(PieceKind.envelope, s * 2, s * 1.15, envelope: e),
      if (on.contains(StickerKind.motivation))
        for (int i = 0; i < PrintDesign.phraseCount; i++)
          PrintPiece(PieceKind.motivation, s * 2.2, s, index: i),
      if (on.contains(StickerKind.milestones))
        for (int i = 0; i < 4; i++)
          PrintPiece(PieceKind.milestone, s, s, round: true, index: i),
    ];
  }

  /// The pieces of [d] placed on A4 sheets, page by page (millimetres from
  /// the top left; mirrored for right-to-left by the caller).
  static List<List<Placed>> sheets(PrintDesign d) {
    final List<PrintPiece> pieces = switch (d.format) {
      PrintFormat.stickers => stickers(d),
      PrintFormat.labels => <PrintPiece>[
          for (int i = 0; i < 10; i++)
            PrintPiece(PieceKind.label, labelW, labelH, index: i),
        ],
      PrintFormat.bookmarks => <PrintPiece>[
          for (int i = 0; i < 3; i++)
            PrintPiece(PieceKind.bookmark, bookmarkW, bookmarkH, index: i),
        ],
      PrintFormat.phone => <PrintPiece>[
          for (int i = 0; i < 2; i++)
            PrintPiece(PieceKind.phone, d.phone.widthMm, d.phone.heightMm,
                index: i),
        ],
      PrintFormat.mug => const <PrintPiece>[],
    };
    const double pageW = 210, pageH = 297;
    const double top = _margin + 8; // under the sheet's note
    const double bottom = pageH - _margin - _footer - 2;
    const double width = pageW - 2 * _margin;
    final List<List<Placed>> pages = <List<Placed>>[<Placed>[]];
    // Rows of pieces, each row centred.
    double y = top;
    List<PrintPiece> row = <PrintPiece>[];
    double rowW = 0;
    double rowH = 0;
    void flush() {
      if (row.isEmpty) return;
      if (y + rowH > bottom + 0.01 && pages.last.isNotEmpty) {
        pages.add(<Placed>[]);
        y = top;
      }
      double x = _margin + (width - rowW) / 2;
      for (final PrintPiece p in row) {
        final double bw = p.w + 2 * _cut;
        final double bh = p.h + 2 * _cut;
        pages.last.add(Placed(p, x, y + (rowH - bh) / 2));
        x += bw + _gap;
      }
      y += rowH + _gap;
      row = <PrintPiece>[];
      rowW = 0;
      rowH = 0;
    }

    for (final PrintPiece p in pieces) {
      final double bw = p.w + 2 * _cut;
      final double bh = p.h + 2 * _cut;
      final double next = row.isEmpty ? bw : rowW + _gap + bw;
      // A new row for a new group, or when this one is full.
      if (row.isNotEmpty &&
          (next > width + 0.01 || _group(row.last.kind) != _group(p.kind))) {
        flush();
      }
      row.add(p);
      rowW = row.length == 1 ? bw : rowW + _gap + bw;
      if (bh > rowH) rowH = bh;
    }
    flush();
    return pages;
  }

  /// The brand stickers share rows; every other kind starts its own.
  static int _group(PieceKind k) => switch (k) {
        PieceKind.brandOwl || PieceKind.brandQr || PieceKind.brandWide => 0,
        _ => k.index,
      };

  static Future<Uint8List> build(
    PrintDesign design,
    PrintTexts texts, {
    required pw.Font base,
    required pw.Font bold,
    List<pw.Font> fallback = const <pw.Font>[],
    PrintArt art = const PrintArt(),
    String sheetNote = '',
    bool digital = false,
  }) async {
    final JarTheme t = JarThemes.resolve(design.themeId, null);
    final pw.Document doc = pw.Document(
      title: 'SmartBudget · DGOTIX',
      author: 'DGOTIX · SmartBudget',
      theme:
          pw.ThemeData.withFont(base: base, bold: bold, fontFallback: fallback),
    );
    final _Paint p = _Paint(design, texts, t, art, digital: digital);
    final pw.TextDirection dir =
        texts.rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr;
    if (design.format == PrintFormat.mug) {
      doc.addPage(pw.Page(
        pageFormat: formatOf(design),
        margin: pw.EdgeInsets.zero,
        textDirection: dir,
        build: (pw.Context _) => p.mug(),
      ));
      return doc.save();
    }
    for (final List<Placed> page in sheets(design)) {
      doc.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        textDirection: dir,
        build: (pw.Context _) => p.sheet(page, sheetNote),
      ));
    }
    return doc.save();
  }
}

/// What a piece of a sheet is.
enum PieceKind {
  owlPose,
  brandOwl,
  brandQr,
  brandWide,
  goal,
  envelope,
  motivation,
  milestone,
  label,
  bookmark,
  phone,
}

/// One piece to print, [w] × [h] millimetres.
class PrintPiece {
  const PrintPiece(this.kind, this.w, this.h,
      {this.round = false,
      this.goal,
      this.envelope,
      this.pose,
      this.index = 0});
  final PieceKind kind;
  final double w;
  final double h;
  final bool round;
  final JarGoal? goal;
  final Envelope? envelope;
  final OwlPose? pose;
  final int index;
}

/// A piece with its cut line's top left corner on the sheet (mm).
class Placed {
  const Placed(this.piece, this.x, this.y);
  final PrintPiece piece;
  final double x;
  final double y;
}

PdfColor _c(int argb) => PdfColor.fromInt(argb);

class _Paint {
  _Paint(this.d, this.tx, this.t, this.art, {this.digital = false});

  /// A sticker book for GoodNotes and other note apps: no cut lines, the
  /// stickers on a soft page, ready to be lassoed.
  final bool digital;
  final PrintDesign d;
  final PrintTexts tx;
  final JarTheme t;
  final PrintArt art;

  bool get rtl => tx.rtl;

  // --- sheets -------------------------------------------------------------

  pw.Widget sheet(List<Placed> placed, String note) {
    const double pageW = 210 * _mm, pageH = 297 * _mm;
    return pw.Container(
      width: pageW,
      height: pageH,
      color: digital ? _c(t.page) : null,
      child: pw.Stack(children: <pw.Widget>[
        pw.Positioned(
          left: 10 * _mm,
          right: 10 * _mm,
          top: 8 * _mm,
          child: pw.Center(
            child: _say(
                note.isEmpty ? tx.cutHint : note,
                digital
                    ? pw.TextStyle(
                        color: _c(t.header),
                        fontSize: 13,
                        fontWeight: pw.FontWeight.bold)
                    : const pw.TextStyle(color: PdfColors.grey700, fontSize: 8.5)),
          ),
        ),
        for (final Placed at in placed)
          pw.Positioned(
            left: (rtl
                    ? 210 - at.x - at.piece.w - 2 * PrintPdf._cut
                    : at.x) *
                _mm,
            top: at.y * _mm,
            child: _cutOut(at.piece),
          ),
        pw.Positioned(
          left: 10 * _mm,
          right: 10 * _mm,
          bottom: 8 * _mm,
          child: _sheetFooter(),
        ),
      ]),
    );
  }

  /// [p] inside its dashed cut line.
  pw.Widget _cutOut(PrintPiece p) {
    const double c = PrintPdf._cut * _mm;
    final double w = p.w * _mm, h = p.h * _mm;
    return pw.SizedBox(
      width: w + 2 * c,
      height: h + 2 * c,
      child: pw.Stack(children: <pw.Widget>[
        if (!digital)
        pw.CustomPaint(
          size: PdfPoint(w + 2 * c, h + 2 * c),
          painter: (PdfGraphics g, PdfPoint box) {
            g
              ..setStrokeColor(PdfColors.grey500)
              ..setLineWidth(0.5)
              ..setLineDashPattern(<num>[3, 2]);
            if (p.round) {
              g.drawEllipse(box.x / 2, box.y / 2, box.x / 2 - 0.3,
                  box.y / 2 - 0.3);
            } else {
              final double r = _radius(p) + c;
              g.drawRRect(0.3, 0.3, box.x - 0.6, box.y - 0.6, r, r);
            }
            g
              ..strokePath()
              ..setLineDashPattern();
          },
        ),
        pw.Positioned(left: c, top: c, child: piece(p)),
      ]),
    );
  }

  double _radius(PrintPiece p) => switch (p.kind) {
        PieceKind.phone => 8 * _mm,
        PieceKind.bookmark => 4 * _mm,
        _ => p.h * _mm * 0.18,
      };

  pw.Widget piece(PrintPiece p) {
    final double w = p.w * _mm, h = p.h * _mm;
    return switch (p.kind) {
      PieceKind.owlPose => _pose(p.pose!, w),
      PieceKind.brandOwl => _brandOwl(w),
      PieceKind.brandQr => _brandQr(w),
      PieceKind.brandWide => _brandWide(w, h),
      PieceKind.goal => _goal(p.goal!, w),
      PieceKind.envelope => _envelope(p.envelope!, w, h),
      PieceKind.motivation => _motivation(p.index, w, h),
      PieceKind.milestone => _milestone(p.index, w),
      PieceKind.label => _label(w, h),
      PieceKind.bookmark => _bookmark(p.index, w, h),
      PieceKind.phone => _phone(w, h),
    };
  }

  pw.Widget _sheetFooter() {
    final String? qr = art.qrSvg;
    return pw.Container(
      height: 14 * _mm,
      padding: const pw.EdgeInsets.symmetric(horizontal: 4 * _mm),
      decoration: pw.BoxDecoration(
        color: _c(JarTheme.mix(t.header, 0xFFFFFFFF, 0.82)),
        borderRadius: pw.BorderRadius.circular(7 * _mm),
      ),
      child: pw.Row(children: <pw.Widget>[
        _logo(6 * _mm, dark: false),
        pw.SizedBox(width: 4 * _mm),
        pw.Expanded(
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              _brandWord(11, _c(t.highlight)),
              _fit(_say(tx.tagline,
                  const pw.TextStyle(color: PdfColors.grey800, fontSize: 8))),
            ],
          ),
        ),
        if (qr != null) ...<pw.Widget>[
          _fit(_say(tx.promo,
              const pw.TextStyle(color: PdfColors.grey800, fontSize: 7.5))),
          pw.SizedBox(width: 2 * _mm),
          pw.SvgImage(svg: qr, width: 11 * _mm, height: 11 * _mm),
        ],
      ]),
    );
  }

  // --- stickers -----------------------------------------------------------

  /// A round sticker: a white rim round a coloured disc.
  pw.Widget _disc(double w, PdfColor fill, pw.Widget child,
          {PdfColor? ring}) =>
      pw.Container(
        width: w,
        height: w,
        decoration: pw.BoxDecoration(
          shape: pw.BoxShape.circle,
          color: PdfColors.white,
          border: pw.Border.all(color: ring ?? _c(t.header), width: w * 0.035),
        ),
        padding: pw.EdgeInsets.all(w * 0.05),
        child: pw.Container(
          decoration: pw.BoxDecoration(shape: pw.BoxShape.circle, color: fill),
          alignment: pw.Alignment.center,
          child: child,
        ),
      );

  /// An owl expression on a pale disc.
  pw.Widget _pose(OwlPose pose, double w) {
    final Uint8List? png = art.poses[pose];
    return _disc(
      w,
      _c(JarTheme.mix(t.header, 0xFFFFFFFF, 0.88)),
      png == null
          ? _owl(w * 0.72)
          : pw.Image(pw.MemoryImage(png),
              width: w * 0.76, height: w * 0.76, fit: pw.BoxFit.contain),
    );
  }

  pw.Widget _brandOwl(double w) => _disc(
        w,
        _c(t.header),
        pw.Column(mainAxisAlignment: pw.MainAxisAlignment.center, children: <pw.Widget>[
          pw.SizedBox(height: w * 0.04),
          _owl(w * 0.5),
          pw.SizedBox(height: w * 0.02),
          _brandWord(w * 0.11, _c(t.onHeader)),
        ]),
      );

  pw.Widget _brandQr(double w) {
    final String? qr = art.qrSvg;
    return _disc(
      w,
      PdfColors.white,
      pw.Column(mainAxisAlignment: pw.MainAxisAlignment.center, children: <pw.Widget>[
        if (qr != null)
          pw.SvgImage(svg: qr, width: w * 0.46, height: w * 0.46)
        else
          _owl(w * 0.4),
        pw.SizedBox(height: w * 0.03),
        _brandWord(w * 0.1, _c(printStrong(t))),
      ]),
    );
  }

  pw.Widget _brandWide(double w, double h) => pw.Container(
        width: w,
        height: h,
        padding: pw.EdgeInsets.symmetric(horizontal: h * 0.1),
        decoration: pw.BoxDecoration(
          gradient: pw.LinearGradient(
            colors: <PdfColor>[_c(t.header), _c(JarTheme.mix(t.header, t.highlight, 0.35))],
          ),
          borderRadius: pw.BorderRadius.circular(h * 0.18),
          border: pw.Border.all(color: PdfColors.white, width: h * 0.04),
        ),
        child: pw.Row(children: <pw.Widget>[
          _owl(h * 0.8),
          pw.SizedBox(width: h * 0.08),
          pw.Expanded(
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                _fit(_brandWord(h * 0.2, _c(t.onHeader))),
                pw.SizedBox(height: h * 0.03),
                _fit(_say(tx.tagline,
                    pw.TextStyle(color: _c(t.onHeader), fontSize: h * 0.1))),
                pw.SizedBox(height: h * 0.03),
                pw.Text('dgotix.com',
                    textDirection: pw.TextDirection.ltr,
                    style: pw.TextStyle(
                        color: _c(t.highlight),
                        fontSize: h * 0.09,
                        fontWeight: pw.FontWeight.bold)),
              ],
            ),
          ),
        ]),
      );

  pw.Widget _goal(JarGoal g, double w) {
    final bool blank = g == JarGoal.other;
    final pw.TextStyle name = pw.TextStyle(
        color: _c(t.ink), fontSize: w * 0.1, fontWeight: pw.FontWeight.bold);
    return _disc(
      w,
      _c(JarTheme.mix(t.header, 0xFFFFFFFF, 0.85)),
      pw.Padding(
        padding: pw.EdgeInsets.symmetric(horizontal: w * 0.1),
        child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: <pw.Widget>[
              if (blank) ...<pw.Widget>[
                _owl(w * 0.3),
                pw.SizedBox(height: w * 0.02),
                _fit(_say(tx.myGoal, name)),
                pw.SizedBox(height: w * 0.1),
                pw.Container(
                    height: 0.6,
                    width: w * 0.55,
                    color: _c(JarTheme.mix(t.ink, 0xFFFFFFFF, 0.5))),
              ] else ...<pw.Widget>[
                _pieces(g.art, w * 0.42, w * 0.42),
                pw.SizedBox(height: w * 0.04),
                _fit(_say(tx.goalNames[g] ?? '', name)),
              ],
            ]),
      ),
    );
  }

  pw.Widget _envelope(Envelope e, double w, double h) {
    final pw.TextStyle line =
        pw.TextStyle(color: _c(t.muted), fontSize: h * 0.1);
    return pw.Container(
      width: w,
      height: h,
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(h * 0.16),
        border: pw.Border.all(color: _c(t.header), width: h * 0.035),
      ),
      child: pw.Row(children: <pw.Widget>[
        pw.Container(
          width: h * 0.82,
          decoration: pw.BoxDecoration(
            color: _c(t.header),
            borderRadius: pw.BorderRadius.horizontal(
              left: pw.Radius.circular(rtl ? 0 : h * 0.13),
              right: pw.Radius.circular(rtl ? h * 0.13 : 0),
            ),
          ),
          alignment: pw.Alignment.center,
          child: pw.Container(
            width: h * 0.58,
            height: h * 0.58,
            padding: pw.EdgeInsets.all(h * 0.08),
            decoration: const pw.BoxDecoration(
                shape: pw.BoxShape.circle, color: PdfColors.white),
            child: _pieces(e.art, h * 0.42, h * 0.42),
          ),
        ),
        pw.Expanded(
          child: pw.Padding(
            padding: pw.EdgeInsets.symmetric(horizontal: h * 0.1),
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                _fit(_say(
                    tx.envelopeNames[e] ?? '',
                    pw.TextStyle(
                        color: _c(t.ink),
                        fontSize: h * 0.16,
                        fontWeight: pw.FontWeight.bold))),
                pw.SizedBox(height: h * 0.08),
                _writeLine(tx.amount, line, h * 0.04),
                pw.SizedBox(height: h * 0.06),
                _writeLine(tx.month, line, h * 0.04),
              ],
            ),
          ),
        ),
      ]),
    );
  }

  pw.Widget _motivation(int i, double w, double h) => pw.Container(
        width: w,
        height: h,
        padding: pw.EdgeInsets.symmetric(horizontal: h * 0.08),
        decoration: pw.BoxDecoration(
          gradient: pw.LinearGradient(
            begin: pw.Alignment.topCenter,
            end: pw.Alignment.bottomCenter,
            colors: <PdfColor>[_c(t.page), _c(t.pageAlt)],
          ),
          borderRadius: pw.BorderRadius.circular(h * 0.18),
          border: pw.Border.all(color: _c(t.header), width: h * 0.04),
        ),
        child: pw.Row(children: <pw.Widget>[
          _owl(h * 0.78),
          pw.SizedBox(width: h * 0.06),
          pw.Expanded(
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: <pw.Widget>[
                ..._lines(
                    tx.phrases[i % tx.phrases.length],
                    pw.TextStyle(
                        color: _c(t.ink),
                        fontSize: h * 0.15,
                        fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: h * 0.04),
                _brandWord(h * 0.09, _c(t.accent)),
              ],
            ),
          ),
        ]),
      );

  pw.Widget _milestone(int i, double w) {
    final bool done = i == 3;
    final String pct = '${(i + 1) * 25}%';
    final PdfColor ink = done ? _c(t.onHeader) : _c(printStrong(t));
    return _disc(
      w,
      done ? _c(t.header) : _c(JarTheme.mix(t.highlight, 0xFFFFFFFF, 0.8)),
      pw.Padding(
        padding: pw.EdgeInsets.symmetric(horizontal: w * 0.1),
        child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: <pw.Widget>[
              if (done) _owl(w * 0.3),
              pw.Text(pct,
                  textDirection: pw.TextDirection.ltr,
                  style: pw.TextStyle(
                      color: done ? _c(t.highlight) : ink,
                      fontSize: w * (done ? 0.17 : 0.24),
                      fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: w * 0.02),
              _fit(_say(
                  tx.milestones[i],
                  pw.TextStyle(
                      color: ink,
                      fontSize: w * 0.095,
                      fontWeight: pw.FontWeight.bold))),
            ]),
      ),
      ring: done ? _c(t.highlight) : null,
    );
  }

  // --- labels, bookmarks, phone, mug --------------------------------------

  pw.Widget _label(double w, double h) {
    final pw.TextStyle line = pw.TextStyle(
        color: _c(t.ink), fontSize: h * 0.1, fontWeight: pw.FontWeight.bold);
    final String name = d.name.trim();
    return pw.Container(
      width: w,
      height: h,
      decoration: pw.BoxDecoration(
        color: PdfColors.white,
        borderRadius: pw.BorderRadius.circular(h * 0.18),
        border: pw.Border.all(color: _c(t.header), width: h * 0.03),
      ),
      child: pw.Row(children: <pw.Widget>[
        pw.Container(
          width: h * 0.62,
          decoration: pw.BoxDecoration(
            gradient: pw.LinearGradient(
              begin: pw.Alignment.topCenter,
              end: pw.Alignment.bottomCenter,
              colors: <PdfColor>[
                _c(t.header),
                _c(JarTheme.mix(t.header, t.highlight, 0.4)),
              ],
            ),
            borderRadius: pw.BorderRadius.horizontal(
              left: pw.Radius.circular(rtl ? 0 : h * 0.16),
              right: pw.Radius.circular(rtl ? h * 0.16 : 0),
            ),
          ),
          alignment: pw.Alignment.center,
          child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: <pw.Widget>[
                _owl(h * 0.5),
                pw.SizedBox(height: h * 0.04),
                pw.Padding(
                  padding: pw.EdgeInsets.symmetric(horizontal: h * 0.04),
                  child: _fit(_brandWord(h * 0.075, _c(t.onHeader))),
                ),
              ]),
        ),
        pw.Expanded(
          child: pw.Padding(
            padding: pw.EdgeInsets.fromLTRB(
                h * 0.12, h * 0.1, h * 0.12, h * 0.06),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: <pw.Widget>[
                _writeLine(tx.labelName, line, h * 0.025, value: name),
                pw.Spacer(),
                _writeLine(tx.labelClass, line, h * 0.025),
                pw.Spacer(),
                _writeLine(tx.labelSubject, line, h * 0.025),
                pw.Spacer(),
                pw.Align(
                  alignment: rtl
                      ? pw.Alignment.centerLeft
                      : pw.Alignment.centerRight,
                  child: pw.Text('dgotix.com',
                      textDirection: pw.TextDirection.ltr,
                      style: pw.TextStyle(
                          color: _c(t.muted), fontSize: h * 0.065)),
                ),
              ],
            ),
          ),
        ),
      ]),
    );
  }

  pw.Widget _bookmark(int i, double w, double h) {
    final String? qr = art.qrSvg;
    final String name = d.name.trim();
    return pw.Container(
      width: w,
      height: h,
      padding: pw.EdgeInsets.all(w * 0.08),
      decoration: pw.BoxDecoration(
        gradient: pw.LinearGradient(
          begin: pw.Alignment.topCenter,
          end: pw.Alignment.bottomCenter,
          colors: <PdfColor>[
            _c(t.header),
            _c(JarTheme.mix(t.header, t.highlight, 0.3)),
          ],
        ),
        borderRadius: pw.BorderRadius.circular(4 * _mm),
      ),
      child: pw.Column(children: <pw.Widget>[
        // The ribbon's hole.
        pw.Container(
          width: w * 0.14,
          height: w * 0.14,
          decoration: pw.BoxDecoration(
            shape: pw.BoxShape.circle,
            color: PdfColors.white,
            border: pw.Border.all(color: _c(t.highlight), width: 1),
          ),
        ),
        pw.SizedBox(height: w * 0.12),
        _owl(w * 0.7),
        pw.SizedBox(height: w * 0.1),
        ..._lines(
            tx.phrases[(d.phrase + i) % tx.phrases.length],
            pw.TextStyle(
                color: _c(t.onHeader),
                fontSize: w * 0.12,
                fontWeight: pw.FontWeight.bold),
            center: true),
        if (name.isNotEmpty) ...<pw.Widget>[
          pw.SizedBox(height: w * 0.08),
          _fit(_say(
              name,
              pw.TextStyle(
                  color: _c(t.highlight),
                  fontSize: w * 0.11,
                  fontWeight: pw.FontWeight.bold))),
        ],
        pw.Spacer(),
        if (qr != null)
          pw.Container(
            padding: pw.EdgeInsets.all(w * 0.04),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              borderRadius: pw.BorderRadius.circular(w * 0.06),
            ),
            child: pw.SvgImage(svg: qr, width: w * 0.42, height: w * 0.42),
          ),
        pw.SizedBox(height: w * 0.05),
        _brandWord(w * 0.12, _c(t.onHeader)),
        pw.SizedBox(height: w * 0.02),
        _fit(_say(tx.tagline,
            pw.TextStyle(color: _c(t.onHeader), fontSize: w * 0.065))),
      ]),
    );
  }

  /// (x, y, size as a share of the width, full colour) inside the padding.
  static const List<(double, double, double, bool)> _phoneStars =
      <(double, double, double, bool)>[
    (0.12, 0.14, 0.09, true),
    (0.9, 0.2, 0.07, false),
    (0.08, 0.42, 0.06, false),
    (0.92, 0.46, 0.1, true),
    (0.5, 0.06, 0.05, false),
  ];

  pw.Widget _phone(double w, double h) {
    final String? qr = art.qrSvg;
    final String name = d.name.trim();
    return pw.Container(
      width: w,
      height: h,
      padding: pw.EdgeInsets.all(w * 0.08),
      decoration: pw.BoxDecoration(
        gradient: pw.LinearGradient(
          begin: pw.Alignment.topCenter,
          end: pw.Alignment.bottomCenter,
          colors: <PdfColor>[
            _c(t.header),
            _c(JarTheme.mix(t.header, 0xFF0F172A, 0.35)),
          ],
        ),
        borderRadius: pw.BorderRadius.circular(8 * _mm),
      ),
      child: pw.Stack(children: <pw.Widget>[
        // Sparkles round the owl.
        for (final (double, double, double, bool) s in _phoneStars)
          pw.Positioned(
            left: s.$1 * w * 0.84 - s.$3 * w / 2,
            top: s.$2 * h * 0.84 - s.$3 * w / 2,
            child: _sparkle(
                s.$3 * w,
                s.$4
                    ? _c(t.highlight)
                    : _c(JarTheme.mix(t.highlight, t.header, 0.5))),
          ),
        pw.Column(children: <pw.Widget>[
          pw.SizedBox(height: h * 0.16),
          _owl(w * 0.62),
          pw.SizedBox(height: h * 0.03),
          ..._lines(
              tx.phrases[d.phrase % tx.phrases.length],
              pw.TextStyle(
                  color: _c(t.onHeader),
                  fontSize: w * 0.085,
                  fontWeight: pw.FontWeight.bold),
              center: true),
          if (name.isNotEmpty) ...<pw.Widget>[
            pw.SizedBox(height: h * 0.015),
            _fit(_say(
                name,
                pw.TextStyle(
                    color: _c(t.highlight),
                    fontSize: w * 0.08,
                    fontWeight: pw.FontWeight.bold))),
          ],
          pw.Spacer(),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: <pw.Widget>[
              if (qr != null) ...<pw.Widget>[
                pw.Container(
                  padding: pw.EdgeInsets.all(w * 0.02),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    borderRadius: pw.BorderRadius.circular(w * 0.03),
                  ),
                  child: pw.SvgImage(
                      svg: qr, width: w * 0.2, height: w * 0.2),
                ),
                pw.SizedBox(width: w * 0.04),
              ],
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: <pw.Widget>[
                  _brandWord(w * 0.075, _c(t.onHeader)),
                  pw.Text('dgotix.com',
                      textDirection: pw.TextDirection.ltr,
                      style: pw.TextStyle(
                          color: _c(t.highlight), fontSize: w * 0.05)),
                ],
              ),
            ],
          ),
        ]),
      ]),
    );
  }

  /// The mug's wrap: the owl and a phrase on one side, the brand and the
  /// QR code on the other (the handle sits on the seam at the edges).
  pw.Widget mug() {
    const double w = PrintPdf.mugWidthMm * _mm, h = PrintPdf.mugHeightMm * _mm;
    final String? qr = art.qrSvg;
    final String name = d.name.trim();
    final pw.Widget side1 = pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.center,
      children: <pw.Widget>[
        _owl(h * 0.68),
        pw.SizedBox(width: 3 * _mm),
        pw.SizedBox(
          width: w * 0.24,
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              ..._lines(
                  tx.phrases[d.phrase % tx.phrases.length],
                  pw.TextStyle(
                      color: _c(t.onHeader),
                      fontSize: h * 0.11,
                      fontWeight: pw.FontWeight.bold)),
              if (name.isNotEmpty) ...<pw.Widget>[
                pw.SizedBox(height: 2 * _mm),
                _fit(_say(
                    name,
                    pw.TextStyle(
                        color: _c(t.highlight),
                        fontSize: h * 0.1,
                        fontWeight: pw.FontWeight.bold))),
              ],
            ],
          ),
        ),
      ],
    );
    final pw.Widget side2 = pw.Column(
      mainAxisAlignment: pw.MainAxisAlignment.center,
      children: <pw.Widget>[
        _logo(h * 0.13, dark: true),
        pw.SizedBox(height: 2 * _mm),
        _brandWord(h * 0.13, _c(t.onHeader)),
        pw.SizedBox(height: 1 * _mm),
        _fit(_say(tx.tagline,
            pw.TextStyle(color: _c(t.onHeader), fontSize: h * 0.065))),
        pw.SizedBox(height: 3 * _mm),
        if (qr != null)
          pw.Container(
            padding: const pw.EdgeInsets.all(1.2 * _mm),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              borderRadius: pw.BorderRadius.circular(2 * _mm),
            ),
            child: pw.SvgImage(svg: qr, width: h * 0.26, height: h * 0.26),
          ),
      ],
    );
    final pw.Widget wrap = pw.Container(
      width: w,
      height: h,
      decoration: pw.BoxDecoration(
        gradient: pw.LinearGradient(
          colors: <PdfColor>[
            _c(t.header),
            _c(JarTheme.mix(t.header, t.highlight, 0.25)),
            _c(t.header),
          ],
        ),
      ),
      child: pw.Row(children: <pw.Widget>[
        pw.Expanded(child: side1),
        pw.Container(
            width: 0.8,
            height: h * 0.5,
            color: _c(JarTheme.mix(t.onHeader, t.header, 0.6))),
        pw.Expanded(child: side2),
      ]),
    );
    if (!d.mirror) return wrap;
    return pw.Transform(
      transform: Matrix4.diagonal3Values(-1, 1, 1),
      alignment: pw.Alignment.center,
      child: wrap,
    );
  }

  // --- parts --------------------------------------------------------------

  pw.Widget _owl(double size) {
    final Uint8List? png = art.owlPng;
    if (png == null) return pw.SizedBox(width: size, height: size);
    return pw.Image(pw.MemoryImage(png),
        width: size, height: size, fit: pw.BoxFit.contain);
  }

  pw.Widget _logo(double height, {required bool dark}) {
    final String? svg = dark ? (art.logoMonoSvg ?? art.logoSvg) : art.logoSvg;
    if (svg != null && svg.trim().isNotEmpty) {
      try {
        return pw.SvgImage(svg: svg, height: height);
      } catch (_) {/* the wordmark below */}
    }
    return pw.Text('DGOTIX',
        textDirection: pw.TextDirection.ltr,
        style: pw.TextStyle(
            color: dark ? _c(t.onHeader) : _c(t.accent),
            fontWeight: pw.FontWeight.bold,
            fontSize: height * 0.8));
  }

  /// "SmartBudget", the same in every language.
  pw.Widget _brandWord(double size, PdfColor colour) => pw.Text('SmartBudget',
      textDirection: pw.TextDirection.ltr,
      style: pw.TextStyle(
          color: colour, fontSize: size, fontWeight: pw.FontWeight.bold));

  /// "Amount: ________" to fill in with a pen; [value] printed on the line.
  pw.Widget _writeLine(String label, pw.TextStyle style, double gap,
          {String value = ''}) =>
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: <pw.Widget>[
          _say('$label:', style),
          pw.SizedBox(width: gap * 2),
          pw.Expanded(
            child: pw.Container(
              padding: pw.EdgeInsets.only(bottom: gap),
              decoration: pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(
                      color: _c(JarTheme.mix(t.ink, 0xFFFFFFFF, 0.55)),
                      width: 0.6,
                      style: pw.BorderStyle.dotted),
                ),
              ),
              child: pw.SizedBox(
                height: (style.fontSize ?? 8) * 1.5,
                child: value.isEmpty
                    ? null
                    : pw.FittedBox(
                        fit: pw.BoxFit.scaleDown,
                        alignment: rtl
                            ? pw.Alignment.bottomRight
                            : pw.Alignment.bottomLeft,
                        child: _say(
                            value, style.copyWith(color: _c(t.accent)))),
              ),
            ),
          ),
        ],
      );

  pw.Widget _fit(pw.Widget child) =>
      pw.FittedBox(fit: pw.BoxFit.scaleDown, child: child);

  pw.Widget _sparkle(double size, PdfColor colour) => pw.CustomPaint(
        size: PdfPoint(size, size),
        painter: (PdfGraphics g, PdfPoint box) {
          final double s = box.x;
          for (int i = 0; i < JarShapes.sparkle.length; i++) {
            final List<double> p = JarShapes.sparkle[i];
            if (i == 0) {
              g.moveTo(p[0] * s, box.y - p[1] * s);
            } else {
              g.lineTo(p[0] * s, box.y - p[1] * s);
            }
          }
          g
            ..closePath()
            ..setFillColor(colour)
            ..fillPath();
        },
      );

  PdfColor _ink(InkRole role) => _c(switch (role) {
        InkRole.main || InkRole.border => printStrong(t),
        InkRole.fill || InkRole.white => 0xFFFFFFFF,
        InkRole.gold => t.highlight,
        InkRole.dark => 0xFF0F172A,
      });

  /// Vector icon pieces in a [w] × [h] box (PDF's y axis points up).
  pw.Widget _pieces(List<Piece> pieces, double w, double h) => pw.CustomPaint(
        size: PdfPoint(w, h),
        painter: (PdfGraphics g, PdfPoint box) {
          double y(double v) => box.y - v * h;
          for (final Piece p in pieces) {
            final PdfColor c = _ink(p.role);
            switch (p) {
              case RRectPiece():
                final double sw = p.stroke * w;
                final double rw = p.w * w - sw;
                final double rh = p.h * h - sw;
                final double rr =
                    (p.r * w).clamp(0.0, (rw < rh ? rw : rh) / 2);
                g.drawRRect(p.x * w + sw / 2, y(p.y + p.h) + sw / 2, rw, rh,
                    rr, rr);
                _finish(g, c, sw);
              case CirclePiece():
                final double sw = p.stroke * w;
                final double rad = p.r * (w < h ? w : h) - sw / 2;
                g.drawEllipse(p.cx * w, y(p.cy), rad, rad);
                _finish(g, c, sw);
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
                g.moveTo(
                    JarShapes.heartStart[0] * w, y(JarShapes.heartStart[1]));
                for (final List<double> q in JarShapes.heartCurves) {
                  g.curveTo(q[0] * w, y(q[1]), q[2] * w, y(q[3]), q[4] * w,
                      y(q[5]));
                }
                g.closePath();
                _finish(g, c, p.stroke * w);
            }
          }
        },
      );

  void _finish(PdfGraphics g, PdfColor c, double stroke) {
    if (stroke > 0) {
      g
        ..setStrokeColor(c)
        ..setLineWidth(stroke)
        ..strokePath();
    } else {
      g
        ..setFillColor(c)
        ..fillPath();
    }
  }

  // --- text (as on the savings cards) -------------------------------------

  static final RegExp _ltrRun = RegExp(
      r"[A-Za-z0-9$€£¥₺%][A-Za-z0-9$€£¥₺%.,'’\-  ]*[A-Za-z0-9$€£¥₺%]|[A-Za-z0-9$€£¥₺%]");

  /// One line; right to left, a row of pieces each in its own direction
  /// (the PDF library reverses Latin from a fallback font in RTL text).
  pw.Widget _say(String raw, pw.TextStyle style) {
    // The PDF library loses the space after a shadda ("ادّخر اليوم" would
    // print as one word); the words read the same without it.
    final String text = raw.replaceAll('\u0651', '');
    final pw.Widget line;
    if (!rtl) {
      line = pw.Text(text, maxLines: 1, style: style);
    } else {
      final List<pw.Widget> pieces = <pw.Widget>[];
      void add(String piece, {required bool ltr}) {
        // Arabic word by word: the PDF library can drop a space inside a
        // right-to-left run ("ادخر اليوم" printed as one word).
        for (final String p in ltr
            ? <String>[piece.trim()]
            : piece.trim().split(RegExp(r'\s+'))) {
          if (p.isEmpty) continue;
          if (pieces.isNotEmpty) {
            pieces.add(pw.SizedBox(width: (style.fontSize ?? 10) * 0.38));
          }
          pieces.add(pw.Text(p,
              textDirection: ltr ? pw.TextDirection.ltr : pw.TextDirection.rtl,
              style: style));
        }
      }

      int at = 0;
      for (final RegExpMatch m in _ltrRun.allMatches(text)) {
        add(text.substring(at, m.start), ltr: false);
        add(m[0]!, ltr: true);
        at = m.end;
      }
      add(text.substring(at), ltr: false);
      line = pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: pieces,
      );
    }
    return pw.Padding(
      padding: pw.EdgeInsets.only(top: (style.fontSize ?? 10) * 0.22),
      child: line,
    );
  }

  /// A short text on up to two lines, each shrunk to fit if needed.
  List<pw.Widget> _lines(String text, pw.TextStyle style,
      {bool center = false}) {
    final List<String> words =
        text.split(' ').where((String w) => w.isNotEmpty).toList();
    final int half = (words.length + 1) ~/ 2;
    final List<String> lines = words.length < 3
        ? <String>[text]
        : <String>[words.take(half).join(' '), words.skip(half).join(' ')];
    return <pw.Widget>[
      for (final String l in lines)
        center ? pw.Center(child: _fit(_say(l, style))) : _fit(_say(l, style)),
    ];
  }
}

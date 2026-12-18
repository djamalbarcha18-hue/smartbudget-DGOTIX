import 'dart:convert';
import 'dart:typed_data';

import 'package:smartbudget/features/digital_store/prints/data/print_pdf.dart';
import 'package:smartbudget/features/digital_store/prints/domain/print_design.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_cells.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_layout.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_themes.dart';

/// One sticker as an SVG file: shapes, colours and words stay editable
/// (Illustrator, Inkscape, Canva…); only the owl is an embedded picture.
/// The same SVG is drawn to a transparent PNG and shown as the preview.
/// Units are millimetres (viewBox), outside the shape is transparent.
class StickerSvg {
  StickerSvg({
    required this.texts,
    required this.theme,
    this.owlPng,
    this.qrSvg,
    this.fontFamily =
        '"IBM Plex Sans Arabic", "Noto Naskh Arabic", Arial, sans-serif',
    this.physicalSize = true,
    this.poses = const <OwlPose, Uint8List>{},
  });

  final PrintTexts texts;
  final JarTheme theme;
  final Uint8List? owlPng;
  final String? qrSvg;

  /// One family for drawing in the app; a list of fallbacks in the files.
  final String fontFamily;

  /// width/height in mm (a file to keep); plain numbers to draw it.
  final bool physicalSize;

  /// The owl expressions' pictures.
  final Map<OwlPose, Uint8List> poses;

  late final String? _owlData =
      owlPng == null ? null : 'data:image/png;base64,${base64Encode(owlPng!)}';

  bool get rtl => texts.rtl;

  /// The stickers of [d] (the sticker-sheet kinds), each with a file name.
  static List<(String, PrintPiece)> pieces(PrintDesign d) {
    final List<(String, PrintPiece)> out = <(String, PrintPiece)>[];
    final Map<PieceKind, int> seen = <PieceKind, int>{};
    for (final PrintPiece p in PrintPdf.stickers(d)) {
      final int n = (seen[p.kind] ?? 0) + 1;
      seen[p.kind] = n;
      final String what = p.pose?.name ??
          p.goal?.name ??
          p.envelope?.name ??
          switch (p.kind) {
            PieceKind.milestone => '${(p.index + 1) * 25}',
            PieceKind.motivation => '${p.index + 1}',
            _ => p.kind.name,
          };
      final String group = switch (p.kind) {
        PieceKind.owlPose => 'owl',
        PieceKind.brandOwl || PieceKind.brandQr || PieceKind.brandWide =>
          'brand',
        _ => p.kind.name,
      };
      out.add(('$group-$what', p));
    }
    return out;
  }

  String of(PrintPiece p) {
    final double w = p.w, h = p.h;
    final StringBuffer b = StringBuffer()
      ..write('<svg xmlns="http://www.w3.org/2000/svg" '
          'xmlns:xlink="http://www.w3.org/1999/xlink" ')
      ..write(physicalSize
          ? 'width="${_n(w)}mm" height="${_n(h)}mm" '
          : 'width="${_n(w)}" height="${_n(h)}" ')
      ..write('viewBox="0 0 ${_n(w)} ${_n(h)}">')
      ..write('<title>SmartBudget · DGOTIX</title>');
    switch (p.kind) {
      case PieceKind.owlPose:
        _disc(b, w, JarTheme.mix(theme.header, 0xFFFFFFFF, 0.88));
        final Uint8List? png = poses[p.pose];
        if (png == null) {
          _owl(b, w * 0.14, w * 0.14, w * 0.72);
        } else {
          b.write('<image x="${_n(w * 0.12)}" y="${_n(w * 0.12)}" '
              'width="${_n(w * 0.76)}" height="${_n(w * 0.76)}" '
              'preserveAspectRatio="xMidYMid meet" '
              'href="data:image/png;base64,${base64Encode(png)}"/>');
        }
      case PieceKind.brandOwl:
        _disc(b, w, theme.header);
        _owl(b, w * 0.25, w * 0.14, w * 0.5);
        _text(b, 'SmartBudget', w / 2, w * 0.78, w * 0.1, theme.onHeader,
            maxW: w * 0.6, latin: true);
      case PieceKind.brandQr:
        _disc(b, w, 0xFFFFFFFF);
        _qr(b, w * 0.27, w * 0.15, w * 0.46);
        _text(b, 'SmartBudget', w / 2, w * 0.79, w * 0.1, printStrong(theme),
            maxW: w * 0.62, latin: true);
      case PieceKind.brandWide:
        _brandWide(b, w, h);
      case PieceKind.goal:
        _goal(b, p.goal!, w);
      case PieceKind.envelope:
        _envelope(b, p.envelope!, w, h);
      case PieceKind.motivation:
        _motivation(b, p.index, w, h);
      case PieceKind.milestone:
        _milestone(b, p.index, w);
      case PieceKind.label ||
            PieceKind.bookmark ||
            PieceKind.phone:
        // Print-only pieces (PDF); not offered as files.
        _disc(b, w < h ? w : h, theme.header);
    }
    b.write('</svg>');
    return b.toString();
  }

  // --- pieces -------------------------------------------------------------

  void _disc(StringBuffer b, double w, int fill, {int? ring}) {
    final double r = w / 2;
    b
      ..write('<circle cx="${_n(r)}" cy="${_n(r)}" r="${_n(r - w * 0.0175)}" '
          'fill="#FFFFFF" stroke="${_hex(ring ?? theme.header)}" '
          'stroke-width="${_n(w * 0.035)}"/>')
      ..write('<circle cx="${_n(r)}" cy="${_n(r)}" r="${_n(r - w * 0.085)}" '
          'fill="${_hex(fill)}"/>');
  }

  void _brandWide(StringBuffer b, double w, double h) {
    b
      ..write('<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="0">'
          '<stop offset="0" stop-color="${_hex(theme.header)}"/>'
          '<stop offset="1" stop-color="${_hex(JarTheme.mix(theme.header, theme.highlight, 0.35))}"/>'
          '</linearGradient></defs>')
      ..write(_rrect(h * 0.02, h * 0.02, w - h * 0.04, h - h * 0.04, h * 0.18,
          fill: 'url(#g)', stroke: '#FFFFFF', strokeW: h * 0.04));
    final double owl = h * 0.8;
    final double owlX = rtl ? w - h * 0.1 - owl : h * 0.1;
    _owl(b, owlX, h * 0.1, owl);
    final double textW = w - owl - h * 0.35;
    final double cx = rtl ? (h * 0.12 + textW / 2) : (w - h * 0.12 - textW / 2);
    _text(b, 'SmartBudget', cx, h * 0.4, h * 0.2, theme.onHeader,
        maxW: textW, latin: true);
    _text(b, texts.tagline, cx, h * 0.62, h * 0.1, theme.onHeader,
        maxW: textW, bold: false);
    _text(b, 'dgotix.com', cx, h * 0.8, h * 0.09, theme.highlight,
        maxW: textW, latin: true);
  }

  void _goal(StringBuffer b, JarGoal g, double w) {
    _disc(b, w, JarTheme.mix(theme.header, 0xFFFFFFFF, 0.85));
    if (g == JarGoal.other) {
      _owl(b, w * 0.35, w * 0.16, w * 0.3);
      _text(b, texts.myGoal, w / 2, w * 0.6, w * 0.1, theme.ink,
          maxW: w * 0.62);
      b.write('<line x1="${_n(w * 0.24)}" y1="${_n(w * 0.75)}" '
          'x2="${_n(w * 0.76)}" y2="${_n(w * 0.75)}" '
          'stroke="${_hex(JarTheme.mix(theme.ink, 0xFFFFFFFF, 0.5))}" '
          'stroke-width="${_n(w * 0.008)}" stroke-dasharray="${_n(w * 0.02)} ${_n(w * 0.015)}"/>');
      return;
    }
    _pieces(b, g.art, w * 0.29, w * 0.17, w * 0.42);
    _text(b, texts.goalNames[g] ?? '', w / 2, w * 0.75, w * 0.1, theme.ink,
        maxW: w * 0.64);
  }

  void _envelope(StringBuffer b, Envelope e, double w, double h) {
    final double sw = h * 0.035;
    final double strip = h * 0.82;
    final double sx = rtl ? w - strip - sw / 2 : sw / 2;
    b
      ..write(_rrect(sw / 2, sw / 2, w - sw, h - sw, h * 0.16,
          fill: '#FFFFFF'))
      // The coloured strip: rounded on the outside, square inside.
      ..write(_rrect(sx, sw / 2, strip, h - sw, h * 0.14,
          fill: _hex(theme.header)))
      ..write('<rect x="${_n(rtl ? sx : sx + strip / 2)}" y="${_n(sw / 2)}" '
          'width="${_n(strip / 2)}" height="${_n(h - sw)}" '
          'fill="${_hex(theme.header)}"/>')
      ..write(_rrect(sw / 2, sw / 2, w - sw, h - sw, h * 0.16,
          fill: 'none', stroke: _hex(theme.header), strokeW: sw));
    final double ccx = sx + strip / 2;
    b.write('<circle cx="${_n(ccx)}" cy="${_n(h / 2)}" r="${_n(h * 0.29)}" '
        'fill="#FFFFFF"/>');
    _pieces(b, e.art, ccx - h * 0.2, h / 2 - h * 0.2, h * 0.4);

    final double left = rtl ? h * 0.12 : strip + h * 0.12;
    final double right = rtl ? w - strip - h * 0.12 : w - h * 0.12;
    final double tw = right - left;
    _text(b, texts.envelopeNames[e] ?? '', (left + right) / 2, h * 0.32,
        h * 0.16, theme.ink,
        maxW: tw);
    for (final (String label, double y) in <(String, double)>[
      (texts.amount, h * 0.6),
      (texts.month, h * 0.82),
    ]) {
      final double fs = h * 0.1;
      final double lw = _width('$label:', fs) + h * 0.06;
      final double ax = rtl ? right : left;
      _text(b, '$label:', ax, y, fs, theme.muted,
          maxW: tw, anchor: 'start', bold: false);
      final double x1 = rtl ? left : left + lw;
      final double x2 = rtl ? right - lw : right;
      b.write('<line x1="${_n(x1)}" y1="${_n(y + fs * 0.15)}" '
          'x2="${_n(x2)}" y2="${_n(y + fs * 0.15)}" '
          'stroke="${_hex(JarTheme.mix(theme.ink, 0xFFFFFFFF, 0.55))}" '
          'stroke-width="${_n(h * 0.006)}" '
          'stroke-dasharray="${_n(h * 0.012)} ${_n(h * 0.012)}"/>');
    }
  }

  void _motivation(StringBuffer b, int i, double w, double h) {
    b
      ..write('<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1">'
          '<stop offset="0" stop-color="${_hex(theme.page)}"/>'
          '<stop offset="1" stop-color="${_hex(theme.pageAlt)}"/>'
          '</linearGradient></defs>')
      ..write(_rrect(h * 0.02, h * 0.02, w - h * 0.04, h - h * 0.04, h * 0.18,
          fill: 'url(#g)', stroke: _hex(theme.header), strokeW: h * 0.04));
    final double owl = h * 0.78;
    _owl(b, rtl ? w - h * 0.08 - owl : h * 0.08, h * 0.11, owl);
    final double tw = w - owl - h * 0.3;
    final double cx = rtl ? h * 0.12 + tw / 2 : w - h * 0.12 - tw / 2;
    final List<String> lines =
        _split(texts.phrases[i % texts.phrases.length]);
    // One size for both lines: the one the longer line needs.
    double fs = h * 0.15;
    for (final String l in lines) {
      final double need = _width(l, fs);
      if (need > tw) fs = fs * tw / need;
    }
    double y = lines.length == 1 ? h * 0.48 : h * 0.5 - fs * 0.62;
    for (final String l in lines) {
      _text(b, l, cx, y, fs, theme.ink, maxW: tw);
      y += fs * 1.25;
    }
    _text(b, 'SmartBudget', cx, h * 0.84, h * 0.09, theme.accent,
        maxW: tw, latin: true);
  }

  void _milestone(StringBuffer b, int i, double w) {
    final bool done = i == 3;
    final int ink = done ? theme.onHeader : printStrong(theme);
    _disc(b,
        w,
        done ? theme.header : JarTheme.mix(theme.highlight, 0xFFFFFFFF, 0.8),
        ring: done ? theme.highlight : null);
    if (done) _owl(b, w * 0.36, w * 0.13, w * 0.28);
    _text(b, '${(i + 1) * 25}%', w / 2, done ? w * 0.6 : w * 0.54,
        w * (done ? 0.17 : 0.24), done ? theme.highlight : ink,
        maxW: w * 0.7, latin: true);
    _text(b, texts.milestones[i], w / 2, done ? w * 0.75 : w * 0.72,
        w * 0.095, ink,
        maxW: w * 0.62);
  }

  // --- parts --------------------------------------------------------------

  void _owl(StringBuffer b, double x, double y, double size) {
    final String? data = _owlData;
    if (data == null) return;
    b.write('<image x="${_n(x)}" y="${_n(y)}" width="${_n(size)}" '
        'height="${_n(size)}" preserveAspectRatio="xMidYMid meet" '
        'href="$data"/>');
  }

  /// The QR code's own SVG, placed in a [size] square.
  void _qr(StringBuffer b, double x, double y, double size) {
    final String? qr = qrSvg;
    if (qr == null) {
      _owl(b, x, y, size);
      return;
    }
    final RegExpMatch? box =
        RegExp(r'viewBox="0 0 ([\d.]+) ([\d.]+)"').firstMatch(qr);
    final double side = double.tryParse(box?[1] ?? '') ?? 1;
    final int open = qr.indexOf('>', qr.indexOf('<svg'));
    final int close = qr.lastIndexOf('</svg>');
    if (open < 0 || close < open) return;
    b.write('<g transform="translate(${_n(x)} ${_n(y)}) '
        'scale(${(size / side).toStringAsFixed(6)})">'
        '${qr.substring(open + 1, close)}</g>');
  }

  void _text(StringBuffer b, String text, double x, double y, double size,
      int colour,
      {required double maxW,
      String anchor = 'middle',
      bool bold = true,
      bool latin = false}) {
    if (text.trim().isEmpty) return;
    double fs = size;
    final double need = _width(text, fs);
    if (need > maxW) fs = fs * maxW / need;
    // In right-to-left text "start" is the right edge.
    final String a = anchor == 'start' && rtl ? 'end' : anchor;
    b.write('<text x="${_n(x)}" y="${_n(y + fs * 0.35)}" '
        'font-family=\'$fontFamily\' font-size="${_n(fs)}" '
        'font-weight="${bold ? 700 : 400}" fill="${_hex(colour)}" '
        'text-anchor="$a"'
        '${rtl && !latin ? ' direction="rtl"' : ''}>${_esc(text)}</text>');
  }

  /// A rough width, to shrink a word that would overflow its space.
  static double _width(String text, double fs) {
    double units = 0;
    for (final int r in text.runes) {
      units += r == 0x20
          ? 0.28
          : (r >= 0x2E80
              ? 1.0
              : (r >= 0x0600 && r < 0x0700
                  ? 0.5
                  : (r >= 0x41 && r <= 0x5A ? 0.72 : 0.62)));
    }
    return units * fs;
  }

  static List<String> _split(String text) {
    final List<String> words =
        text.split(' ').where((String w) => w.isNotEmpty).toList();
    if (words.length < 3) return <String>[text];
    final int half = (words.length + 1) ~/ 2;
    return <String>[words.take(half).join(' '), words.skip(half).join(' ')];
  }

  String _rrect(double x, double y, double w, double h, double r,
          {String fill = 'none', String? stroke, double strokeW = 0}) =>
      '<rect x="${_n(x)}" y="${_n(y)}" width="${_n(w)}" height="${_n(h)}" '
      'rx="${_n(r)}" ry="${_n(r)}" fill="$fill"'
      '${stroke == null ? '' : ' stroke="$stroke" stroke-width="${_n(strokeW)}"'}/>';

  int _ink(InkRole role) => switch (role) {
        InkRole.main || InkRole.border => printStrong(theme),
        InkRole.fill || InkRole.white => 0xFFFFFFFF,
        InkRole.gold => theme.highlight,
        InkRole.dark => 0xFF0F172A,
      };

  /// Icon pieces in a [size] square at ([x], [y]).
  void _pieces(StringBuffer b, List<Piece> pieces, double x, double y,
      double size) {
    String px(double v) => _n(x + v * size);
    String py(double v) => _n(y + v * size);
    for (final Piece p in pieces) {
      final String c = _hex(_ink(p.role));
      switch (p) {
        case RRectPiece():
          final double rw = p.w * size, rh = p.h * size;
          final double r =
              (p.r * size).clamp(0.0, (rw < rh ? rw : rh) / 2);
          if (p.stroke > 0) {
            final double sw = p.stroke * size;
            b.write('<rect x="${_n(x + p.x * size + sw / 2)}" '
                'y="${_n(y + p.y * size + sw / 2)}" width="${_n(rw - sw)}" '
                'height="${_n(rh - sw)}" rx="${_n(r)}" fill="none" '
                'stroke="$c" stroke-width="${_n(sw)}"/>');
          } else {
            b.write('<rect x="${px(p.x)}" y="${py(p.y)}" width="${_n(rw)}" '
                'height="${_n(rh)}" rx="${_n(r)}" fill="$c"/>');
          }
        case CirclePiece():
          final double sw = p.stroke * size;
          final double r = p.r * size - sw / 2;
          b.write('<circle cx="${px(p.cx)}" cy="${py(p.cy)}" r="${_n(r)}" '
              '${sw > 0 ? 'fill="none" stroke="$c" stroke-width="${_n(sw)}"' : 'fill="$c"'}/>');
        case PolyPiece():
          final StringBuffer pts = StringBuffer();
          for (int k = 0; k + 1 < p.points.length; k += 2) {
            pts.write('${px(p.points[k])},${py(p.points[k + 1])} ');
          }
          b.write('<polygon points="${pts.toString().trim()}" fill="$c"/>');
        case HeartPiece():
          final StringBuffer d = StringBuffer(
              'M${px(JarShapes.heartStart[0])} ${py(JarShapes.heartStart[1])}');
          for (final List<double> q in JarShapes.heartCurves) {
            d.write(' C${px(q[0])} ${py(q[1])} ${px(q[2])} ${py(q[3])} '
                '${px(q[4])} ${py(q[5])}');
          }
          d.write('Z');
          b.write(p.stroke > 0
              ? '<path d="$d" fill="none" stroke="$c" stroke-width="${_n(p.stroke * size)}"/>'
              : '<path d="$d" fill="$c"/>');
      }
    }
  }

  static String _n(double v) {
    final String s = v.toStringAsFixed(3);
    return s.contains('.')
        ? s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')
        : s;
  }

  static String _hex(int argb) =>
      '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  static String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}

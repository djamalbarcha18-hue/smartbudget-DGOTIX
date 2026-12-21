import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The Ramadan colours: night blue and gold, the same in every theme (the
/// cards under them follow the user's theme).
abstract final class RamadanColors {
  static const Color night = Color(0xFF042C53);
  static const Color nightSoft = Color(0xFF0C447C);
  static const Color gold = Color(0xFFFAC775);
  static const Color glow = Color(0xFFEF9F27);
  static const Color dim = Color(0xFF854F0B);
  static const Color cream = Color(0xFFFAEEDA);
  static const Color sky = Color(0xFFB5D4F4);
}

/// A light zellij pattern (eight-pointed stars) in thin gold lines. Drawn,
/// not a picture: nothing to download and sharp at any size.
class ZellijPainter extends CustomPainter {
  const ZellijPainter({this.tile = 48, this.opacity = 0.24});
  final double tile;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = tile / 56
      ..color = RamadanColors.gold.withValues(alpha: opacity);
    final double h = tile / 4; // half a star's square
    final double r = h * math.sqrt2;
    final Path path = Path();
    void seg(double x1, double y1, double x2, double y2) => path
      ..moveTo(x1, y1)
      ..lineTo(x2, y2);
    // Centred, so the pattern is the same on both sides.
    final double x0 = (size.width / 2) % tile - tile;
    for (double x = x0; x < size.width; x += tile) {
      for (double y = 0; y < size.height; y += tile) {
        final double cx = x + tile / 2, cy = y + tile / 2;
        path
          ..addRect(Rect.fromCircle(center: Offset(cx, cy), radius: h))
          ..addPolygon(<Offset>[
            Offset(cx, cy - r),
            Offset(cx + r, cy),
            Offset(cx, cy + r),
            Offset(cx - r, cy),
          ], true);
        seg(x, cy, cx - r, cy);
        seg(cx + r, cy, x + tile, cy);
        seg(cx, y, cx, cy - r);
        seg(cx, cy + r, cx, y + tile);
        seg(x, y, cx - h, cy - h);
        seg(x + tile, y, cx + h, cy - h);
        seg(x, y + tile, cx - h, cy + h);
        seg(x + tile, y + tile, cx + h, cy + h);
      }
    }
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawPath(path, line);
    canvas.restore();
  }

  @override
  bool shouldRepaint(ZellijPainter old) =>
      tile != old.tile || opacity != old.opacity;
}

/// Night blue with the zellij over it.
class ZellijPanel extends StatelessWidget {
  const ZellijPanel({super.key, required this.child, this.tile = 48});
  final Widget child;
  final double tile;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: RamadanColors.night,
        child: CustomPaint(painter: ZellijPainter(tile: tile), child: child),
      );
}

enum LanternState { lit, current, unlit }

/// A Ramadan lantern. It is lit as its week passes, not for saving: nobody
/// is shown a dark lantern for having spent more.
class Lantern extends StatelessWidget {
  const Lantern({super.key, required this.state, this.height = 64});
  final LanternState state;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(
          size: Size(height * 0.56, height),
          painter: _LanternPainter(state),
        ),
      );
}

class _LanternPainter extends CustomPainter {
  const _LanternPainter(this.state);
  final LanternState state;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 56 x 100 grid.
    canvas.save();
    canvas.scale(size.width / 56, size.height / 100);
    final bool lit = state == LanternState.lit;
    final Color metal = state == LanternState.unlit
        ? RamadanColors.gold.withValues(alpha: 0.6)
        : RamadanColors.gold;
    final Color glass = switch (state) {
      LanternState.lit => RamadanColors.glow,
      LanternState.current => RamadanColors.dim,
      LanternState.unlit => RamadanColors.nightSoft,
    };
    final Paint line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..color = metal;
    final Paint solid = Paint()..color = metal;

    if (lit) {
      canvas.drawCircle(
        const Offset(28, 58),
        34,
        Paint()
          ..shader = RadialGradient(colors: <Color>[
            RamadanColors.glow.withValues(alpha: 0.45),
            RamadanColors.glow.withValues(alpha: 0),
          ]).createShader(
              Rect.fromCircle(center: const Offset(28, 58), radius: 34)),
      );
    }

    // Ring, cap and dome.
    canvas.drawCircle(const Offset(28, 7), 5, line);
    canvas.drawRect(const Rect.fromLTWH(25, 12, 6, 5), solid);
    final Path dome = Path()
      ..moveTo(13, 34)
      ..cubicTo(13, 23, 24, 24, 28, 16)
      ..cubicTo(32, 24, 43, 23, 43, 34)
      ..close();
    canvas.drawPath(dome, Paint()..color = glass);
    canvas.drawPath(dome, line);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(9, 33, 38, 4), const Radius.circular(2)),
        solid);

    // The glass body, wider in the middle, with a pointed arch.
    final Path body = Path()
      ..moveTo(12, 37)
      ..lineTo(44, 37)
      ..lineTo(49, 58)
      ..lineTo(41, 82)
      ..lineTo(15, 82)
      ..lineTo(7, 58)
      ..close();
    canvas.drawPath(body, Paint()..color = glass);
    if (state != LanternState.unlit) {
      canvas.drawCircle(
          const Offset(28, 62),
          lit ? 9 : 5,
          Paint()
            ..color = (lit ? RamadanColors.cream : RamadanColors.gold)
                .withValues(alpha: lit ? 0.95 : 0.7));
    }
    canvas.drawPath(body, line);
    final Path arch = Path()
      ..moveTo(20, 82)
      ..lineTo(20, 57)
      ..cubicTo(20, 49, 27, 48, 28, 42)
      ..cubicTo(29, 48, 36, 49, 36, 57)
      ..lineTo(36, 82);
    canvas.drawPath(arch, line..strokeWidth = 1.5);
    canvas.drawLine(const Offset(7, 58), const Offset(20, 58), line);
    canvas.drawLine(const Offset(36, 58), const Offset(49, 58), line);

    // Foot.
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(12, 82, 32, 4), const Radius.circular(2)),
        solid);
    canvas.drawPath(
        Path()
          ..moveTo(17, 86)
          ..lineTo(39, 86)
          ..lineTo(43, 93)
          ..lineTo(13, 93)
          ..close(),
        solid);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LanternPainter old) => state != old.state;
}

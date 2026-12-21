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

/// A wide lantern whose light is [child] (the QR code of a greeting card),
/// on a white pane large enough to be scanned.
class PaneLantern extends StatelessWidget {
  const PaneLantern({super.key, required this.height, required this.child});
  final double height;
  final Widget child;

  // Drawn on a 100 x 136 grid; the pane is a 58 square centred in the glass.
  static const double _w = 100;
  static const double _h = 136;

  @override
  Widget build(BuildContext context) {
    final double u = height / _h;
    return SizedBox(
      width: _w * u,
      height: height,
      child: CustomPaint(
        painter: const _PaneLanternPainter(),
        child: Stack(
          children: <Widget>[
            Positioned(
              left: 21 * u,
              top: 50 * u,
              width: 58 * u,
              height: 58 * u,
              child: Container(
                clipBehavior: Clip.antiAlias,
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5 * u),
                  border: Border.all(color: RamadanColors.gold, width: u),
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(5 * u),
                ),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaneLanternPainter extends CustomPainter {
  const _PaneLanternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / PaneLantern._w, size.height / PaneLantern._h);
    final Paint line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round
      ..color = RamadanColors.gold;
    final Paint solid = Paint()..color = RamadanColors.gold;
    // Lit from the pane: nearly white beside it, amber at the edges.
    const Rect light = Rect.fromLTRB(-10, 19, 110, 139);
    final Paint glass = Paint()
      ..shader = const RadialGradient(
        colors: <Color>[
          Color(0xFFFFF6DC),
          Color(0xFFFFE09A),
          Color(0xFFF7B544),
          Color(0xFFD9861A),
        ],
        stops: <double>[0.35, 0.55, 0.75, 1],
      ).createShader(light);
    void bar(double x, double y, double w, double h) => canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h), const Radius.circular(2)),
        solid);

    final Rect halo =
        Rect.fromCircle(center: const Offset(50, 79), radius: 104);
    canvas.drawCircle(
        halo.center,
        104,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              const Color(0xFFFFD98A).withValues(alpha: 0.85),
              RamadanColors.glow.withValues(alpha: 0.5),
              RamadanColors.glow.withValues(alpha: 0.16),
              RamadanColors.glow.withValues(alpha: 0),
            ],
            stops: const <double>[0.3, 0.5, 0.75, 1],
          ).createShader(halo));

    // Ring, neck and dome.
    canvas.drawCircle(const Offset(50, 6), 4.6, line);
    canvas.drawRect(const Rect.fromLTWH(47.5, 10.5, 5, 5), solid);
    final Path dome = Path()
      ..moveTo(20, 38)
      ..cubicTo(20, 24, 44, 26, 50, 15)
      ..cubicTo(56, 26, 80, 24, 80, 38)
      ..close();
    canvas.drawPath(dome, glass);
    canvas.drawPath(dome, line);
    canvas.drawPath(
        Path()
          ..moveTo(38, 38)
          ..cubicTo(38, 28, 48, 27, 50, 17)
          ..cubicTo(52, 27, 62, 28, 62, 38),
        line);
    bar(14, 37, 72, 4.5);

    // The glass, wider in the middle.
    final Path body = Path()
      ..moveTo(17, 41.5)
      ..lineTo(83, 41.5)
      ..lineTo(94, 78)
      ..lineTo(81, 116)
      ..lineTo(19, 116)
      ..lineTo(6, 78)
      ..close();
    canvas.drawPath(body, glass);
    canvas.drawPath(body, line);
    canvas.drawLine(const Offset(6, 78), const Offset(21, 78), line);
    canvas.drawLine(const Offset(79, 78), const Offset(94, 78), line);

    // Foot.
    bar(15, 116, 70, 4.5);
    canvas.drawPath(
        Path()
          ..moveTo(27, 120.5)
          ..lineTo(73, 120.5)
          ..lineTo(80, 131)
          ..lineTo(20, 131)
          ..close(),
        solid);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PaneLanternPainter old) => false;
}

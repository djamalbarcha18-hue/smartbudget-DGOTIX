import 'package:flutter/material.dart';

import 'package:smartbudget/design_system/tokens/ds_colors.dart';

/// The calm scene behind the app's glass: the page color as a gentle gradient
/// with a couple of very soft light pools in the brand blue. It is what gives the translucent surfaces something
/// to refract — without it, glass on a flat color just looks grey.
///
/// Static and cheap: painted once inside a [RepaintBoundary] and only repainted
/// when the theme changes.
class DsBackdrop extends StatelessWidget {
  const DsBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool dark = theme.brightness == Brightness.dark;
    final DsColors? colors = theme.extension<DsColors>();
    return RepaintBoundary(
      child: CustomPaint(
        painter: colors == DsColors.emerald
            ? _BackdropPainter.emerald
            : dark
                ? _BackdropPainter.dark
                : colors == DsColors.beige
                ? _BackdropPainter.beige
                : colors == DsColors.sage
                    ? _BackdropPainter.sage
                    : colors == DsColors.blush
                        ? _BackdropPainter.blush
                        : _BackdropPainter.light,
        size: Size.infinite,
      ),
    );
  }
}

class _Glow {
  const _Glow(this.center, this.radius, this.color);

  /// Center as a fraction of the canvas (0..1 on each axis).
  final Offset center;

  /// Radius as a fraction of the canvas' longest side.
  final double radius;
  final Color color;
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter({
    required this.top,
    required this.bottom,
    required this.glows,
  });

  final Color top;
  final Color bottom;
  final List<_Glow> glows;

  // The original page colors, with a very soft DGOTIX-blue light so the glass
  // has depth — calm, a single hue, nothing competing with the data.
  static const _BackdropPainter dark = _BackdropPainter(
    top: Color(0xFF0E1628),
    bottom: Color(0xFF0B1120),
    glows: <_Glow>[
      _Glow(Offset(0.92, 0.02), 0.55, Color(0x261680F7)),
      _Glow(Offset(0.10, 0.90), 0.50, Color(0x141680F7)),
    ],
  );

  static const _BackdropPainter light = _BackdropPainter(
    top: Color(0xFFF7FAFD),
    bottom: Color(0xFFF0F4F9),
    glows: <_Glow>[
      _Glow(Offset(0.92, 0.02), 0.55, Color(0x171680F7)),
      _Glow(Offset(0.10, 0.90), 0.50, Color(0x0F1680F7)),
    ],
  );

  // Beige: warm paper, no blue light.
  static const _BackdropPainter beige = _BackdropPainter(
    top: Color(0xFFF8F6F1),
    bottom: Color(0xFFF3EFE8),
    glows: <_Glow>[
      _Glow(Offset(0.92, 0.02), 0.55, Color(0x0FD9C7A7)),
    ],
  );

  // Emerald Night: deep green-black, a faint emerald light from the top corner.
  static const _BackdropPainter emerald = _BackdropPainter(
    top: Color(0xFF0A2520),
    bottom: Color(0xFF061A16),
    glows: <_Glow>[
      _Glow(Offset(0.95, 0.0), 0.5, Color(0x1A2EC7A4)),
      _Glow(Offset(0.0, 1.0), 0.55, Color(0x0A6DE7C1)),
    ],
  );

  // Blush: soft pink paper, with gentle pink light pools.
  static const _BackdropPainter blush = _BackdropPainter(
    top: Color(0xFFFFF1F6),
    bottom: Color(0xFFFDE8F1),
    glows: <_Glow>[
      _Glow(Offset(0.0, 0.22), 0.5, Color(0x1FF472B6)),
      _Glow(Offset(0.98, 0.04), 0.42, Color(0x14DB2777)),
      _Glow(Offset(1.0, 1.0), 0.55, Color(0x29F472B6)),
    ],
  );

  // Sage: a light grey-green, a faint green light.
  static const _BackdropPainter sage = _BackdropPainter(
    top: Color(0xFFF3F6F2),
    bottom: Color(0xFFEDF1EC),
    glows: <_Glow>[
      _Glow(Offset(0.92, 0.02), 0.55, Color(0x0F9DB8A5)),
    ],
  );

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[top, bottom],
        ).createShader(rect),
    );
    final double longest = size.longestSide;
    for (final _Glow g in glows) {
      final Offset c = Offset(g.center.dx * size.width, g.center.dy * size.height);
      final double r = g.radius * longest;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[g.color, g.color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.top != top || old.bottom != bottom || old.glows != glows;
}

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
    // Royal Aurora: a pattern of money symbols and Jo over a near-black page.
    if (colors == DsColors.aurora) return const _AuroraBackdrop();
    return RepaintBoundary(
      child: CustomPaint(
        painter: colors == DsColors.emerald
            ? _BackdropPainter.emerald
            : dark
                ? _BackdropPainter.dark
                : colors == DsColors.beige
                ? _BackdropPainter.beige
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

  // Emerald Night: deep emerald, a faint teal light from the top corner.
  static const _BackdropPainter emerald = _BackdropPainter(
    top: Color(0xFF0B2A23),
    bottom: Color(0xFF08211B),
    glows: <_Glow>[
      _Glow(Offset(0.95, 0.0), 0.5, Color(0x142BC4A3)),
      _Glow(Offset(0.0, 1.0), 0.55, Color(0x0A83D8C1)),
    ],
  );

  // Blush: near-white paper with only a whisper of pink light.
  static const _BackdropPainter blush = _BackdropPainter(
    top: Color(0xFFFFFBFC),
    bottom: Color(0xFFFFF6F9),
    glows: <_Glow>[
      _Glow(Offset(0.98, 0.04), 0.42, Color(0x0ADB2777)),
      _Glow(Offset(1.0, 1.0), 0.55, Color(0x0FF472B6)),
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

/// Royal Aurora's page: near-black under a pattern of money symbols, wallets
/// and Jo (one tile, repeated) whose thin lines shift from royal blue through
/// violet to gold across the screen. Faint, so the page stays calm; the cards
/// are solid, so the pattern never sits under any text.
class _AuroraBackdrop extends StatelessWidget {
  const _AuroraBackdrop();

  static const Color _page = Color(0xFF050607);
  static const List<Color> _gradient = <Color>[
    Color(0xFF2F7BF0), // royal blue
    Color(0xFF7A4FD6), // violet
    Color(0xFFD4AF37), // gold
  ];

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          const ColoredBox(color: _page),
          ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (Rect r) => const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _gradient,
            ).createShader(r),
            child: Image.asset(
              'assets/brand/aurora-pattern.png',
              repeat: ImageRepeat.repeat,
              alignment: Alignment.topLeft,
              scale: 3,
              filterQuality: FilterQuality.medium,
              // The lines at about a third of their strength.
              color: const Color(0x5CFFFFFF),
              colorBlendMode: BlendMode.modulate,
              excludeFromSemantics: true,
            ),
          ),
        ],
      ),
    );
  }
}

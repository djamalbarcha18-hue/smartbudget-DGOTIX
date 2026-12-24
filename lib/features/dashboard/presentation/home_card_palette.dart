import 'package:flutter/material.dart';

import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_glass.dart';
import 'package:smartbudget/features/dashboard/application/home_card_prefs.dart';

/// The colours of a home card: a deep gradient ([top] to [bottom]), the light
/// that glows from its corner, and the tones that read on it.
///
/// Meanings never change with the colour: good stays green (lime on Forest),
/// spending red, a warning amber.
@immutable
class HomeCardPalette {
  const HomeCardPalette({
    required this.top,
    required this.mid,
    required this.bottom,
    required this.glow,
    this.good = _green,
    this.sheen = 0.20,
  });

  final Color top;
  final Color mid;
  final Color bottom;
  final Color glow;

  /// How strong the light in the corner is.
  final double sheen;

  /// Income, savings, on or under plan.
  final Color good;

  static const Color _green = Color(0xFF5DCAA5);
  static const Color amber = Color(0xFFF2B35B);
  static const Color red = Color(0xFFF59A9A);

  /// The palette of [color]; the app colour is [brand] made deep.
  static HomeCardPalette of(HomeCardColor color, Color brand) =>
      switch (color) {
        HomeCardColor.theme => HomeCardPalette(
            top: Color.lerp(brand, Colors.black, 0.50)!,
            mid: Color.lerp(brand, Colors.black, 0.64)!,
            bottom: Color.lerp(brand, Colors.black, 0.78)!,
            glow: Color.lerp(brand, Colors.white, 0.25)!,
          ),
        HomeCardColor.midnight => const HomeCardPalette(
            // Pure black (the owner's choice), with a breath of light.
            top: Color(0xFF000000),
            mid: Color(0xFF000000),
            bottom: Color(0xFF000000),
            glow: Color(0xFFDCE3EE),
            sheen: 0.07,
          ),
        HomeCardColor.forest => const HomeCardPalette(
            top: Color(0xFF29452A),
            mid: Color(0xFF14291A),
            bottom: Color(0xFF08160E),
            glow: Color(0xFFC8F250),
            good: Color(0xFFC8F250),
          ),
        HomeCardColor.emerald => const HomeCardPalette(
            top: Color(0xFF0F5C49),
            mid: Color(0xFF0A3D30),
            bottom: Color(0xFF05211A),
            glow: Color(0xFF52E3B5),
          ),
        HomeCardColor.amethyst => const HomeCardPalette(
            top: Color(0xFF4B3187),
            mid: Color(0xFF2D1E55),
            bottom: Color(0xFF170E30),
            glow: Color(0xFFB9A0FF),
          ),
        HomeCardColor.gold => const HomeCardPalette(
            top: Color(0xFF66501F),
            mid: Color(0xFF3B2D12),
            bottom: Color(0xFF1D1507),
            glow: Color(0xFFF4D58D),
          ),
        HomeCardColor.burgundy => const HomeCardPalette(
            top: Color(0xFF7A2544),
            mid: Color(0xFF4B1529),
            bottom: Color(0xFF270913),
            glow: Color(0xFFFF9DB6),
          ),
      };

  /// Thin lines and tracks.
  Color get line => Color.lerp(mid, Colors.white, 0.18)!;

  /// Words that matter, and the quieter ones; both read on [top].
  Color get soft => Color.lerp(mid, Colors.white, 0.80)!;
  Color get softer => Color.lerp(mid, Colors.white, 0.62)!;

  /// Lightest at the far top corner, so the blue logo at the near one stays
  /// on the deeper part.
  LinearGradient get gradient => LinearGradient(
        begin: AlignmentDirectional.topEnd,
        end: AlignmentDirectional.bottomStart,
        colors: <Color>[top, mid, bottom],
        stops: const <double>[0, 0.52, 1],
      );

  BoxDecoration decoration([double radius = 22]) => BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: gradient,
        border: Border.all(color: glow.withValues(alpha: 0.18)),
        boxShadow: <BoxShadow>[
          BoxShadow(
              color: bottom.withValues(alpha: 0.32),
              blurRadius: 24,
              offset: const Offset(0, 12)),
        ],
      );

  /// The light in the card's corner, over the gradient.
  BoxDecoration light([double radius = 22]) => BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: RadialGradient(
          center: const AlignmentDirectional(0.95, -1.1),
          radius: 1.25,
          colors: <Color>[
            glow.withValues(alpha: sheen),
            glow.withValues(alpha: 0),
          ],
        ),
      );

  /// The app's colours as they are on this card.
  DsColors get colors => DsColors.dark.copyWith(
        brand: glow,
        brandStrong: glow,
        income: good,
        expense: red,
        warning: amber,
        surface: mid,
        surfaceMuted: line,
        border: Colors.white.withValues(alpha: 0.12),
        textPrimary: Colors.white,
        textMuted: softer,
        textFaint: softer,
      );

  /// [child] drawn on this palette: the card's gradient behind it, and the
  /// tiles inside as light glass ([clear]: no glass, for a single card that
  /// fills it).
  Widget wrap(BuildContext context, Widget child, {bool clear = false}) {
    final ThemeData base = Theme.of(context);
    return DecoratedBox(
      decoration: decoration(),
      child: DecoratedBox(
        decoration: light(),
        child: Theme(
          data: base.copyWith(
            colorScheme:
                base.colorScheme.copyWith(brightness: Brightness.dark),
            extensions: <ThemeExtension<dynamic>>[
              colors,
              DsGlass(
                blurSigma: 0,
                fill: Colors.white.withValues(alpha: clear ? 0 : 0.045),
                fillTop: Colors.white.withValues(alpha: clear ? 0 : 0.10),
                fillStrong: mid,
                borderColor:
                    Colors.white.withValues(alpha: clear ? 0 : 0.12),
                hoverBorder: glow.withValues(alpha: 0.4),
                highlight: Colors.white.withValues(alpha: 0.12),
                glow: glow.withValues(alpha: 0.15),
                shadow: const <BoxShadow>[],
                hoverShadow: const <BoxShadow>[],
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

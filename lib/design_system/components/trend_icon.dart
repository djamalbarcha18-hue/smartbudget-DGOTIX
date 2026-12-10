import 'package:flutter/material.dart';

/// A trend arrow (trending up / down / flat) drawn the same way in every
/// language.
///
/// Flutter mirrors these icons in right-to-left languages, so in Arabic or
/// Urdu a falling line points to the lower left and reads as rising next to
/// the left-to-right figures beside it. The arrow follows the number, not
/// the reading direction.
class TrendIcon extends StatelessWidget {
  const TrendIcon(this.icon, {super.key, this.size, this.color});

  final IconData icon;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: Icon(icon, size: size, color: color),
      );
}

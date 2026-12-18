import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:smartbudget/design_system/tokens/ds_colors.dart';

/// Central registry for DGOTIX brand assets.
///
/// The two official SVGs live in `assets/brand/` (byte-identical copies of the
/// repository-root originals — the logos are never redrawn or recolored):
///   • dgotix-logo.svg       → COLORED  → used in LIGHT mode / light surfaces
///   • dgotix-logo-mono.svg  → GRAY     → used in DARK mode / dark surfaces
///
/// Everything references the logo through this class, so swapping files or
/// paths later is a one-line change.
abstract final class BrandAssets {
  static const String _base = 'assets/brand';

  /// Colored logo (DGOTIX blue) — for light backgrounds.
  static const String dgotixColored = '$_base/dgotix-logo.svg';

  /// Monochrome/gray logo — for dark backgrounds.
  static const String dgotixMono = '$_base/dgotix-logo-mono.svg';

  /// The DGOTIX owl dropping a coin into a jar (mascot art, transparent PNG):
  /// the Digital Store's savings cards.
  static const String owlSaver = '$_base/dgotix-owl-saver.png';

  /// The owl holding a coin, giving a thumbs-up (no jar): the mascot on
  /// the store's prints.
  static const String owlHero = '$_base/dgotix-owl-hero.png';

  /// DGO the traveller (hat, backpack, map): SmartTrip.
  static const String owlTravel = '$_base/owl-pose-travel-plain.png';

  /// One of DGO's poses as drawn (hello, happy, cheer, thinking, idea,
  /// thumbsUp, …): see OwlPose.
  static String owlPose(String name) => '$_base/owl-pose-$name-plain.png';

  /// Returns the correct logo for the active brightness so it swaps
  /// automatically on theme change (no reload).
  static String dgotixFor(Brightness brightness) =>
      brightness == Brightness.dark ? dgotixMono : dgotixColored;

  /// The logo's own blue.
  static const Color logoBlue = Color(0xFF1680F7);

  /// Themes that keep the original colored logo (Emerald Night, Royal
  /// Aurora): the blue mark as it is, only its dark letters lightened on a
  /// dark surface ([OnDarkLogoColors]). Other dark themes use the gray logo.
  static bool keepsColoredLogo(DsColors c) =>
      c.brand == DsColors.emerald.brand || c.brand == DsColors.aurora.brand;
}

/// The colored logo on a dark surface: every color of the file kept as is,
/// except its near-black letters, painted [letters] so they stay readable.
/// The SVG file itself is never changed.
class OnDarkLogoColors extends ColorMapper {
  const OnDarkLogoColors(this.letters);

  final Color letters;

  static const Color _dark = Color(0xFF111827);

  @override
  Color substitute(
          String? id, String elementName, String attributeName, Color color) =>
      color.toARGB32() == _dark.toARGB32() ? letters : color;
}

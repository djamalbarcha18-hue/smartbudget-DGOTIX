import 'package:flutter/material.dart';

/// DGOTIX Design System — semantic color tokens.
///
/// Exposed as a [ThemeExtension] so every widget reads colors from the active
/// theme (`Theme.of(context).extension<DsColors>()!`) instead of hardcoding hex
/// values. This keeps the palette swappable from a single place and makes the
/// system reusable across future DGOTIX products.
///
/// Semantic mapping is inherited from the existing SmartBudget identity:
///   income / growth  -> emerald  (#10B981)
///   expense / down   -> red      (#EF4444)
///   saving / accent  -> blue     (#3B82F6) / cyan (#06B6D4)
///   brand primary    -> DGOTIX blue (#1680F7, extracted from the official logo)
@immutable
class DsColors extends ThemeExtension<DsColors> {
  const DsColors({
    required this.brand,
    required this.brandStrong,
    required this.income,
    required this.expense,
    required this.saving,
    required this.net,
    required this.warning,
    required this.bgPage,
    required this.bgElevated,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textMuted,
    required this.textFaint,
    required this.onBrand,
    required this.shadow,
  });

  /// DGOTIX brand blue — used as an accent, sparingly (per brand guidelines).
  final Color brand;
  final Color brandStrong;

  /// Financial semantics (must stay consistent with SmartBudget logic).
  final Color income;
  final Color expense;
  final Color saving;
  final Color net;
  final Color warning;

  /// Surfaces.
  final Color bgPage;
  final Color bgElevated;
  final Color surface;
  final Color surfaceMuted;

  /// Lines.
  final Color border;
  final Color borderStrong;

  /// Text.
  final Color textPrimary;
  final Color textMuted;
  final Color textFaint;

  /// On-brand foreground (text/icon over [brand]).
  final Color onBrand;

  /// Ambient shadow color.
  final Color shadow;

  /// Premium dark experience (primary theme).
  static const DsColors dark = DsColors(
    brand: Color(0xFF1680F7),
    brandStrong: Color(0xFF3B93FF),
    income: Color(0xFF10B981),
    expense: Color(0xFFEF4444),
    saving: Color(0xFF3B82F6),
    net: Color(0xFF06B6D4),
    warning: Color(0xFFF59E0B),
    bgPage: Color(0xFF0B1120),
    bgElevated: Color(0xFF0F172A),
    surface: Color(0xFF1E293B),
    surfaceMuted: Color(0xFF172033),
    border: Color(0x1AFFFFFF), // white @ 10%
    borderStrong: Color(0x33FFFFFF), // white @ 20%
    textPrimary: Color(0xFFF1F5F9),
    textMuted: Color(0xFF94A3B8),
    textFaint: Color(0xFF64748B),
    onBrand: Color(0xFFFFFFFF),
    shadow: Color(0x66000000),
  );

  /// Clean, premium light experience (not a mere inversion of dark).
  static const DsColors light = DsColors(
    brand: Color(0xFF1680F7),
    brandStrong: Color(0xFF0F6FE0),
    income: Color(0xFF059669),
    expense: Color(0xFFDC2626),
    saving: Color(0xFF2563EB),
    net: Color(0xFF0891B2),
    warning: Color(0xFFD97706),
    bgPage: Color(0xFFF4F7FB),
    bgElevated: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEEF2F8),
    border: Color(0x14000000), // black @ ~8%
    borderStrong: Color(0x24000000),
    textPrimary: Color(0xFF0F172A),
    textMuted: Color(0xFF475569),
    textFaint: Color(0xFF94A3B8),
    onBrand: Color(0xFFFFFFFF),
    shadow: Color(0x1A0F172A),
  );

  /// Beige (Pro): a warm, soft light theme that is easier on the eyes
  /// (paper-like background, warm text, slightly quieter accents).
  static const DsColors beige = DsColors(
    brand: Color(0xFF855A24),
    brandStrong: Color(0xFF704A1B),
    income: Color(0xFF1B7347),
    expense: Color(0xFFB23648), // soft pomegranate
    saving: Color(0xFF2F5FB3),
    net: Color(0xFF2B8A9E),
    warning: Color(0xFFB7791F),
    bgPage: Color(0xFFF2EADC),
    bgElevated: Color(0xFFF8F1E4),
    surface: Color(0xFFFFFBF2),
    surfaceMuted: Color(0xFFEADFCB),
    border: Color(0x385A4628), // warm brown @ ~22%
    borderStrong: Color(0x4D5A4628),
    textPrimary: Color(0xFF2A2118),
    textMuted: Color(0xFF5A4D3C),
    textFaint: Color(0xFF948D82),
    onBrand: Color(0xFFFFFFFF),
    shadow: Color(0x14322A1F),
  );

  /// Sage (Pro): a very light grey-green, restful in daylight; the same
  /// quiet accents as beige, a cool teal-blue for the brand.
  static const DsColors sage = DsColors(
    brand: Color(0xFF1F7561),
    brandStrong: Color(0xFF18604F),
    income: Color(0xFF1B7347),
    expense: Color(0xFFB53A51), // soft pomegranate
    saving: Color(0xFF2F6AA8),
    net: Color(0xFF2B7F80),
    warning: Color(0xFFA8741A),
    bgPage: Color(0xFFE7EFE6),
    bgElevated: Color(0xFFF1F7F0),
    surface: Color(0xFFF9FCF8),
    surfaceMuted: Color(0xFFDCE8DA),
    border: Color(0x381E4632), // green @ ~22%
    borderStrong: Color(0x4D1E4632),
    textPrimary: Color(0xFF16231B),
    textMuted: Color(0xFF41544A),
    textFaint: Color(0xFF85928A),
    onBrand: Color(0xFFFFFFFF),
    shadow: Color(0x14223028),
  );

  /// Blush (Pro): a white page with the faintest warm pink, pure white cards,
  /// and the deep berry only on buttons and accents. Expenses stay a true red so they never melt into the pink.
  static const DsColors blush = DsColors(
    brand: Color(0xFF9D174D),
    brandStrong: Color(0xFF831843),
    income: Color(0xFF1B7347),
    expense: Color(0xFFC0262D),
    saving: Color(0xFF2F5FB3),
    net: Color(0xFF2B7F80),
    warning: Color(0xFFA8741A),
    bgPage: Color(0xFFFFF9FB),
    bgElevated: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFFCEEF4),
    border: Color(0x249D174D), // berry @ 14%
    borderStrong: Color(0x4D9D174D),
    textPrimary: Color(0xFF4A0F2A),
    textMuted: Color(0xFF7A3D58),
    textFaint: Color(0xFFA86F89),
    onBrand: Color(0xFFFFFFFF),
    shadow: Color(0x1A831843),
  );

  /// Emerald Night (Pro): a deep emerald page, forest-green cards in two
  /// calm steps, a soft teal accent and a warm champagne for warnings. Income
  /// is a light green apart from the teal; expenses a calm rose red.
  static const DsColors emerald = DsColors(
    brand: Color(0xFF2BC4A3),
    brandStrong: Color(0xFF83D8C1),
    income: Color(0xFF7DDB8E),
    expense: Color(0xFFF7959A),
    saving: Color(0xFF8CB8F0),
    net: Color(0xFF9ED9E6),
    warning: Color(0xFFD6B77A),
    bgPage: Color(0xFF09251F),
    bgElevated: Color(0xFF0C2C25),
    surface: Color(0xFF103D33),
    surfaceMuted: Color(0xFF16483B),
    border: Color(0x2483D8C1), // mint @ 14%
    borderStrong: Color(0x3D83D8C1),
    textPrimary: Color(0xFFF1F7F4),
    textMuted: Color(0xFFA9C9BE),
    textFaint: Color(0xFF6F9387),
    onBrand: Color(0xFF04221C),
    shadow: Color(0x66020F0C), // deep green-black, not pure black
  );

  /// Emerald Night's chart cards: a very light mint card that sits on the
  /// deep emerald page, with dark-green text, so charts read like paper.
  static const DsColors emeraldMint = DsColors(
    brand: Color(0xFF0B7A63),
    brandStrong: Color(0xFF085C4B),
    income: Color(0xFF17703F),
    expense: Color(0xFFB8343A),
    saving: Color(0xFF2F63B8),
    net: Color(0xFF1A6C7C),
    warning: Color(0xFF8A5E0F),
    bgPage: Color(0xFFEAF5F0),
    bgElevated: Color(0xFFF7FCFA),
    surface: Color(0xFFF2FAF6),
    surfaceMuted: Color(0xFFE3F1EA),
    border: Color(0x1F0B3B30), // deep green @ 12%
    borderStrong: Color(0x380B3B30),
    textPrimary: Color(0xFF0B3B30),
    textMuted: Color(0xFF3F6B5F),
    textFaint: Color(0xFF7A9C92),
    onBrand: Color(0xFFFFFFFF),
    shadow: Color(0x4D020F0C),
  );

  /// Where the daily spending heatmap starts (the lightest spending day), or
  /// null to wash the expense colour over the card. Emerald Night starts from
  /// a deep rose, so red never mixes with its green into brown.
  Color? get heatmapBase =>
      brand == emerald.brand ? const Color(0xFF3E262C) : null;

  /// The colour charts draw their own lines and marks in (the expense and
  /// net curves, the net line of the monthly bars). Blush keeps its pink
  /// for backgrounds and buttons only, so its charts use the standard blue.
  /// Emerald Night's mint chart cards draw in a deep champagne gold, apart
  /// from the green of income.
  Color get chartAccent => brand == emeraldMint.brand
      ? const Color(0xFFA9812F)
      : brand == blush.brand
          ? light.brand
          : brand;

  @override
  DsColors copyWith({
    Color? brand,
    Color? brandStrong,
    Color? income,
    Color? expense,
    Color? saving,
    Color? net,
    Color? warning,
    Color? bgPage,
    Color? bgElevated,
    Color? surface,
    Color? surfaceMuted,
    Color? border,
    Color? borderStrong,
    Color? textPrimary,
    Color? textMuted,
    Color? textFaint,
    Color? onBrand,
    Color? shadow,
  }) {
    return DsColors(
      brand: brand ?? this.brand,
      brandStrong: brandStrong ?? this.brandStrong,
      income: income ?? this.income,
      expense: expense ?? this.expense,
      saving: saving ?? this.saving,
      net: net ?? this.net,
      warning: warning ?? this.warning,
      bgPage: bgPage ?? this.bgPage,
      bgElevated: bgElevated ?? this.bgElevated,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      textFaint: textFaint ?? this.textFaint,
      onBrand: onBrand ?? this.onBrand,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  DsColors lerp(covariant DsColors? other, double t) {
    if (other == null) return this;
    return DsColors(
      brand: Color.lerp(brand, other.brand, t)!,
      brandStrong: Color.lerp(brandStrong, other.brandStrong, t)!,
      income: Color.lerp(income, other.income, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      saving: Color.lerp(saving, other.saving, t)!,
      net: Color.lerp(net, other.net, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      bgPage: Color.lerp(bgPage, other.bgPage, t)!,
      bgElevated: Color.lerp(bgElevated, other.bgElevated, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textFaint: Color.lerp(textFaint, other.textFaint, t)!,
      onBrand: Color.lerp(onBrand, other.onBrand, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

/// Ergonomic accessor: `context.dsColors`.
extension DsColorsX on BuildContext {
  DsColors get dsColors => Theme.of(this).extension<DsColors>()!;
}

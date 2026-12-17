import 'package:flutter/material.dart';

import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';

/// Ink for text that may sit straight on the page or inside a card.
///
/// Emerald Night has a dark page under white cards: on the page, text reads
/// in the light DsColors.onPage colours; inside a card, a sheet or a dialog
/// it keeps the theme's dark text. Every other theme gets its usual colours.
extension PageInkX on BuildContext {
  /// Whether this spot is straight on Emerald Night's dark page.
  bool get onDarkPage {
    final DsColors c = dsColors;
    if (!c.darkPage) return false;
    if (findAncestorWidgetOfExactType<GlassCard>() != null) return false;
    return ModalRoute.of(this) is! PopupRoute<dynamic>;
  }

  Color get inkPrimary =>
      onDarkPage ? dsColors.onPage : dsColors.textPrimary;

  Color get inkMuted => onDarkPage ? dsColors.onPageMuted : dsColors.textMuted;

  Color get inkAccent => onDarkPage ? dsColors.onPageAccent : dsColors.brand;
}

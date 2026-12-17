import 'package:flutter/material.dart';

import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/design_system/theme/ds_theme.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';

/// Emerald Night keeps its green for the page only: cards and the top bar
/// are white, with dark-green text. This wraps such a surface in the white
/// card theme when Emerald Night is on, and changes nothing otherwise.
class LightCardTheme extends StatelessWidget {
  const LightCardTheme({super.key, required this.child});

  final Widget child;

  /// Whether the surrounding theme draws its cards white.
  static bool appliesTo(BuildContext context) =>
      Theme.of(context).extension<DsColors>()?.brand ==
      DsColors.emerald.brand;

  @override
  Widget build(BuildContext context) {
    if (!appliesTo(context)) return child;
    const DsColors c = DsColors.emeraldMint;
    return Theme(
      data: DsTheme.emeraldMint(lang: appLangOf(context)),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: c.textPrimary),
        child: IconTheme.merge(
          data: const IconThemeData(color: c.textMuted),
          child: child,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import 'package:smartbudget/design_system/components/press_scale.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';

enum DsButtonVariant { primary, secondary, ghost }

/// Standardized DS button (consistent height, radius, brand fill).
class DsButton extends StatelessWidget {
  const DsButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = DsButtonVariant.primary,
    this.expand = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final DsButtonVariant variant;
  final bool expand;

  /// The action is under way: a small spinner before the label.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;

    final ButtonStyle style = switch (variant) {
      DsButtonVariant.primary => FilledButton.styleFrom(
          backgroundColor: c.brand,
          foregroundColor: c.onBrand,
        ),
      // A hairline edge: on the light theme's pale background the muted
      // fill alone hardly reads as a button.
      DsButtonVariant.secondary => FilledButton.styleFrom(
          backgroundColor: c.surfaceMuted,
          foregroundColor: c.textPrimary,
          side: BorderSide(color: c.border),
        ),
      DsButtonVariant.ghost => FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: c.textPrimary,
          side: BorderSide(color: c.border),
        ),
    }
        .copyWith(
      shape: const WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(borderRadius: DsRadius.brMd),
      ),
      padding: const WidgetStatePropertyAll<EdgeInsets>(
        EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
      textStyle: WidgetStatePropertyAll<TextStyle?>(
        Theme.of(context).textTheme.labelLarge,
      ),
    );

    final Widget filled = FilledButton(
      onPressed: onPressed,
      style: style,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (loading) ...<Widget>[
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 8)
          ] else if (icon != null) ...<Widget>[
            Icon(icon, size: 18),
            const SizedBox(width: 8)
          ],
          // A long label (some languages) wraps instead of overflowing.
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    );

    // A gentle press (it is a wide target, so it barely shrinks); nothing
    // moves when the button is disabled, and the tree stays the same so the
    // button keeps its state while a save is under way.
    final Widget button =
        PressScale(scale: 0.97, enabled: onPressed != null, child: filled);

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

import 'package:flutter/widgets.dart';

import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_glass.dart';

/// "Soft glow": how a selected item looks everywhere in the app — a
/// translucent DGOTIX-blue tint, a fine blue edge and a still, soft glow.
///
/// The glow is a plain static shadow (no blur filter, no loop), so an
/// active item costs nothing once it has settled. Colour is never the only
/// cue: callers also make the active label bold.
abstract final class DsActive {
  /// The look of an item that is [selected]. The inactive look has the same
  /// shape with nothing drawn, so an [AnimatedContainer] can fade between
  /// the two when the selection moves.
  static BoxDecoration decoration(
    BuildContext context, {
    required bool selected,
    required BorderRadius radius,
  }) {
    final DsColors c = context.dsColors;
    final DsGlass g = context.dsGlass;
    if (!selected) {
      return BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: c.brand.withValues(alpha: 0)),
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          colors: <Color>[
            c.brand.withValues(alpha: 0),
            c.brand.withValues(alpha: 0),
          ],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(color: g.glow.withValues(alpha: 0), blurRadius: 16),
        ],
      );
    }
    return BoxDecoration(
      borderRadius: radius,
      border: Border.all(color: c.brand.withValues(alpha: 0.38)),
      gradient: LinearGradient(
        begin: AlignmentDirectional.centerStart,
        end: AlignmentDirectional.centerEnd,
        colors: <Color>[
          c.brand.withValues(alpha: 0.24),
          c.brand.withValues(alpha: 0.06),
        ],
      ),
      boxShadow: <BoxShadow>[BoxShadow(color: g.glow, blurRadius: 16)],
    );
  }
}

/// A top-bar button whose window (panel, sheet, menu) is open: it takes the
/// soft glow — a light blue tint and a fine blue ring drawn over it, and a
/// still blue glow around it — and lets go when the window closes. Both
/// ways fade on the shared timing; nothing moves with "reduce motion" on.
///
/// The ring is a foreground layer, so buttons that paint their own fill
/// (the period and currency chips) need no change inside.
class DsActiveRing extends StatelessWidget {
  const DsActiveRing({
    super.key,
    required this.active,
    required this.child,
    this.radius = const BorderRadius.all(Radius.circular(12)),
  });

  final bool active;
  final BorderRadius radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final DsGlass g = context.dsGlass;
    final bool still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedContainer(
      duration: still ? Duration.zero : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: active ? g.glow : g.glow.withValues(alpha: 0),
            blurRadius: 14,
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        color: c.brand.withValues(alpha: active ? 0.14 : 0),
        border: Border.all(
          color: c.brand.withValues(alpha: active ? 0.55 : 0),
          width: 1.2,
        ),
      ),
      child: child,
    );
  }
}

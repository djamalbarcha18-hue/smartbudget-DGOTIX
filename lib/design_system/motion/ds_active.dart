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

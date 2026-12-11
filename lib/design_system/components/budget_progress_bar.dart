import 'package:flutter/material.dart';

import 'package:smartbudget/core/budget/budget_alert.dart';
import 'package:smartbudget/design_system/motion/ds_motion.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';

/// A rounded "spent of budget" bar whose colour follows [BudgetAlert]:
/// green, then orange from 70%, red from 90%, dark red from 96% and deep red
/// only once the budget is actually exceeded.
///
/// The fill never passes the end of its track (an overspent budget is a full
/// deep-red bar). Fill and colour both ease over [duration], once, with the
/// app's calm curve; nothing loops or pulses, and with "reduce motion" on
/// they simply change.
class BudgetProgressBar extends StatelessWidget {
  const BudgetProgressBar({
    super.key,
    required this.spent,
    required this.budget,
    this.fill,
    this.minHeight = 6,
    this.duration = budgetBarDuration,
  });

  /// Actual spending and the allocated budget, in the same unit (minor
  /// units as stored). Nulls, zero or negative values are handled safely.
  final num? spent;
  final num? budget;

  /// How much of the track to fill, when the bar is drawn on another scale
  /// than the budget (a planned-vs-actual pair sharing one scale). Defaults
  /// to [BudgetAlert.fill]. Always capped to 0..1.
  final double? fill;

  final double minHeight;
  final Duration duration;

  /// Fill and colour changes: short and calm.
  static const Duration budgetBarDuration = Duration(milliseconds: 280);

  @override
  Widget build(BuildContext context) {
    final Color track = context.dsColors.surfaceMuted;
    final Color target = BudgetAlert.color(spent, budget);
    final double raw = fill ?? BudgetAlert.fill(spent, budget);
    final double value = raw.isNaN ? 0 : raw.clamp(0.0, 1.0).toDouble();

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: TweenAnimationBuilder<Color?>(
        // Crossing a threshold blends into the new colour instead of
        // snapping; the first build starts on the right colour.
        tween: ColorTween(end: target),
        duration: DsMotion.of(context, duration),
        curve: DsMotion.ease,
        builder: (BuildContext context, Color? color, _) => DsEased(
          // Fills smoothly to where it stands (once on screen, then from
          // the last value); the bar always ends on the real figure.
          value: value,
          duration: duration,
          builder: (_, double v) => LinearProgressIndicator(
            value: v,
            minHeight: minHeight,
            backgroundColor: track,
            valueColor: AlwaysStoppedAnimation<Color>(color ?? target),
          ),
        ),
      ),
    );
  }
}

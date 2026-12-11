import 'package:flutter/material.dart';

import 'package:smartbudget/core/budget/budget_alert.dart';
import 'package:smartbudget/design_system/motion/ds_motion.dart';
import 'package:smartbudget/design_system/tokens/ds_budget_alert.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';

/// A rounded "spent of budget" bar whose colour follows [BudgetAlert]: green,
/// amber from 70%, red from 90%, a deeper red only once the budget is
/// actually exceeded (colours from the active theme).
///
/// - The fill never passes the end of its track. Over budget the bar is full
///   and a thin notch marks where the budget ended, so 110% and 300% don't
///   look the same.
/// - [pace] (0..1) adds a small "today" mark: a bar past it is spending
///   faster than the period is passing. Only for steady day-to-day spending;
///   hidden once over budget, where it no longer says anything.
/// - Fill and colour ease over [duration], once; nothing loops or pulses,
///   and with "reduce motion" on they simply change.
class BudgetProgressBar extends StatelessWidget {
  const BudgetProgressBar({
    super.key,
    required this.spent,
    required this.budget,
    this.fill,
    this.pace,
    this.minHeight = 6,
    this.duration = budgetBarDuration,
  });

  /// Actual spending and the allocated budget, in the same unit (minor
  /// units as stored). Nulls, zero or negative values are handled safely.
  final num? spent;
  final num? budget;

  /// How much of the track to fill, when the bar is drawn on another scale
  /// than the budget (a planned-vs-actual pair sharing one scale). Defaults
  /// to [BudgetAlert.fill]. Always capped to 0..1. No budget notch then: the
  /// planned bar beside it already shows the budget.
  final double? fill;

  /// How much of the period has passed (0..1), for the "today" mark.
  final double? pace;

  final double minHeight;
  final Duration duration;

  /// Fill and colour changes: short and calm.
  static const Duration budgetBarDuration = Duration(milliseconds: 280);

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final BudgetAlertLevel level = BudgetAlert.of(spent, budget);
    final Color target = c.budgetAlert(level);
    final double raw = fill ?? BudgetAlert.fill(spent, budget);
    final double value = raw.isNaN ? 0 : raw.clamp(0.0, 1.0).toDouble();
    final double? limit = fill == null ? BudgetAlert.limitMark(spent, budget) : null;
    final double? today = (level != BudgetAlertLevel.exceeded &&
            pace != null &&
            pace! > 0 &&
            pace! < 1)
        ? pace
        : null;
    final int? pct = BudgetAlert.percent(spent, budget);

    final Widget bar = ClipRRect(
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
            backgroundColor: c.surfaceMuted,
            valueColor: AlwaysStoppedAnimation<Color>(color ?? target),
            // Flutter only accepts 0–100% here; how far over a budget went
            // is in the text beside the bar ("+35%", "over by …").
            semanticsValue: pct == null ? null : '${pct.clamp(0, 100)}%',
          ),
        ),
      ),
    );

    if (limit == null && today == null) return bar;

    // Marks sit on top without changing the bar's height (no layout shift
    // when they appear), and follow the reading direction like the fill.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final double w = box.maxWidth.isFinite ? box.maxWidth : 0;
        double at(double f) => (w * f - 1).clamp(0.0, w > 2 ? w - 2 : 0.0);
        return Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            bar,
            if (limit != null && limit > 0)
              PositionedDirectional(
                start: at(limit),
                top: 0,
                bottom: 0,
                width: 2,
                // A notch cut in the card's own colour: where the budget ended.
                child: ColoredBox(color: c.bgElevated.withValues(alpha: 0.9)),
              ),
            if (today != null)
              PositionedDirectional(
                start: at(today),
                top: -3,
                bottom: -3,
                width: 2,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.textPrimary.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

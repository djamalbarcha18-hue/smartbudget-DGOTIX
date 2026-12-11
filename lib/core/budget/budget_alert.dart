import 'dart:ui' show Color;

/// How far spending has gone into an allocated budget.
///
/// The one place the alert thresholds live: every budget bar in the app
/// (monthly category budgets, the dashboard budget card, seasonal budgets,
/// trip budgets) asks [BudgetAlert] for its level and colour, so a bar at
/// 92% looks the same on every screen.
///
/// | Spent of budget  | Level         | Colour   |
/// |------------------|---------------|----------|
/// | 0% – 69.99%      | [normal]      | #10B981  |
/// | 70% – 89.99%     | [approaching] | #F59E0B  |
/// | 90% – 95.99%     | [warning]     | #EF4444  |
/// | 96% – 100%       | [critical]    | #B91C1C  |
/// | above 100%       | [exceeded]    | #7F1D1D  |
enum BudgetAlertLevel {
  normal(Color(0xFF10B981)),
  approaching(Color(0xFFF59E0B)),
  warning(Color(0xFFEF4444)),
  critical(Color(0xFFB91C1C)),
  exceeded(Color(0xFF7F1D1D));

  const BudgetAlertLevel(this.color);

  /// The bar colour for this level (the same in every theme).
  final Color color;
}

/// Resolves a budget's alert level and bar fill from spent and allocated
/// amounts. Pure and allocation-free: safe to call in any `build`.
abstract final class BudgetAlert {
  /// Lower bounds, in percent, of each level after [BudgetAlertLevel.normal].
  static const int approachingPct = 70;
  static const int warningPct = 90;
  static const int criticalPct = 96;

  /// The level for [spent] of [budget].
  ///
  /// Whole numbers (minor units, as the app stores money) are compared
  /// exactly, so 7 000 of 10 000 is orange and never "69.99999…%" green.
  /// No budget (null, zero, negative, NaN or infinite) means nothing to warn
  /// about: [BudgetAlertLevel.normal]. Negative or missing spending counts
  /// as nothing spent.
  static BudgetAlertLevel of(num? spent, num? budget) {
    if (budget == null || !budget.isFinite || budget <= 0) {
      return BudgetAlertLevel.normal;
    }
    if (spent == null || spent.isNaN || spent <= 0) {
      return BudgetAlertLevel.normal;
    }
    if (spent.isInfinite) return BudgetAlertLevel.exceeded;
    if (spent is int && budget is int) {
      if (spent > budget) return BudgetAlertLevel.exceeded;
      final int s = spent * 100;
      if (s >= budget * criticalPct) return BudgetAlertLevel.critical;
      if (s >= budget * warningPct) return BudgetAlertLevel.warning;
      if (s >= budget * approachingPct) return BudgetAlertLevel.approaching;
      return BudgetAlertLevel.normal;
    }
    return ofPercent(spent / budget * 100);
  }

  /// The level for a share already in percent (92.5 = 92.5%).
  ///
  /// Rounded to a millionth of a percent first, so floating-point noise
  /// (0.7 * 100 = 70.00000000000001, or 69.99999999999999) never moves a
  /// value across a threshold. Null, NaN or negative: normal.
  static BudgetAlertLevel ofPercent(double? percent) {
    if (percent == null || percent.isNaN || percent <= 0) {
      return BudgetAlertLevel.normal;
    }
    if (percent.isInfinite) return BudgetAlertLevel.exceeded;
    final double p = (percent * 1e6).roundToDouble() / 1e6;
    if (p > 100) return BudgetAlertLevel.exceeded;
    if (p >= criticalPct) return BudgetAlertLevel.critical;
    if (p >= warningPct) return BudgetAlertLevel.warning;
    if (p >= approachingPct) return BudgetAlertLevel.approaching;
    return BudgetAlertLevel.normal;
  }

  /// The bar colour for [spent] of [budget].
  static Color color(num? spent, num? budget) => of(spent, budget).color;

  /// How much of the bar to fill, 0..1: the real share, capped at a full
  /// bar (an overspent budget stays full and turns deep red instead of
  /// spilling out of its track). Empty when there is no valid budget.
  static double fill(num? spent, num? budget) {
    if (budget == null || !budget.isFinite || budget <= 0) return 0;
    if (spent == null || spent.isNaN || spent <= 0) return 0;
    if (spent >= budget) return 1;
    return (spent / budget).clamp(0.0, 1.0).toDouble();
  }
}

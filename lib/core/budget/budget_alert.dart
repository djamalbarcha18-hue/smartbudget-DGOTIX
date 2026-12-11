/// How far spending has gone into an allocated budget.
///
/// The one place the alert thresholds live. Every budget bar in the app
/// (monthly category budgets, the dashboard budget card, seasonal budgets,
/// trip budgets) and the budget notifications in the bell read their level
/// from [BudgetAlert], so a bar and an alert can never disagree.
///
/// | Spent of budget | Level         | Meaning                    |
/// |-----------------|---------------|----------------------------|
/// | 0% – 69.99%     | [normal]      | on track                   |
/// | 70% – 89.99%    | [approaching] | early, gentle heads-up     |
/// | 90% – 100%      | [warning]     | the limit is close         |
/// | above 100%      | [exceeded]    | actually over the budget   |
///
/// Colours come from the active theme (see `DsBudgetAlertColors`), so the
/// levels read the same in every theme while matching its palette.
enum BudgetAlertLevel { normal, approaching, warning, exceeded }

/// Resolves a budget's alert level and bar fill from spent and allocated
/// amounts. Pure and allocation-free: safe to call in any `build`.
abstract final class BudgetAlert {
  /// Lower bounds, in percent, of [BudgetAlertLevel.approaching] and
  /// [BudgetAlertLevel.warning]. Above 100% is [BudgetAlertLevel.exceeded].
  static const int approachingPct = 70;
  static const int warningPct = 90;

  /// The level for [spent] of [budget].
  ///
  /// Whole numbers (minor units, as the app stores money) are compared
  /// exactly, so 7 000 of 10 000 is "approaching" and never 69.99999…%.
  /// No budget (null, zero, negative, NaN or infinite) means nothing to warn
  /// about: [BudgetAlertLevel.normal]. Negative or missing spending counts
  /// as nothing spent.
  static BudgetAlertLevel of(num? spent, num? budget) {
    if (!_validBudget(budget)) return BudgetAlertLevel.normal;
    if (spent == null || spent.isNaN || spent <= 0) {
      return BudgetAlertLevel.normal;
    }
    if (spent.isInfinite) return BudgetAlertLevel.exceeded;
    if (spent is int && budget is int) {
      if (spent > budget) return BudgetAlertLevel.exceeded;
      final int s = spent * 100;
      if (s >= budget * warningPct) return BudgetAlertLevel.warning;
      if (s >= budget * approachingPct) return BudgetAlertLevel.approaching;
      return BudgetAlertLevel.normal;
    }
    return ofPercent(spent / budget! * 100);
  }

  /// The level for a share already in percent (92.5 = 92.5%).
  ///
  /// Rounded to a millionth of a percent first, so floating-point noise
  /// (0.7 * 100 = 70.00000000000001, 0.1 + 0.2 of 0.3) never moves a value
  /// across a threshold. Null, NaN or negative: normal.
  static BudgetAlertLevel ofPercent(double? percent) {
    if (percent == null || percent.isNaN || percent <= 0) {
      return BudgetAlertLevel.normal;
    }
    if (percent.isInfinite) return BudgetAlertLevel.exceeded;
    final double p = (percent * 1e6).roundToDouble() / 1e6;
    if (p > 100) return BudgetAlertLevel.exceeded;
    if (p >= warningPct) return BudgetAlertLevel.warning;
    if (p >= approachingPct) return BudgetAlertLevel.approaching;
    return BudgetAlertLevel.normal;
  }

  /// How much of the bar to fill, 0..1: the real share, capped at a full
  /// bar (an overspent budget stays full instead of spilling out of its
  /// track). Empty when there is no valid budget.
  static double fill(num? spent, num? budget) {
    if (!_validBudget(budget)) return 0;
    if (spent == null || spent.isNaN || spent <= 0) return 0;
    final num b = budget!;
    if (spent >= b) return 1;
    return (spent / b).clamp(0.0, 1.0).toDouble();
  }

  /// The share of spending that was inside the budget, 0..1, when the
  /// budget is exceeded (where the budget line sits on a full bar); null
  /// otherwise. 150 of 100 → 0.667.
  static double? limitMark(num? spent, num? budget) {
    if (of(spent, budget) != BudgetAlertLevel.exceeded) return null;
    if (spent!.isInfinite) return 0;
    return (budget! / spent).clamp(0.0, 1.0).toDouble();
  }

  /// By how much the budget is exceeded, in whole percent (at least 1), or
  /// null when it is not. 135 of 100 → 35; 100.2 of 100 → 1.
  static int? overPercent(num? spent, num? budget) {
    if (of(spent, budget) != BudgetAlertLevel.exceeded) return null;
    if (spent!.isInfinite) return null;
    final num b = budget!;
    final int p = ((spent - b) * 100 / b).round();
    return p < 1 ? 1 : p;
  }

  /// The share spent, in whole percent, for screen readers ("92%"); null
  /// without a valid budget.
  static int? percent(num? spent, num? budget) {
    if (!_validBudget(budget) || spent == null || !spent.isFinite) return null;
    final num s = spent < 0 ? 0 : spent;
    return (s * 100 / budget!).round();
  }

  static bool _validBudget(num? budget) =>
      budget != null && budget.isFinite && budget > 0;
}

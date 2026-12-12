import 'package:smartbudget/core/budget/budget_alert.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/goals/domain/goal_calculator.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';

/// How urgent an alert is (drives color + ordering).
enum AlertSeverity { high, medium, info, success }

/// The kind of alert — the UI turns this into localized title/description.
enum AlertKind {
  budgetOver,
  budgetNear,
  netNegative,
  savingsLow,
  goalOverdue,
  goalUrgent,

  /// A goal's monthly saving day has come (the user turned the reminder on).
  goalSaving,

  /// A recurring transaction falls due within the next few days.
  recurringUpcoming,

  /// A variable-amount recurring item (a bonus…) fell due and waits for the
  /// real amount.
  recurringConfirm,

  /// It's time to download a backup file.
  backupDue,

  // ---- Smart alerts (yearly subscribers) ----

  /// At the current pace a category will end the month over budget.
  budgetForecast,

  /// A single expense far above what the user usually spends in its category.
  unusualExpense,

  /// A category's spending this month is well above its recent monthly norm.
  categorySpike,

  /// Summary of the last completed week.
  weeklyDigest,

  /// Summary of the month that just ended.
  monthlyDigest,

  // ---- Planning ----

  /// A planned season (Ramadan, Eid…) is near and not fully funded yet.
  seasonApproaching,

  /// A daret (rotating savings) contribution is due soon.
  daretPayment,

  /// It's the user's turn to collect the daret pot soon.
  daretPayout,

  /// A metal's price per gram reached the level the user asked to hear of.
  metalPrice,

  // ---- Subscriptions (free on every plan) ----

  /// A subscription renews (and is charged) soon: keep or cancel.
  subscriptionRenewal,

  /// A free trial ends soon, then the first charge.
  subscriptionTrialEnd,

  /// A plan renewed by hand (a prepaid phone plan) runs out soon.
  subscriptionEnds,

  // ---- SmartTrip ----

  /// A trip has just started: log expenses as you go.
  tripStarted,

  /// Today's spending on a trip went past today's share of its budget.
  tripDayOver,

  /// A trip is over: its summary is ready to complete and share.
  tripEnded,

  // ---- Debts and zakat (dates the user set) ----

  /// A debt's due date is within the next few days.
  debtDue,

  /// A debt's due date has passed and it is not fully paid.
  debtOverdue,

  /// The zakat year (hawl) ends soon, or has just ended (Islamic features on).
  zakatHawl,

  /// A goal reached half way or its target (good news, for two weeks).
  goalMilestone,
}

/// A derived, data-backed alert. Never fabricated: every instance comes from a
/// real threshold crossing computed by [AlertEngine].
class AppAlert {
  const AppAlert({
    required this.kind,
    required this.severity,
    required this.subject,
    required this.amount,
    required this.route,
    this.focusKey = '',
    this.date,
    this.compareAmount,
    this.ratio,
  });

  final AlertKind kind;
  final AlertSeverity severity;

  /// Category or goal name the alert is about ('' when not applicable).
  final String subject;

  /// Context amount (overspend, remaining, required monthly, …).
  final Money amount;

  /// Where the alert's action navigates.
  final String route;

  /// Stable key of the element to highlight on the destination page — the
  /// category for budget alerts, the goal id for goal alerts ('' otherwise).
  final String focusKey;

  /// The date the alert is about (e.g. a recurring item's due date).
  final DateTime? date;

  /// A reference amount to compare against (the usual amount, the previous
  /// week's spending, the month's income), when the alert has one.
  final Money? compareAmount;

  /// A ratio the alert reports (e.g. the month's savings rate), when any.
  final double? ratio;
}

/// Pure alert engine — turns real aggregates into alerts. No Flutter, no l10n,
/// fully unit-testable. Emits an alert ONLY when a real threshold is crossed.
abstract final class AlertEngine {
  static const double _savingsFloor = 0.10; // 10%

  static List<AppAlert> build({
    required Map<String, int> plannedByCategory, // minor units
    required Map<String, int> actualByCategory, // minor units
    required List<Goal> goals,
    required FinanceSummary yearSummary,
    required String currency,
    DateTime? now,
  }) {
    final List<AppAlert> out = <AppAlert>[];

    // --- Budget thresholds (selected month) ---
    plannedByCategory.forEach((String cat, int planned) {
      if (planned <= 0) return;
      final int actual = actualByCategory[cat] ?? 0;
      // Same levels as the budget bars (one source: BudgetAlert), so the
      // bell and the bar never disagree: red bar ⇔ "almost reached",
      // over-budget bar ⇔ "budget exceeded".
      final BudgetAlertLevel level = BudgetAlert.of(actual, planned);
      if (level == BudgetAlertLevel.exceeded) {
        out.add(AppAlert(
          kind: AlertKind.budgetOver,
          severity: AlertSeverity.high,
          subject: cat,
          amount: Money(actual - planned, currency),
          route: '/budget',
          focusKey: cat,
        ));
      } else if (level == BudgetAlertLevel.warning) {
        out.add(AppAlert(
          kind: AlertKind.budgetNear,
          severity: AlertSeverity.medium,
          subject: cat,
          amount: Money(planned - actual, currency),
          route: '/budget',
          focusKey: cat,
        ));
      }
    });

    // --- Cash-flow / savings (only when there is data) ---
    if (yearSummary.count > 0 && yearSummary.income.minorUnits > 0) {
      if (yearSummary.net.minorUnits < 0) {
        out.add(AppAlert(
          kind: AlertKind.netNegative,
          severity: AlertSeverity.high,
          subject: '',
          amount: Money(-yearSummary.net.minorUnits, currency),
          route: '/reports',
        ));
      } else if (yearSummary.savingsRate < _savingsFloor) {
        out.add(AppAlert(
          kind: AlertKind.savingsLow,
          severity: AlertSeverity.medium,
          subject: '',
          amount: Money.zero(currency),
          route: '/health',
        ));
      }
    }

    // --- Goals behind schedule ---
    for (final Goal g in goals) {
      if (g.deadline == null || GoalCalculator.progress(g) >= 1) continue;
      final bool reminded = g.monthlySave != null;
      final int? months = GoalCalculator.monthsRemaining(g, now: now);
      if (months == 0) {
        out.add(AppAlert(
          kind: AlertKind.goalOverdue,
          severity: AlertSeverity.high,
          subject: g.name,
          amount: GoalCalculator.monthlyInstallment(g, now: now),
          route: '/goals',
          focusKey: g.id,
        ));
      } else if (months != null && months <= 6 && !reminded) {
        // With the monthly saving reminder on, that reminder already asks
        // for the month's amount: no second nudge for the same goal.
        out.add(AppAlert(
          kind: AlertKind.goalUrgent,
          severity: AlertSeverity.medium,
          subject: g.name,
          amount: GoalCalculator.monthlyInstallment(g, now: now),
          route: '/goals',
          focusKey: g.id,
        ));
      }
    }

    out.sort((AppAlert a, AppAlert b) =>
        a.severity.index.compareTo(b.severity.index));
    return out;
  }
}

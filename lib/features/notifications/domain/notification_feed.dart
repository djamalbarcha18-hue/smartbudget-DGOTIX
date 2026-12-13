import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/debts/domain/debt.dart';
import 'package:smartbudget/features/debts/domain/debt_calculator.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/goals/domain/monthly_save.dart';
import 'package:smartbudget/features/recurring/domain/recurrence_engine.dart';
import 'package:smartbudget/features/recurring/domain/recurring_rule.dart';
import 'package:smartbudget/features/zakat/domain/hawl.dart';

/// One entry in the notifications bell: an alert plus the stable id used to
/// remember whether the user has already seen it.
class FeedItem {
  const FeedItem({required this.id, required this.alert});
  final String id;
  final AppAlert alert;
}

/// Pure logic behind the notifications bell (no Flutter, no IO).
///
/// Notifications "renew": each id carries the period it belongs to, so a
/// situation that still holds next month (an over-budget category, an urgent
/// goal) notifies again, and every recurring occurrence is its own
/// notification. Seen ids are kept only while their alert is still active, so
/// a problem that goes away and later comes back is new again.
abstract final class NotificationFeed {
  /// How far ahead recurring items are announced.
  static const int upcomingDays = 3;

  static String _two(int v) => v.toString().padLeft(2, '0');

  static String periodKey(DateTime now) => '${now.year}-${_two(now.month)}';

  static String _dayKey(DateTime d) =>
      '${d.year}${_two(d.month)}${_two(d.day)}';

  /// Stable id of [a] as seen at [now].
  static String idFor(AppAlert a, DateTime now) {
    switch (a.kind) {
      case AlertKind.recurringUpcoming:
      case AlertKind.recurringConfirm:
        final DateTime d = a.date ?? now;
        return '${a.kind.name}:${a.focusKey}@${_dayKey(d)}';
      case AlertKind.backupDue:
        return 'backupDue@${periodKey(now)}';
      case AlertKind.metalPrice:
        return 'metalPrice:${a.focusKey}';
      case AlertKind.unusualExpense:
        return 'unusualExpense:${a.focusKey}';
      case AlertKind.weeklyDigest:
        return 'weeklyDigest@${_dayKey(a.date ?? now)}';
      case AlertKind.monthlyDigest:
        return 'monthlyDigest@${periodKey(a.date ?? now)}';
      case AlertKind.seasonApproaching:
        return 'seasonApproaching:${a.focusKey}@${periodKey(now)}';
      case AlertKind.daretPayment:
      case AlertKind.daretPayout:
      case AlertKind.subscriptionRenewal:
      case AlertKind.subscriptionTrialEnd:
      case AlertKind.subscriptionEnds:
      case AlertKind.tripStarted:
      case AlertKind.tripDayOver:
      case AlertKind.tripEnded:
      case AlertKind.debtDue:
      case AlertKind.zakatHawl:
        return '${a.kind.name}:${a.focusKey}@${_dayKey(a.date ?? now)}';
      case AlertKind.goalMilestone:
        // Once per goal and milestone.
        return 'goalMilestone:${a.focusKey}';
      case AlertKind.debtOverdue:
        // Again each month while it stays unpaid.
        return 'debtOverdue:${a.focusKey}@${periodKey(now)}';
      case AlertKind.budgetForecast:
      case AlertKind.categorySpike:
      case AlertKind.budgetOver:
      case AlertKind.budgetNear:
      case AlertKind.netNegative:
      case AlertKind.savingsLow:
      case AlertKind.goalOverdue:
      case AlertKind.goalUrgent:
      case AlertKind.goalSaving:
        final String subject = a.focusKey.isNotEmpty ? a.focusKey : a.subject;
        return '${a.kind.name}:$subject@${periodKey(now)}';
    }
  }

  /// How far ahead a debt's due date is announced.
  static const int debtDays = 7;

  /// Unpaid debts due within [debtDays] days (today included), and those
  /// past their due date. Only debts with a due date the user set.
  static List<AppAlert> debts(List<Debt> debts, DateTime now) {
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime limit =
        DateTime(today.year, today.month, today.day + debtDays);
    final List<AppAlert> out = <AppAlert>[];
    for (final Debt d in debts) {
      final DateTime? due = d.dueDate;
      if (due == null) continue;
      final Money left = DebtCalculator.remaining(d);
      if (left.minorUnits <= 0) continue;
      final DateTime day = DateTime(due.year, due.month, due.day);
      if (day.isBefore(today)) {
        out.add(AppAlert(
          kind: AlertKind.debtOverdue,
          severity: AlertSeverity.high,
          subject: d.party,
          amount: left,
          route: '/debts',
          focusKey: d.id,
          date: day,
        ));
      } else if (!day.isAfter(limit)) {
        out.add(AppAlert(
          kind: AlertKind.debtDue,
          severity: AlertSeverity.medium,
          subject: d.party,
          amount: left,
          route: '/debts',
          focusKey: d.id,
          date: day,
        ));
      }
    }
    return out;
  }

  /// How far ahead the end of the zakat year is announced, and how long the
  /// notice stays once it has come.
  static const int hawlDaysBefore = 10;
  static const int hawlDaysAfter = 7;

  /// The end of the zakat year (hawl) from the start date the user set:
  /// from [hawlDaysBefore] days ahead until [hawlDaysAfter] days after it.
  /// [due] is the zakat owed, when it is (null otherwise).
  static AppAlert? zakatHawl(DateTime? hawlStart, DateTime now,
      {required String currency, Money? due}) {
    if (hawlStart == null) return null;
    final HawlStatus h = HawlStatus.compute(hawlStart, now);
    final DateTime today = DateTime(now.year, now.month, now.day);
    final int days = h.due.difference(today).inDays;
    if (days > hawlDaysBefore || days < -hawlDaysAfter) return null;
    return AppAlert(
      kind: AlertKind.zakatHawl,
      severity: AlertSeverity.medium,
      subject: '',
      amount: due ?? Money.zero(currency),
      route: '/zakat',
      focusKey: 'hawl',
      date: h.due,
    );
  }

  /// Active recurring rules whose next unposted occurrence falls after today
  /// and within [upcomingDays] days.
  static List<AppAlert> upcomingRecurring(
    List<RecurringRule> rules,
    DateTime now,
  ) {
    final DateTime today = RecurrenceEngine.dateOnly(now);
    final DateTime limit =
        DateTime(today.year, today.month, today.day + upcomingDays);
    final List<AppAlert> out = <AppAlert>[];
    for (final RecurringRule r in rules) {
      if (!r.active) continue;
      final DateTime last = RecurrenceEngine.dateOnly(r.lastPosted);
      // A variable amount still waiting is announced by [awaitingAmount].
      if (r.variableAmount &&
          !RecurrenceEngine.nextOccurrence(r).isAfter(today)) {
        continue;
      }
      final DateTime next =
          RecurrenceEngine.nextAfter(r, last.isAfter(today) ? last : today);
      if (next.isAfter(limit)) continue;
      out.add(AppAlert(
        kind: AlertKind.recurringUpcoming,
        severity: AlertSeverity.info,
        subject: r.description.isEmpty ? r.category : r.description,
        amount: r.amount,
        route: '/recurring',
        focusKey: r.id,
        date: next,
      ));
    }
    out.sort((AppAlert a, AppAlert b) => a.date!.compareTo(b.date!));
    return out;
  }

  /// Variable-amount occurrences (a bonus, a commission…) that fell due and
  /// wait for the real amount.
  static List<AppAlert> awaitingAmount(
    List<RecurringRule> rules,
    DateTime now,
  ) =>
      <AppAlert>[
        for (final PendingOccurrence p
            in RecurrenceEngine.awaitingAmount(rules, now))
          AppAlert(
            kind: AlertKind.recurringConfirm,
            severity: AlertSeverity.medium,
            subject: p.rule.description.isEmpty
                ? p.rule.category
                : p.rule.description,
            amount: p.rule.amount,
            route: '/recurring',
            focusKey: p.rule.id,
            date: p.date,
          ),
      ];

  /// This month's goal savings to put aside, as ONE notice: the goals'
  /// names together and their total (in the first goal's currency). Its id
  /// names the goals, so a goal that falls due later in the month is a new
  /// notice.
  static List<AppAlert> goalSavings(List<Goal> goals, DateTime now) {
    final List<Goal> due = MonthlySaving.due(goals, now);
    if (due.isEmpty) return const <AppAlert>[];
    final String currency = due.first.target.currencyCode;
    int total = 0;
    for (final Goal g in due) {
      final Money? m = MonthlySaving.amountFor(g, now: now);
      if (m != null && m.currencyCode == currency) total += m.minorUnits;
    }
    return <AppAlert>[
      AppAlert(
        kind: AlertKind.goalSaving,
        severity: AlertSeverity.info,
        subject: due.map((Goal g) => g.name).join(' · '),
        amount: Money(total, currency),
        route: '/goals',
        focusKey: (due.map((Goal g) => g.id).toList()..sort()).join(','),
      ),
    ];
  }

  /// The backup reminder as a notification.
  static AppAlert backupAlert(String currency) => AppAlert(
        kind: AlertKind.backupDue,
        severity: AlertSeverity.info,
        subject: '',
        amount: Money.zero(currency),
        route: '/settings/data',
      );

  /// Merges every source into one list, most urgent first, without
  /// duplicate ids.
  static List<FeedItem> build({
    required List<AppAlert> finance,
    required List<AppAlert> upcoming,
    required bool backupDue,
    required String currency,
    required DateTime now,
    List<AppAlert> smart = const <AppAlert>[],
    List<AppAlert> planning = const <AppAlert>[],
  }) {
    final List<AppAlert> all = <AppAlert>[
      ...finance,
      ...smart,
      ...upcoming,
      ...planning,
      if (backupDue) backupAlert(currency),
    ];
    final Set<String> ids = <String>{};
    final List<FeedItem> out = <FeedItem>[];
    for (final AppAlert a in all) {
      final String id = idFor(a, now);
      if (ids.add(id)) out.add(FeedItem(id: id, alert: a));
    }
    // Stable sort by severity (keeps each source's own order within a level).
    final List<FeedItem> sorted = <FeedItem>[
      for (final AlertSeverity s in AlertSeverity.values)
        ...out.where((FeedItem f) => f.alert.severity == s),
    ];
    return sorted;
  }

  /// Ids in [items] the user hasn't seen yet.
  static Set<String> unread(List<FeedItem> items, Set<String> seen) => <String>{
        for (final FeedItem f in items)
          if (!seen.contains(f.id)) f.id,
      };
}

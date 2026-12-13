import 'package:smartbudget/features/recurring/domain/recurrence_engine.dart';
import 'package:smartbudget/features/recurring/domain/recurring_rule.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

/// Where "safe to spend today" comes from.
enum SafeSource {
  /// The month's budgets (only the categories that have one).
  budget,

  /// The month's income, for someone without a budget.
  income,
}

/// What can be spent today without spoiling the month (pure, minor units,
/// one currency; no Flutter, no IO).
///
/// The month's pool, as it stood this morning, is shared over the days left
/// (today included), and today's spending comes off today's share only: the
/// day starts at its share and goes down with each entry, and tomorrow the
/// rest is shared again. Bills still to come this month (recurring expenses
/// not posted yet) are set aside first; recurring income still to come is
/// added, but only fixed amounts on a date after today, never a variable or
/// late one (money that has not arrived is not counted on).
class SafeToSpend {
  const SafeToSpend({
    required this.source,
    required this.today,
    required this.perDay,
    required this.spentToday,
    required this.left,
    required this.billsAhead,
    required this.incomeAhead,
  });

  final SafeSource source;

  /// Still free to spend today (never negative).
  final int today;

  /// Today's share, as the day began.
  final int perDay;
  final int spentToday;

  /// What is left of the month after today's spending (negative = over).
  final int left;
  final int billsAhead;
  final int incomeAhead;

  /// Over the month's pool by this much (0 when not).
  int get over => left < 0 ? -left : 0;

  /// [pool] is what the month had for the rest of it this morning: the
  /// budget minus what was spent before today, or the income so far minus
  /// the expenses before today.
  static SafeToSpend of({
    required SafeSource source,
    required int pool,
    required int spentToday,
    required int daysLeft,
    int billsAhead = 0,
    int incomeAhead = 0,
  }) {
    final int start = pool - billsAhead + incomeAhead;
    final int perDay = start > 0 ? start ~/ (daysLeft < 1 ? 1 : daysLeft) : 0;
    final int today = perDay - spentToday;
    return SafeToSpend(
      source: source,
      today: today > 0 ? today : 0,
      perDay: perDay,
      spentToday: spentToday,
      left: start - spentToday,
      billsAhead: billsAhead,
      incomeAhead: incomeAhead,
    );
  }

  /// Recurring amounts of [type] still to come this month, in [currency]:
  /// for expenses every occurrence not posted yet (a variable bill waiting
  /// for its amount included), for income only fixed amounts dated after
  /// today. [include] narrows the categories (the budgeted ones).
  static int recurringAhead(
    List<RecurringRule> rules,
    TransactionType type,
    String currency,
    DateTime now, {
    bool Function(String category)? include,
  }) {
    final DateTime today = RecurrenceEngine.dateOnly(now);
    final DateTime monthEnd = DateTime(today.year, today.month + 1, 0);
    int sum = 0;
    for (final RecurringRule r in rules) {
      if (!r.active || r.type != type) continue;
      if (r.amount.currencyCode != currency) continue;
      if (include != null && !include(r.category)) continue;
      final bool income = type == TransactionType.income;
      if (income && r.variableAmount) continue;
      DateTime d = RecurrenceEngine.nextAfter(r, r.lastPosted);
      // Income counts only from tomorrow; a bill not posted yet counts even
      // when its day has passed (it is still to be paid).
      final DateTime from = income
          ? DateTime(today.year, today.month, today.day + 1)
          : DateTime(today.year, today.month, 1);
      for (int guard = 0; guard < 62 && !d.isAfter(monthEnd); guard++) {
        if (!d.isBefore(from)) sum += r.amount.minorUnits;
        d = RecurrenceEngine.nextAfter(r, d);
      }
    }
    return sum;
  }
}

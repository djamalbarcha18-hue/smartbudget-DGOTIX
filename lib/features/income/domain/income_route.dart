/// Where an extra income goes when it is added: kept in the balance, all
/// put aside for a goal, or a share of it. What goes to a goal is recorded
/// as a "Savings & investment" expense too, so the month's balance and
/// "safe to spend" stop counting money that was put aside. Pure Dart.
library;

import 'package:smartbudget/features/recurring/domain/recurrence_engine.dart';
import 'package:smartbudget/features/recurring/domain/recurring_rule.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

enum IncomeRoute {
  /// Stays in the balance (as before).
  keep,

  /// All of it to a goal.
  all,

  /// A share of it to a goal ([IncomeRouting.shares]).
  part,
}

abstract final class IncomeRouting {
  /// The regular incomes: they are planned for, so they get no choice and
  /// don't count as extra.
  static const Set<String> regular = <String>{'راتب أساسي', 'معاش تقاعدي'};

  /// The salary, for the days left until it comes.
  static const String salary = 'راتب أساسي';

  /// The expense category what goes to a goal is recorded under.
  static const String savingsCategory = 'الادخار والاستثمار';

  /// The shares offered for [IncomeRoute.part], in percent.
  static const List<int> shares = <int>[10, 20, 30, 50];
  static const int defaultShare = 20;

  /// True when an income in [category] is extra (not salary or pension).
  static bool isExtra(String category) => !regular.contains(category);

  /// The minor units of [minor] that go to the goal.
  static int toGoal(int minor, IncomeRoute route, int share) =>
      switch (route) {
        IncomeRoute.keep => 0,
        IncomeRoute.all => minor,
        IncomeRoute.part => (minor * share / 100).round(),
      };

  /// The month's extra income in [currency] (minor units).
  static int extraIncome(
      List<Transaction> all, int year, int month, String currency) {
    int sum = 0;
    for (final Transaction t0 in all) {
      final Transaction? t = t0.inCurrency(currency);
      if (t == null || !t.isIncome) continue;
      if (t.date.year != year || t.date.month != month) continue;
      if (!isExtra(t.category)) continue;
      sum += t.amount.minorUnits;
    }
    return sum;
  }

  /// Whole days until the next salary of an active recurring salary, or
  /// null when there is none (nothing is guessed). The nearest one when
  /// there are several.
  static int? daysToSalary(List<RecurringRule> rules, DateTime now) {
    final DateTime today = DateTime(now.year, now.month, now.day);
    // Counted on UTC dates so a clock change never makes a day short.
    final DateTime todayUtc = DateTime.utc(now.year, now.month, now.day);
    int? best;
    for (final RecurringRule r in rules) {
      if (!r.active ||
          r.type != TransactionType.income ||
          r.category != salary) {
        continue;
      }
      final DateTime next = RecurrenceEngine.nextAfter(r, today);
      final int days = DateTime.utc(next.year, next.month, next.day)
          .difference(todayUtc)
          .inDays;
      if (best == null || days < best) best = days;
    }
    return best;
  }
}

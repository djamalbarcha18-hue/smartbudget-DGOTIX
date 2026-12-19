import 'package:flutter/foundation.dart';

import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

/// One of the month's four weeks: days 1–7, 8–14, 15–21 and 22 to the
/// month's last day (so the last one has 7 to 10 days).
@immutable
class MonthWeek {
  const MonthWeek({
    required this.number,
    required this.first,
    required this.last,
    required this.spentMinor,
    required this.count,
    required this.categories,
    required this.current,
  });

  /// 1 to 4.
  final int number;

  /// First and last day of the week (both inside the month).
  final DateTime first;
  final DateTime last;

  /// Expenses of the week, in the main currency.
  final int spentMinor;

  /// Expense entries in the week (in the main currency or with a rate).
  final int count;

  /// The week's expenses by category, the biggest first.
  final List<CategoryTotal> categories;

  /// The week holding today.
  final bool current;
}

/// The month cut into four weeks, by the same rules as the month's totals:
/// the same entries (the month picked in the top bar) and the same currency
/// rule ([FinanceCalculator]), every day of the month in exactly one week.
/// So the four weeks always add up to the month's expenses on the home card.
/// Weeks after today are left out (nothing to show yet). Pure.
class MonthWeeks {
  const MonthWeeks._();

  static const List<int> starts = <int>[1, 8, 15, 22];

  static List<MonthWeek> of({
    required List<Transaction> monthTxns,
    required int year,
    required int month,
    required String currency,
    required DateTime today,
  }) {
    final int days = DateTime(year, month + 1, 0).day;
    final DateTime day0 = DateTime(today.year, today.month, today.day);
    final List<MonthWeek> out = <MonthWeek>[];
    for (int i = 0; i < starts.length; i++) {
      final DateTime first = DateTime(year, month, starts[i]);
      final int lastDay = i + 1 < starts.length ? starts[i + 1] - 1 : days;
      final DateTime last = DateTime(year, month, lastDay);
      if (first.isAfter(day0)) break;
      final List<Transaction> week = monthTxns
          .where((Transaction t) =>
              t.type == TransactionType.expense &&
              t.date.year == year &&
              t.date.month == month &&
              t.date.day >= starts[i] &&
              t.date.day <= lastDay)
          .toList();
      final List<CategoryTotal> cats = FinanceCalculator.categoryTotals(
          week, TransactionType.expense, currency);
      int spent = 0;
      for (final CategoryTotal c in cats) {
        spent += c.amount.minorUnits;
      }
      out.add(MonthWeek(
        number: i + 1,
        first: first,
        last: last,
        spentMinor: spent,
        count: FinanceCalculator.summarize(week, currency).count,
        categories: cats,
        current: !day0.isBefore(first) && !day0.isAfter(last),
      ));
    }
    return out;
  }

  /// The week that cost the most, when there are at least two to compare
  /// and it cost something; null otherwise.
  static MonthWeek? heaviest(List<MonthWeek> weeks) {
    if (weeks.length < 2) return null;
    MonthWeek? top;
    for (final MonthWeek w in weeks) {
      if (top == null || w.spentMinor > top.spentMinor) top = w;
    }
    return top != null && top.spentMinor > 0 ? top : null;
  }
}

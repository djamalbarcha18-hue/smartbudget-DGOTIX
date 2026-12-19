import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/dashboard/domain/month_weeks.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

Transaction _t(String id, int day, TransactionType type, String cat, int c,
        {String currency = 'EUR', int month = 12}) =>
    Transaction(
      id: id,
      date: DateTime(2026, month, day, 13),
      type: type,
      category: cat,
      amount: Money(c, currency),
      description: '',
      createdAt: DateTime(2026, month, day),
    );

void main() {
  final List<Transaction> all = <Transaction>[
    _t('1', 1, TransactionType.expense, 'السكن', 90000),
    _t('2', 7, TransactionType.expense, 'الطعام', 4000),
    _t('3', 8, TransactionType.expense, 'الطعام', 21000),
    _t('4', 14, TransactionType.expense, 'النقل', 9500),
    _t('5', 15, TransactionType.income, 'راتب', 200000),
    _t('6', 21, TransactionType.expense, 'الطعام', 1500),
    _t('7', 22, TransactionType.expense, 'الطعام', 3000),
    _t('8', 31, TransactionType.expense, 'الترفيه', 2500),
    // Another month and an unconvertible currency: never counted.
    _t('9', 5, TransactionType.expense, 'الطعام', 7777, month: 11),
    _t('10', 9, TransactionType.expense, 'الطعام', 5555, currency: 'XYZ'),
  ];
  final List<Transaction> month =
      FinanceCalculator.forMonth(all, 2026, 12);

  test('four weeks that add up to the month expenses', () {
    final List<MonthWeek> w = MonthWeeks.of(
        monthTxns: month,
        year: 2026,
        month: 12,
        currency: 'EUR',
        today: DateTime(2027, 1, 3));
    expect(w.map((MonthWeek x) => x.first.day), <int>[1, 8, 15, 22]);
    expect(w.map((MonthWeek x) => x.last.day), <int>[7, 14, 21, 31]);
    expect(w.map((MonthWeek x) => x.spentMinor),
        <int>[94000, 30500, 1500, 5500]);
    final int sum = w.fold(0, (int a, MonthWeek x) => a + x.spentMinor);
    expect(sum, FinanceCalculator.summarize(month, 'EUR').expense.minorUnits);
    expect(w.any((MonthWeek x) => x.current), isFalse);
    expect(MonthWeeks.heaviest(w)!.number, 1);
    expect(w[1].categories.first.category, 'الطعام');
    expect(w[1].count, 2);
  });

  test('this month: weeks up to today, the current one marked', () {
    final List<MonthWeek> w = MonthWeeks.of(
        monthTxns: month,
        year: 2026,
        month: 12,
        currency: 'EUR',
        today: DateTime(2026, 12, 19, 10));
    expect(w.length, 3);
    expect(w.last.current, isTrue);
    expect(w.where((MonthWeek x) => x.current).length, 1);
  });

  test('February: the last week is 22 to 28', () {
    final List<MonthWeek> w = MonthWeeks.of(
        monthTxns: const <Transaction>[],
        year: 2027,
        month: 2,
        currency: 'EUR',
        today: DateTime(2027, 3, 1));
    expect(w.last.last.day, 28);
    expect(MonthWeeks.heaviest(w), isNull);
  });
}

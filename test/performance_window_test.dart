import 'package:flutter/material.dart' show DateTimeRange;
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/dashboard/presentation/performance_tab.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

Transaction _t(DateTime d, TransactionType type, int cents) => Transaction(
      id: '${d.toIso8601String()}$cents',
      date: d,
      type: type,
      category: 'الطعام',
      amount: Money(cents, 'EUR'),
      createdAt: d,
    );

void main() {
  final DateTime now = DateTime(2026, 12, 13, 9);

  test('this month: daily buckets, cumulative, compared with the same days before',
      () {
    final PerfData d = PerfData.build(<Transaction>[
      _t(DateTime(2026, 12, 1), TransactionType.expense, 1000),
      _t(DateTime(2026, 12, 12), TransactionType.expense, 500),
      _t(DateTime(2026, 11, 5), TransactionType.expense, 300),
      _t(DateTime(2026, 11, 20), TransactionType.expense, 9999), // after 13th
    ], PerfPeriod.month, 'EUR', now);
    expect(d.window.bucketStarts.length, 31);
    expect(d.series(PerfMetric.expense).length, 13);
    expect(d.series(PerfMetric.expense).last, 1500);
    expect(d.previous.expense.minorUnits, 300);
  });

  test('a custom week of a past month: days, totals, the week before', () {
    final PerfData d = PerfData.build(<Transaction>[
      _t(DateTime(2026, 10, 8), TransactionType.expense, 400),
      _t(DateTime(2026, 10, 10), TransactionType.income, 2000),
      _t(DateTime(2026, 10, 3), TransactionType.expense, 100),
      _t(DateTime(2026, 10, 20), TransactionType.expense, 7777),
    ], PerfPeriod.custom, 'EUR', now,
        range: DateTimeRange(
            start: DateTime(2026, 10, 7), end: DateTime(2026, 10, 13)));
    expect(d.window.bucketStarts.length, 7);
    expect(d.summary.expense.minorUnits, 400);
    expect(d.summary.income.minorUnits, 2000);
    expect(d.previous.expense.minorUnits, 100);
    expect(d.series(PerfMetric.expense).length, 7);
  });

  test('long custom ranges use weeks, then months', () {
    PerfWindow w = PerfWindow.of(PerfPeriod.custom, now,
        range: DateTimeRange(
            start: DateTime(2026, 6, 1), end: DateTime(2026, 9, 30)));
    expect(w.bucketStarts.length, 18);
    expect(w.monthly, isFalse);
    w = PerfWindow.of(PerfPeriod.custom, now,
        range: DateTimeRange(
            start: DateTime(2025, 1, 15), end: DateTime(2026, 6, 30)));
    expect(w.monthly, isTrue);
    expect(w.bucketStarts.first, DateTime(2025, 1, 15));
    expect(w.bucketStarts.length, 18);
  });

  test('six months: monthly buckets, the half-year before', () {
    final PerfWindow w = PerfWindow.of(PerfPeriod.months6, now);
    expect(w.monthly, isTrue);
    expect(w.bucketStarts.first, DateTime(2026, 7));
    expect(w.bucketStarts.length, 6);
    expect(w.prevStart, DateTime(2026, 1));
  });

  test('this week starts where the user counts it, compared day for day', () {
    // Tuesday 15 December 2026.
    final DateTime tue = DateTime(2026, 12, 15, 9);
    PerfWindow w =
        PerfWindow.of(PerfPeriod.week, tue, weekStart: DateTime.sunday);
    expect(w.start, DateTime(2026, 12, 13));
    expect(w.bucketStarts.length, 7);
    expect(w.prevStart, DateTime(2026, 12, 6));
    expect(w.prevEnd, DateTime(2026, 12, 9)); // Sun–Tue of the week before
    expect(w.cumulative, isTrue);
    w = PerfWindow.of(PerfPeriod.week, tue, weekStart: DateTime.monday);
    expect(w.start, DateTime(2026, 12, 14));
    w = PerfWindow.of(PerfPeriod.week, tue, weekStart: DateTime.saturday);
    expect(w.start, DateTime(2026, 12, 12));
  });

  test('the week starts on Sunday in Algeria, Monday in France', () {
    expect(weekStartFor('DZ'), DateTime.sunday);
    expect(weekStartFor('FR'), DateTime.monday);
    expect(weekStartFor('IR'), DateTime.saturday);
    expect(weekStartFor(null), DateTime.monday);
  });

  test('entries with no rate to the main currency are counted apart', () {
    final PerfData d = PerfData.build(<Transaction>[
      _t(DateTime(2026, 12, 2), TransactionType.expense, 1000),
      Transaction(
        id: 'usd',
        date: DateTime(2026, 12, 3),
        type: TransactionType.expense,
        category: 'الطعام',
        amount: const Money(500, 'USD'),
        createdAt: DateTime(2026, 12, 3),
      ),
    ], PerfPeriod.month, 'EUR', now);
    expect(d.summary.expense.minorUnits, 1000);
    expect(d.unconverted, 1);
  });

  test('the same days before, as a curve beside this month', () {
    final PerfData d = PerfData.build(<Transaction>[
      _t(DateTime(2026, 12, 2), TransactionType.expense, 1000),
      _t(DateTime(2026, 11, 1), TransactionType.expense, 200),
      _t(DateTime(2026, 11, 3), TransactionType.expense, 300),
      _t(DateTime(2026, 11, 20), TransactionType.expense, 9999), // after
    ], PerfPeriod.month, 'EUR', now);
    final List<int> before = d.previousSeries(PerfMetric.expense)!;
    expect(before.length, d.series(PerfMetric.expense).length);
    expect(before.first, 200);
    expect(before[2], 500);
    expect(before.last, 500);
    expect(
        PerfData.build(const <Transaction>[], PerfPeriod.months6, 'EUR', now)
            .previousSeries(PerfMetric.expense),
        isNull);
  });
}

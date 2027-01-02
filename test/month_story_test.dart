import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/budget/domain/budget_target.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/month_story/domain/month_story.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

int _n = 0;
Transaction _t(int day, TransactionType type, String cat, int cents,
        {int month = 11}) =>
    Transaction(
      id: '${_n++}',
      date: DateTime(2026, month, day),
      type: type,
      category: cat,
      amount: Money(cents, 'EUR'),
      createdAt: DateTime(2026, month, day),
    );

void main() {
  final DateTime now = DateTime(2026, 12, 3);
  final List<Transaction> nov = <Transaction>[
    _t(1, TransactionType.income, 'راتب أساسي', 200000),
    _t(2, TransactionType.expense, 'السكن', 60000),
    _t(3, TransactionType.expense, 'الطعام', 3000),
    _t(5, TransactionType.expense, 'الطعام', 4000),
    _t(8, TransactionType.expense, 'النقل', 1500),
    _t(10, TransactionType.expense, 'الطعام', 2500),
    _t(12, TransactionType.expense, 'الفواتير', 9000),
    _t(15, TransactionType.expense, 'الطعام', 3500),
    _t(20, TransactionType.expense, 'النقل', 1000),
    _t(25, TransactionType.expense, 'الطعام', 6000),
    // October, for the comparison: income 100 000, expense 80 000 (20%).
    _t(1, TransactionType.income, 'راتب أساسي', 100000, month: 10),
    _t(2, TransactionType.expense, 'السكن', 80000, month: 10),
  ];

  test('no story with fewer than 10 entries', () {
    expect(
        MonthStory.build(
            all: nov.sublist(0, 9),
            year: 2026,
            month: 11,
            currency: 'EUR',
            now: now),
        isNull);
  });

  test('the facts come from the entries only', () {
    final MonthStory s = MonthStory.build(
        all: nov,
        year: 2026,
        month: 11,
        currency: 'EUR',
        now: now,
        budgets: <BudgetTarget>[
          BudgetTarget(
              id: 'b',
              year: 2026,
              month: 11,
              category: 'الطعام',
              planned: const Money(20000, 'EUR'),
              createdAt: DateTime(2026, 11)),
          BudgetTarget(
              id: 'c',
              year: 2026,
              month: 11,
              category: 'النقل',
              planned: const Money(1000, 'EUR'),
              createdAt: DateTime(2026, 11)),
        ],
        goals: <Goal>[
          Goal(
              id: 'g',
              name: 'Car',
              target: const Money(1000, 'EUR'),
              saved: const Money(600, 'EUR'),
              createdAt: DateTime(2026, 1)),
        ],
        milestones: <String, Map<int, DateTime>>{
          'g': <int, DateTime>{50: DateTime(2026, 11, 20)},
        })!;
    expect(s.summary.expense.minorUnits, 90500);
    expect((s.summary.savingsRate * 100).round(), 55);
    expect(s.ratePoints, 35); // 54.75% vs 20%
    expect(s.top.first.category, 'السكن');
    expect(s.top.length, 3);
    expect(s.biggestDay, DateTime(2026, 11, 2));
    expect(s.noSpendDays, 30 - 9);
    expect(s.budgetsTotal, 2);
    expect(s.budgetsKept, 1); // food within, transport over
    expect(s.goalWins.single.reached, 50);
    expect(s.streak, isNotNull);
  });

  test('a month still running goes up to today; one over has no end day',
      () {
    final MonthStory over = MonthStory.build(
        all: nov, year: 2026, month: 11, currency: 'EUR', now: now)!;
    expect(over.partial, isFalse);
    final MonthStory running = MonthStory.build(
        all: nov,
        year: 2026,
        month: 11,
        currency: 'EUR',
        now: DateTime(2026, 11, 26))!;
    expect(running.throughDay, 26);
    expect(running.partial, isTrue);
  });

  test('the waterfall takes every expense from the income', () {
    final MonthStory s = MonthStory.build(
        all: nov, year: 2026, month: 11, currency: 'EUR', now: now)!;
    final List<StoryStep> w = s.waterfall;
    expect(w.first.kind, StoryStepKind.income);
    expect(w.last.kind, StoryStepKind.remaining);
    final int taken = w
        .where((StoryStep x) => x.kind == StoryStepKind.category)
        .fold<int>(0, (int a, StoryStep x) => a + x.minor);
    expect(taken, s.summary.expense.minorUnits);
    expect(w.first.minor - taken, w.last.minor);
    expect(w[w.length - 2].category, MonthStory.otherCategory);
  });

  test('no waterfall without income', () {
    final MonthStory s = MonthStory.build(
        all: <Transaction>[
          for (int d = 1; d <= 10; d++)
            _t(d, TransactionType.expense, 'الطعام', 100),
        ],
        year: 2026,
        month: 11,
        currency: 'EUR',
        now: now)!;
    expect(s.waterfall, isEmpty);
  });

  test('calm days and a better savings rate count as wins', () {
    final MonthStory s = MonthStory.build(
        all: nov, year: 2026, month: 11, currency: 'EUR', now: now)!;
    // 30 days, spending on 9 of them: 21 calm days; 55% against 20% before.
    expect(s.noSpendDays, greaterThanOrEqualTo(MonthStory.calmDaysWin));
    expect(s.ratePoints, greaterThan(0));
    expect(s.winCount, 2);
    expect(s.hasWins, isTrue);
  });
}

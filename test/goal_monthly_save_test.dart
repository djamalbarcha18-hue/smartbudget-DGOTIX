import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/goals/domain/monthly_save.dart';
import 'package:smartbudget/features/notifications/domain/notification_feed.dart';
import 'package:smartbudget/features/recurring/domain/recurring_rule.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

const String usd = 'USD';

Goal goal({
  String id = 'g1',
  String name = 'Car',
  int target = 120000,
  int saved = 0,
  DateTime? deadline,
  MonthlySave? save,
}) =>
    Goal(
      id: id,
      name: name,
      target: Money(target, usd),
      saved: Money(saved, usd),
      deadline: deadline,
      createdAt: DateTime(2026, 1, 1),
      monthlySave: save,
    );

MonthlySave on(int day, {int? amount, DateTime? since, String? handled}) =>
    MonthlySave(
      day: day,
      amount: amount == null ? null : Money(amount, usd),
      since: since ?? DateTime(2026, 1, 1),
      handled: handled,
    );

void main() {
  group('amount', () {
    test('automatic: what is left over the months left', () {
      // 1 200.00 left, 12 months from Jan 2026 to Jan 2027 → 100.00.
      final Goal g =
          goal(deadline: DateTime(2027, 1, 20), save: on(5));
      expect(MonthlySaving.amountFor(g, now: DateTime(2026, 1, 5)),
          const Money(10000, usd));
    });

    test('fixed amount wins, never more than what is left', () {
      expect(
          MonthlySaving.amountFor(goal(save: on(5, amount: 25000)),
              now: DateTime(2026, 3, 5)),
          const Money(25000, usd));
      expect(
          MonthlySaving.amountFor(
              goal(saved: 110000, save: on(5, amount: 25000)),
              now: DateTime(2026, 3, 5)),
          const Money(10000, usd));
    });

    test('no deadline and no amount: nothing to ask', () {
      expect(MonthlySaving.amountFor(goal(save: on(5)),
          now: DateTime(2026, 3, 5)), isNull);
      expect(MonthlySaving.isDue(goal(save: on(5)), DateTime(2026, 3, 5)),
          isFalse);
    });
  });

  group('when it asks', () {
    final DateTime dl = DateTime(2027, 6, 1);

    test('from its day until saved or skipped, once a month', () {
      final Goal g = goal(deadline: dl, save: on(10));
      expect(MonthlySaving.isDue(g, DateTime(2026, 3, 9)), isFalse);
      expect(MonthlySaving.isDue(g, DateTime(2026, 3, 10)), isTrue);
      expect(MonthlySaving.isDue(g, DateTime(2026, 3, 25)), isTrue);
      final Goal done = goal(deadline: dl, save: on(10, handled: '2026-03'));
      expect(MonthlySaving.isDue(done, DateTime(2026, 3, 25)), isFalse);
      expect(MonthlySaving.isDue(done, DateTime(2026, 4, 10)), isTrue);
    });

    test('day 31 lands on the last day of a short month', () {
      final Goal g = goal(deadline: dl, save: on(31));
      expect(MonthlySaving.isDue(g, DateTime(2026, 2, 27)), isFalse);
      expect(MonthlySaving.isDue(g, DateTime(2026, 2, 28)), isTrue);
    });

    test('turned on after its day: waits for next month', () {
      final Goal g =
          goal(deadline: dl, save: on(5, since: DateTime(2026, 3, 12)));
      expect(MonthlySaving.isDue(g, DateTime(2026, 3, 20)), isFalse);
      expect(MonthlySaving.isDue(g, DateTime(2026, 4, 5)), isTrue);
    });

    test('never for a reached goal, a passed deadline or when off', () {
      expect(
          MonthlySaving.isDue(
              goal(saved: 120000, deadline: dl, save: on(1)),
              DateTime(2026, 3, 5)),
          isFalse);
      expect(
          MonthlySaving.isDue(
              goal(deadline: DateTime(2026, 3, 1), save: on(1, amount: 500)),
              DateTime(2026, 3, 5)),
          isFalse);
      expect(MonthlySaving.isDue(goal(deadline: dl), DateTime(2026, 3, 5)),
          isFalse);
    });
  });

  test('suggested day: the monthly salary, else the 1st', () {
    RecurringRule rule(String cat, int day, int amount,
            {TransactionType type = TransactionType.income}) =>
        RecurringRule(
          id: '$cat$day',
          type: type,
          category: cat,
          amount: Money(amount, usd),
          frequency: RecurrenceFrequency.monthly,
          startDate: DateTime(2026, 1, day),
          lastPosted: DateTime(2026, 1, day),
          createdAt: DateTime(2026, 1, 1),
        );
    expect(MonthlySaving.suggestedDay(const <RecurringRule>[]), 1);
    expect(
        MonthlySaving.suggestedDay(<RecurringRule>[
          rule('عمل حر', 3, 900000),
          rule('راتب أساسي', 25, 100000),
          rule('السكن', 1, 500000, type: TransactionType.expense),
        ]),
        25);
    expect(MonthlySaving.suggestedDay(<RecurringRule>[rule('عمل حر', 3, 9)]),
        3);
  });

  test('stored with the goal and read back', () {
    final Goal g = goal(
        deadline: DateTime(2027, 1, 1),
        save: on(7, amount: 4200, handled: '2026-05'));
    final Goal back = Goal.fromJson(g.toJson());
    expect(back.monthlySave, g.monthlySave);
    expect(Goal.fromJson(goal().toJson()).monthlySave, isNull);
    // Kept by the other edits of a goal.
    expect(g.copyWith(name: 'New car').monthlySave, g.monthlySave);
  });

  group('bell', () {
    final DateTime now = DateTime(2026, 3, 10);
    test('one notice for every goal due, with their total', () {
      final List<AppAlert> a = NotificationFeed.goalSavings(<Goal>[
        goal(id: 'a', name: 'Car', save: on(5, amount: 3000)),
        goal(id: 'b', name: 'Home', save: on(10, amount: 2000)),
        goal(id: 'c', name: 'Later', save: on(20, amount: 9999)),
      ], now);
      expect(a, hasLength(1));
      expect(a.single.kind, AlertKind.goalSaving);
      expect(a.single.amount, const Money(5000, usd));
      expect(a.single.subject, contains('Car'));
      expect(a.single.subject, contains('Home'));
      expect(a.single.subject, isNot(contains('Later')));
      expect(a.single.route, '/goals');
    });

    test('nothing when nothing is due', () {
      expect(NotificationFeed.goalSavings(<Goal>[goal()], now), isEmpty);
    });

    test('with the reminder on, no second "urgent goal" nudge', () {
      List<AlertKind> kinds(Goal g) => AlertEngine.build(
            plannedByCategory: const <String, int>{},
            actualByCategory: const <String, int>{},
            goals: <Goal>[g],
            yearSummary: const FinanceSummary(
              income: Money(0, usd),
              expense: Money(0, usd),
              net: Money(0, usd),
              savingsRate: 0,
              count: 0,
            ),
            currency: usd,
            now: now,
          ).map((AppAlert a) => a.kind).toList();
      final DateTime soon = DateTime(2026, 6, 1);
      expect(kinds(goal(deadline: soon)), contains(AlertKind.goalUrgent));
      expect(kinds(goal(deadline: soon, save: on(5))),
          isNot(contains(AlertKind.goalUrgent)));
    });
  });
}

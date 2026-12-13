import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/budget/domain/safe_to_spend.dart';
import 'package:smartbudget/features/recurring/domain/recurring_rule.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

void main() {
  group('safe to spend today', () {
    test('the day starts at its share and goes down with what is spent', () {
      // 3,000.00 for 30 days: 100.00 a day.
      final SafeToSpend morning = SafeToSpend.of(
          source: SafeSource.budget,
          pool: 300000,
          spentToday: 0,
          daysLeft: 30);
      expect(morning.perDay, 10000);
      expect(morning.today, 10000);

      // 60.00 spent today: 40.00 left today (not 98.00).
      final SafeToSpend noon = SafeToSpend.of(
          source: SafeSource.budget,
          pool: 300000,
          spentToday: 6000,
          daysLeft: 30);
      expect(noon.perDay, 10000);
      expect(noon.today, 4000);
      expect(noon.left, 294000);
    });

    test('more than today\'s share: nothing left today, never negative', () {
      final SafeToSpend s = SafeToSpend.of(
          source: SafeSource.budget,
          pool: 300000,
          spentToday: 15000,
          daysLeft: 30);
      expect(s.today, 0);
      expect(s.over, 0);
    });

    test('bills to come are set aside, income to come is counted', () {
      final SafeToSpend s = SafeToSpend.of(
          source: SafeSource.income,
          pool: 100000,
          spentToday: 0,
          daysLeft: 10,
          billsAhead: 30000,
          incomeAhead: 50000);
      expect(s.perDay, 12000); // (1000 - 300 + 500) / 10
    });

    test('over the pool: zero today and by how much', () {
      final SafeToSpend s = SafeToSpend.of(
          source: SafeSource.income,
          pool: 1000,
          spentToday: 5000,
          daysLeft: 5);
      expect(s.today, 0);
      expect(s.over, 4000);
    });
  });

  group('recurring amounts still to come this month', () {
    final DateTime now = DateTime(2026, 12, 13, 10);
    RecurringRule rule(String id, TransactionType type, int day, int amount,
            {String category = 'x',
            bool variable = false,
            DateTime? lastPosted,
            String currency = 'EUR'}) =>
        RecurringRule(
          id: id,
          type: type,
          category: category,
          amount: Money(amount, currency),
          frequency: RecurrenceFrequency.monthly,
          startDate: DateTime(2026, 1, day),
          lastPosted: lastPosted ?? DateTime(2026, 11, day),
          variableAmount: variable,
          createdAt: DateTime(2026),
        );

    test('a bill later this month counts; one already posted does not', () {
      final List<RecurringRule> rules = <RecurringRule>[
        rule('rent', TransactionType.expense, 25, 50000),
        rule('net', TransactionType.expense, 5, 3000,
            lastPosted: DateTime(2026, 12, 5)),
      ];
      expect(
          SafeToSpend.recurringAhead(
              rules, TransactionType.expense, 'EUR', now),
          50000);
    });

    test('a bill whose day passed but not posted yet still counts', () {
      final List<RecurringRule> rules = <RecurringRule>[
        rule('power', TransactionType.expense, 10, 4000, variable: true),
      ];
      expect(
          SafeToSpend.recurringAhead(
              rules, TransactionType.expense, 'EUR', now),
          4000);
    });

    test('income: fixed amounts after today only', () {
      final List<RecurringRule> rules = <RecurringRule>[
        rule('rentIn', TransactionType.income, 20, 30000),
        rule('late', TransactionType.income, 10, 70000), // due, not arrived
        rule('bonus', TransactionType.income, 28, 9000, variable: true),
        rule('usd', TransactionType.income, 27, 1000, currency: 'USD'),
      ];
      expect(
          SafeToSpend.recurringAhead(
              rules, TransactionType.income, 'EUR', now),
          30000);
    });

    test('budget mode: only the budgeted categories', () {
      final List<RecurringRule> rules = <RecurringRule>[
        rule('a', TransactionType.expense, 25, 1000, category: 'food'),
        rule('b', TransactionType.expense, 25, 2000, category: 'rent'),
      ];
      expect(
          SafeToSpend.recurringAhead(
              rules, TransactionType.expense, 'EUR', now,
              include: <String>{'food'}.contains),
          1000);
    });
  });
}

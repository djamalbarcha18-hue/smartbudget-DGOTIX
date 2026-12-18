import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/income/domain/income_route.dart';
import 'package:smartbudget/features/recurring/domain/recurring_rule.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

Transaction _income(String category, int minor, DateTime date,
        {String currency = 'DZD'}) =>
    Transaction(
      id: '$category-${date.toIso8601String()}',
      date: date,
      type: TransactionType.income,
      category: category,
      amount: Money(minor, currency),
      createdAt: date,
    );

RecurringRule _salary(DateTime start, {bool active = true}) => RecurringRule(
      id: 'salary',
      type: TransactionType.income,
      category: IncomeRouting.salary,
      amount: const Money(5200000, 'DZD'),
      frequency: RecurrenceFrequency.monthly,
      startDate: start,
      lastPosted: start,
      active: active,
      createdAt: start,
    );

void main() {
  test('what goes to the goal: nothing, all, or the share', () {
    expect(IncomeRouting.toGoal(300000, IncomeRoute.keep, 20), 0);
    expect(IncomeRouting.toGoal(300000, IncomeRoute.all, 20), 300000);
    expect(IncomeRouting.toGoal(300000, IncomeRoute.part, 20), 60000);
    expect(IncomeRouting.toGoal(333, IncomeRoute.part, 10), 33);
  });

  test('salary and pension are not extra; the rest is', () {
    expect(IncomeRouting.isExtra('راتب أساسي'), isFalse);
    expect(IncomeRouting.isExtra('معاش تقاعدي'), isFalse);
    expect(IncomeRouting.isExtra('عمل حر'), isTrue);
  });

  test('extra income of the month, in its currency only', () {
    final List<Transaction> all = <Transaction>[
      _income('راتب أساسي', 5200000, DateTime(2026, 12, 1)),
      _income('عمل حر', 7000000, DateTime(2026, 12, 17)),
      _income('بيع أصول أو ممتلكات', 300000, DateTime(2026, 12, 18)),
      _income('عمل حر', 100000, DateTime(2026, 11, 30)),
      _income('عمل حر', 5000, DateTime(2026, 12, 5), currency: 'EUR'),
    ];
    expect(IncomeRouting.extraIncome(all, 2026, 12, 'DZD'), 7300000);
  });

  test('days to the next recurring salary; none without one', () {
    final DateTime now = DateTime(2026, 12, 18, 9);
    expect(
        IncomeRouting.daysToSalary(
            <RecurringRule>[_salary(DateTime(2026, 1, 1))], now),
        14);
    expect(IncomeRouting.daysToSalary(const <RecurringRule>[], now), isNull);
    expect(
        IncomeRouting.daysToSalary(
            <RecurringRule>[_salary(DateTime(2026, 1, 1), active: false)], now),
        isNull);
  });
}

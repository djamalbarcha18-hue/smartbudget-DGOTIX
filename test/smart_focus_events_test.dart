import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/debts/domain/debt.dart';
import 'package:smartbudget/features/notifications/domain/notification_feed.dart';
import 'package:smartbudget/features/zakat/domain/hawl.dart';

Debt _debt(String id, DateTime? due, {int amount = 10000, int paid = 0}) =>
    Debt(
      id: id,
      party: 'Ali',
      type: DebtType.borrowed,
      original: Money(amount, 'EUR'),
      paid: Money(paid, 'EUR'),
      dueDate: due,
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  final DateTime now = DateTime(2026, 12, 12, 10);

  test('debts: due within 7 days, overdue, and the rest left out', () {
    final List<AppAlert> a = NotificationFeed.debts(<Debt>[
      _debt('soon', DateTime(2026, 12, 15)),
      _debt('today', DateTime(2026, 12, 12)),
      _debt('late', DateTime(2026, 12, 1)),
      _debt('far', DateTime(2026, 12, 30)),
      _debt('nodate', null),
      _debt('paid', DateTime(2026, 12, 14), paid: 10000),
    ], now);
    expect(<String, AlertKind>{for (final AppAlert x in a) x.focusKey: x.kind},
        <String, AlertKind>{
          'soon': AlertKind.debtDue,
          'today': AlertKind.debtDue,
          'late': AlertKind.debtOverdue,
        });
    final AppAlert late = a.firstWhere((AppAlert x) => x.focusKey == 'late');
    expect(late.severity, AlertSeverity.high);
    expect(late.amount, const Money(10000, 'EUR'));
  });

  test('a partly paid debt reports what is left', () {
    final List<AppAlert> a = NotificationFeed.debts(
        <Debt>[_debt('p', DateTime(2026, 12, 13), paid: 4000)], now);
    expect(a.single.amount, const Money(6000, 'EUR'));
  });

  test('overdue debts come back each month, due ones per date', () {
    final AppAlert late =
        NotificationFeed.debts(<Debt>[_debt('l', DateTime(2026, 11, 1))], now)
            .single;
    expect(NotificationFeed.idFor(late, now), 'debtOverdue:l@2026-12');
    expect(NotificationFeed.idFor(late, DateTime(2027, 1, 2)),
        'debtOverdue:l@2027-01');
  });

  test('zakat year: only around its end, and never without a start date', () {
    expect(NotificationFeed.zakatHawl(null, now, currency: 'EUR'), isNull);
    // A start whose hawl ends in a few days.
    final DateTime start = DateTime(2025, 12, 25);
    final DateTime end = HawlStatus.compute(start, now).due;
    final AppAlert? near = NotificationFeed.zakatHawl(
        start, end.subtract(const Duration(days: 5)),
        currency: 'EUR');
    expect(near?.kind, AlertKind.zakatHawl);
    expect(near?.route, '/zakat');
    expect(
        NotificationFeed.zakatHawl(
            start, end.subtract(const Duration(days: 40)),
            currency: 'EUR'),
        isNull);
    expect(
        NotificationFeed.zakatHawl(start, end.add(const Duration(days: 3)),
            currency: 'EUR', due: const Money(5000, 'EUR'))?.amount,
        const Money(5000, 'EUR'));
    expect(
        NotificationFeed.zakatHawl(start, end.add(const Duration(days: 20)),
            currency: 'EUR'),
        isNull);
  });
}

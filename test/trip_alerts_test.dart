import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/notifications/domain/notification_feed.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/trips/domain/trip.dart';
import 'package:smartbudget/features/trips/domain/trip_alerts.dart';
import 'package:smartbudget/features/trips/presentation/trip_widgets.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 9, 15);
  final DateTime today = DateTime(2026, 12, 9);

  Trip trip(String id, int from, int to) => Trip(
        id: id,
        name: 'Trip $id',
        destination: 'Istanbul',
        start: today.add(Duration(days: from)),
        end: today.add(Duration(days: to)),
        createdAt: DateTime(2026),
      );

  List<AlertKind> kinds(List<Trip> t, DateTime at) =>
      TripAlerts.build(t, at, 'EUR').map((AppAlert a) => a.kind).toList();

  test('a trip that starts today or started yesterday: log expenses', () {
    expect(kinds(<Trip>[trip('a', 0, 5)], now), <AlertKind>[
      AlertKind.tripStarted,
    ]);
    expect(kinds(<Trip>[trip('a', -1, 5)], now), <AlertKind>[
      AlertKind.tripStarted,
    ]);
    // Third day: the user knows by now.
    expect(kinds(<Trip>[trip('a', -2, 5)], now), isEmpty);
  });

  test('a trip that ended: summary ready for a week, from the next day', () {
    // Ends today: still under way.
    expect(kinds(<Trip>[trip('a', -5, 0)], now), isEmpty);
    expect(kinds(<Trip>[trip('a', -5, -1)], now), <AlertKind>[
      AlertKind.tripEnded,
    ]);
    expect(kinds(<Trip>[trip('a', -10, -7)], now), <AlertKind>[
      AlertKind.tripEnded,
    ]);
    expect(kinds(<Trip>[trip('a', -10, -8)], now), isEmpty);
  });

  test('nothing before a trip; each notice opens its trip', () {
    expect(kinds(<Trip>[trip('a', 3, 8)], now), isEmpty);
    final AppAlert a = TripAlerts.build(<Trip>[trip('z', 0, 3)], now, 'EUR')
        .single;
    expect(a.route, '/trips/z');
    expect(a.focusKey, 'z');
    expect(a.subject, 'Trip z');
    expect(a.severity, AlertSeverity.info);
  });

  test('one id per trip and moment, stable through the day', () {
    final AppAlert a =
        TripAlerts.build(<Trip>[trip('z', 0, 3)], now, 'EUR').single;
    final String id = NotificationFeed.idFor(a, now);
    expect(id, 'tripStarted:z@20261209');
    expect(NotificationFeed.idFor(a, now.add(const Duration(hours: 5))), id);
  });

  test('the journey stage follows the trip status', () {
    expect(tripStepOf(TripStatus.upcoming), TripStep.plan);
    expect(tripStepOf(TripStatus.active), TripStep.travel);
    expect(tripStepOf(TripStatus.ended), TripStep.back);
  });

  group('a day over its share of the trip budget', () {
    // 10 days, 1000 EUR: 100 a day.
    Trip budgeted(int from) => Trip(
          id: 'b',
          name: 'Istanbul',
          destination: 'Istanbul',
          start: today.add(Duration(days: from)),
          end: today.add(Duration(days: from + 9)),
          plannedBudget: Money(100000, 'EUR'),
          createdAt: DateTime(2026),
        );
    Transaction spend(String id, DateTime day, int eur,
            {String cur = 'EUR', int? baseEur}) =>
        Transaction(
          id: id,
          date: day,
          type: TransactionType.expense,
          category: 'المطاعم',
          amount: Money(eur * 100, cur),
          baseAmount: baseEur == null ? null : Money(baseEur * 100, 'EUR'),
          tripId: 'b',
          createdAt: DateTime(2026),
        );

    test('within the share: nothing; past it: by how much', () {
      final Trip t = budgeted(0);
      expect(TripAlerts.dayOver(t, <Transaction>[spend('1', today, 90)], now,
              'EUR'),
          isNull);
      expect(
          TripAlerts.dayOver(
              t, <Transaction>[spend('1', today, 130)], now, 'EUR'),
          Money(3000, 'EUR'));
      final List<AlertKind> k = TripAlerts.build(<Trip>[t], now, 'EUR',
              txns: <Transaction>[spend('1', today, 130)])
          .map((AppAlert a) => a.kind)
          .toList();
      expect(k, contains(AlertKind.tripDayOver));
    });

    test('the share is what was left this morning over the days left', () {
      // Day 6 of 10: 700 spent before today, 300 left for 5 days = 60.
      final Trip t = budgeted(-5);
      final List<Transaction> before = <Transaction>[
        spend('a', today.subtract(const Duration(days: 2)), 700),
      ];
      expect(
          TripAlerts.dayOver(
              t, <Transaction>[...before, spend('b', today, 60)], now, 'EUR'),
          isNull);
      expect(
          TripAlerts.dayOver(
              t, <Transaction>[...before, spend('b', today, 75)], now, 'EUR'),
          Money(1500, 'EUR'));
    });

    test('paid in the local money: counted at the rate it was saved with',
        () {
      // 4000 TRY saved as 100 EUR: within today's 100 EUR share.
      final Trip t = budgeted(0);
      expect(
          TripAlerts.dayOver(
              t,
              <Transaction>[spend('1', today, 4000, cur: 'TRY', baseEur: 100)],
              now,
              'EUR'),
          isNull);
    });

    test('no budget, no day notice', () {
      expect(
          TripAlerts.dayOver(
              trip('x', 0, 3), <Transaction>[spend('1', today, 999)], now,
              'EUR'),
          isNull);
    });
  });

  test("the trip's local currency and rate are saved with it", () {
    final Trip t = Trip(
      id: 'l',
      name: 'Istanbul',
      destination: 'Istanbul',
      start: today,
      end: today,
      createdAt: DateTime(2026),
      localCurrency: 'TRY',
    ).copyWith(localRate: 39.8, rateBase: 'EUR');
    final Trip back = Trip.fromJson(t.toJson());
    expect(back.localCurrency, 'TRY');
    expect(back.rateFor('EUR'), 39.8);
    // A rate given against another base currency doesn't apply.
    expect(back.rateFor('DZD'), isNull);
    expect(trip('n', 0, 1).toJson().containsKey('local'), isFalse);
  });
}


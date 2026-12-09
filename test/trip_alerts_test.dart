import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/notifications/domain/notification_feed.dart';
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
}

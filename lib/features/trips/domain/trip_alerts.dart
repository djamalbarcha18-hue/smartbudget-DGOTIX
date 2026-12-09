import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/trips/domain/trip.dart';

/// The two moments SmartTrip speaks up in the notifications bell (free,
/// worked out on the device from the trip's dates, nothing sent anywhere):
///
/// - the trip has started: log each expense as you go;
/// - it is over: the summary is ready, add a photo and share it.
abstract final class TripAlerts {
  /// Days the "trip started" notice stays (its first two days).
  static const int startedDays = 2;

  /// Days the "summary ready" notice stays after the trip ends.
  static const int endedDays = 7;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  static List<AppAlert> build(
      List<Trip> trips, DateTime now, String currency) {
    final DateTime today = _day(now);
    final List<AppAlert> out = <AppAlert>[];
    for (final Trip t in trips) {
      switch (TripMath.status(t, now)) {
        case TripStatus.upcoming:
          break;
        case TripStatus.active:
          if (today.difference(t.start).inDays < startedDays) {
            out.add(_alert(AlertKind.tripStarted, t, t.start, currency));
          }
        case TripStatus.ended:
          final int since = today.difference(t.end).inDays;
          if (since >= 1 && since <= endedDays) {
            out.add(_alert(AlertKind.tripEnded, t, t.end, currency));
          }
      }
    }
    return out;
  }

  static AppAlert _alert(
          AlertKind kind, Trip t, DateTime date, String currency) =>
      AppAlert(
        kind: kind,
        severity: AlertSeverity.info,
        subject: t.name,
        amount: Money.zero(currency),
        route: '/trips/${t.id}',
        focusKey: t.id,
        date: date,
      );
}

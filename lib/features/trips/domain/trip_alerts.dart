import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/trips/domain/trip.dart';
import 'package:smartbudget/features/trips/domain/trip_report.dart';

/// The two moments SmartTrip speaks up in the notifications bell (free,
/// worked out on the device from the trip's dates, nothing sent anywhere):
///
/// - the trip has started: log each expense as you go;
/// - a day on the trip went over its share of the budget;
/// - it is over: the summary is ready, add a photo and share it.
abstract final class TripAlerts {
  /// Days the "trip started" notice stays (its first two days).
  static const int startedDays = 2;

  /// Days the "summary ready" notice stays after the trip ends.
  static const int endedDays = 7;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  static List<AppAlert> build(
    List<Trip> trips,
    DateTime now,
    String currency, {
    List<Transaction> txns = const <Transaction>[],
  }) {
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
          final Money? over = dayOver(t, txns, now, currency);
          if (over != null) {
            out.add(AppAlert(
              kind: AlertKind.tripDayOver,
              severity: AlertSeverity.medium,
              subject: t.name,
              amount: over,
              route: '/trips/${t.id}',
              focusKey: t.id,
              date: today,
            ));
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

  /// How far today's spending on a trip under way went past today's share
  /// of the budget: what was left this morning ÷ the days left, today
  /// included. Null when within it, or the trip has no budget.
  static Money? dayOver(
      Trip t, List<Transaction> txns, DateTime now, String currency) {
    final Money? budget = t.plannedBudget;
    if (budget == null || budget.minorUnits <= 0) return null;
    final String cur = budget.currencyCode;
    final TripReport r = TripReport.of(t, txns, now, currency: currency);
    final int today =
        TripDashboard.spentOn(t, txns, _day(now), cur).minorUnits;
    if (today <= 0) return null;
    final int leftThisMorning =
        budget.minorUnits - (r.spent.minorUnits - today);
    final int share = leftThisMorning <= 0
        ? 0
        : (leftThisMorning / TripDays.leftIncludingToday(t, now)).floor();
    final int over = today - share;
    return over > 0 ? Money(over, cur) : null;
  }
}

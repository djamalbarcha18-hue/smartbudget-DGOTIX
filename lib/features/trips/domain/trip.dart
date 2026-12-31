import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/trips/domain/destination.dart';
import 'package:smartbudget/features/trips/domain/trip_item.dart';

/// How the trip is planned to be spent (a description: it doesn't estimate
/// prices).
enum TripLevel { economy, standard, luxury }

/// Organized by the traveller, or with an agency's package (flights and
/// stay together).
enum TripKind { independent, organized }

/// A trip: where to, when, and optionally how much it should cost. Expenses
/// made for it carry its id ([Transaction.tripId]).
class Trip {
  const Trip({
    required this.id,
    required this.name,
    required this.destination,
    required this.start,
    required this.end,
    required this.createdAt,
    this.plannedBudget,
    this.goalId,
    this.travelers = 1,
    this.sharedAt,
    this.level,
    this.split,
    this.fixed,
    this.origin,
    this.kind = TripKind.independent,
    this.agency,
    this.airline,
    this.hotel,
    this.localCurrency,
    this.localRate,
    this.rateBase,
    this.returnedOn,
    this.plannedEnd,
  });

  final String id;
  final String name;

  /// Where to, as text: a catalog name or anything the user typed.
  final String destination;

  /// First and last day (dates only).
  final DateTime start;
  final DateTime end;

  final Money? plannedBudget;
  final DateTime createdAt;

  /// The savings goal set up for it, if any (SmartTrip phase 2).
  final String? goalId;

  /// How many people the trip's budget and expenses are for (at least 1).
  final int travelers;

  /// When its card was shared (the home screen then stops offering it).
  final DateTime? sharedAt;

  /// Economy, mid-range or luxury; optional.
  final TripLevel? level;

  /// How the budget is split between the items, in percent (adds up to
  /// 100), when the user set it; null follows the suggested split
  /// ([TripItems.splitOf]).
  final Map<TripItem, int>? split;

  /// Items whose amount the user typed (a booked ticket), in the budget's
  /// minor units: kept as typed, the rest of the budget splits around them
  /// ([TripItems.parts]).
  final Map<TripItem, int>? fixed;

  /// Where from, as typed; optional.
  final String? origin;

  /// Independent, or organized with an agency.
  final TripKind kind;

  /// Who it is with, as the user typed it (an organized trip's agency, the
  /// airline, the hotel): kept for the summary, and where partner offers
  /// can show later.
  final String? agency;
  final String? airline;
  final String? hotel;

  /// The money of the place (TRY in Istanbul), when it differs from the
  /// user's: expenses during the trip can be entered in it.
  final String? localCurrency;

  /// The exchange rate the user got: [localCurrency] units for 1
  /// [rateBase] unit (the base currency it was entered against). Null:
  /// the day's market rate is used.
  final double? localRate;
  final String? rateBase;

  /// The day the user said "I'm back" (the trip moves to "after the
  /// return" at once, not at midnight after [end]). Null: the dates decide.
  final DateTime? returnedOn;

  /// The last day first planned, kept when an early return moved [end]
  /// back to [returnedOn], so "I'm still travelling" can restore it.
  final DateTime? plannedEnd;

  /// [localRate] when it was given against [base], else null.
  double? rateFor(String base) =>
      rateBase == base && (localRate ?? 0) > 0 ? localRate : null;

  Trip copyWith({
    String? goalId,
    bool clearGoal = false,
    DateTime? sharedAt,
    double? localRate,
    String? rateBase,
    DateTime? end,
    DateTime? returnedOn,
    DateTime? plannedEnd,
    bool clearReturn = false,
  }) =>
      Trip(
        id: id,
        name: name,
        destination: destination,
        start: start,
        end: end ?? this.end,
        plannedBudget: plannedBudget,
        createdAt: createdAt,
        goalId: clearGoal ? null : goalId ?? this.goalId,
        travelers: travelers,
        sharedAt: sharedAt ?? this.sharedAt,
        level: level,
        split: split,
        fixed: fixed,
        origin: origin,
        kind: kind,
        agency: agency,
        airline: airline,
        hotel: hotel,
        localCurrency: localCurrency,
        localRate: localRate ?? this.localRate,
        rateBase: rateBase ?? this.rateBase,
        returnedOn: clearReturn ? null : returnedOn ?? this.returnedOn,
        plannedEnd: clearReturn ? null : plannedEnd ?? this.plannedEnd,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'destination': destination,
        'start': _ymd(start),
        'end': _ymd(end),
        if (plannedBudget != null) 'budgetMinor': plannedBudget!.minorUnits,
        if (plannedBudget != null) 'currency': plannedBudget!.currencyCode,
        'createdAt': createdAt.toIso8601String(),
        if (goalId != null) 'goalId': goalId,
        if (travelers > 1) 'travelers': travelers,
        if (sharedAt != null) 'sharedAt': sharedAt!.toIso8601String(),
        if (level != null) 'level': level!.name,
        if (split != null)
          'split': <String, int>{
            for (final MapEntry<TripItem, int> e in split!.entries)
              e.key.name: e.value,
          },
        if (fixed != null && fixed!.isNotEmpty)
          'fixed': <String, int>{
            for (final MapEntry<TripItem, int> e in fixed!.entries)
              e.key.name: e.value,
          },
        if (origin != null) 'from': origin,
        if (kind != TripKind.independent) 'kind': kind.name,
        if (agency != null) 'agency': agency,
        if (airline != null) 'airline': airline,
        if (hotel != null) 'hotel': hotel,
        if (localCurrency != null) 'local': localCurrency,
        if (localRate != null) 'localRate': localRate,
        if (rateBase != null) 'rateBase': rateBase,
        if (returnedOn != null) 'returnedOn': _ymd(returnedOn!),
        if (plannedEnd != null) 'plannedEnd': _ymd(plannedEnd!),
      };

  factory Trip.fromJson(Map<String, dynamic> j) {
    final DateTime start = _parseDay(j['start']);
    final DateTime end = _parseDay(j['end']);
    final TripKind kind = TripKind.values
            .where((TripKind k) => k.name == j['kind'])
            .firstOrNull ??
        TripKind.independent;
    return Trip(
      id: j['id'] as String,
      name: (j['name'] as String?) ?? '',
      destination: (j['destination'] as String?) ?? '',
      start: start,
      end: end.isBefore(start) ? start : end,
      plannedBudget: j['budgetMinor'] == null
          ? null
          : Money((j['budgetMinor'] as num).toInt(),
              (j['currency'] as String?) ?? 'USD'),
      createdAt: DateTime.tryParse((j['createdAt'] as String?) ?? '') ??
          DateTime(2026),
      goalId: j['goalId'] as String?,
      travelers: ((j['travelers'] as num?)?.toInt() ?? 1).clamp(1, 99),
      sharedAt: DateTime.tryParse((j['sharedAt'] as String?) ?? ''),
      level: TripLevel.values
          .where((TripLevel v) => v.name == j['level'])
          .firstOrNull,
      split: TripItems.parse(j['split'], kind),
      fixed: TripItems.parseFixed(j['fixed'], kind),
      origin: j['from'] as String?,
      kind: kind,
      agency: j['agency'] as String?,
      airline: j['airline'] as String?,
      hotel: j['hotel'] as String?,
      localCurrency: j['local'] as String?,
      localRate: (j['localRate'] as num?)?.toDouble(),
      rateBase: j['rateBase'] as String?,
      returnedOn: j['returnedOn'] == null ? null : _parseDay(j['returnedOn']),
      plannedEnd: j['plannedEnd'] == null ? null : _parseDay(j['plannedEnd']),
    );
  }

  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static DateTime _parseDay(Object? v) {
    final DateTime d =
        DateTime.tryParse((v as String?) ?? '') ?? DateTime(2026);
    return DateTime(d.year, d.month, d.day);
  }
}

enum TripStatus { upcoming, active, ended }

abstract final class TripMath {
  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  static TripStatus status(Trip t, DateTime now) {
    final DateTime today = _day(now);
    if (today.isBefore(t.start)) return TripStatus.upcoming;
    if (today.isAfter(t.end)) return TripStatus.ended;
    // Back home: "after the return" from the moment the user said so,
    // even on the last day.
    if (t.returnedOn != null) return TripStatus.ended;
    return TripStatus.active;
  }

  /// The day for "I'm back": today, the trip's last day becomes today if
  /// the return is early (the first planned last day is kept to undo).
  /// Only while the trip is under way.
  static Trip markReturned(Trip t, DateTime now) {
    final DateTime today = _day(now);
    final bool early = today.isBefore(t.end);
    return t.copyWith(
      returnedOn: today,
      end: early ? today : null,
      plannedEnd: early ? t.end : null,
    );
  }

  /// "I'm still travelling": back to the dates first planned.
  static Trip undoReturn(Trip t) =>
      t.copyWith(end: t.plannedEnd, clearReturn: true);

  /// "I'm still travelling" makes sense only until the planned last day.
  static bool canUndoReturn(Trip t, DateTime now) =>
      t.returnedOn != null && !_day(now).isAfter(t.plannedEnd ?? t.end);

  /// Days until it starts (0 on the first day).
  static int daysUntil(Trip t, DateTime now) =>
      t.start.difference(_day(now)).inDays;

  static bool covers(Trip t, DateTime date) {
    final DateTime d = _day(date);
    return !d.isBefore(t.start) && !d.isAfter(t.end);
  }

  /// The trip under way on [date] (the latest to start, if several).
  static Trip? activeOn(List<Trip> trips, DateTime date) {
    Trip? best;
    for (final Trip t in trips) {
      if (covers(t, date) && (best == null || t.start.isAfter(best.start))) {
        best = t;
      }
    }
    return best;
  }

  /// Under way and coming up, soonest first.
  static List<Trip> current(List<Trip> trips, DateTime now) =>
      trips.where((Trip t) => status(t, now) != TripStatus.ended).toList()
        ..sort((Trip a, Trip b) => a.start.compareTo(b.start));

  /// Over, most recent first.
  static List<Trip> past(List<Trip> trips, DateTime now) =>
      trips.where((Trip t) => status(t, now) == TripStatus.ended).toList()
        ..sort((Trip a, Trip b) => b.end.compareTo(a.end));

  static List<Transaction> expensesOf(Trip t, List<Transaction> txns) =>
      txns.where((Transaction x) => x.isExpense && x.tripId == t.id).toList();

  /// What its expenses add up to in [currency] (amounts with no value there
  /// are left out, as in every other total).
  static Money spent(Trip t, List<Transaction> txns, String currency) {
    int minor = 0;
    for (final Transaction x in expensesOf(t, txns)) {
      minor += x.inCurrency(currency)?.amount.minorUnits ?? 0;
    }
    return Money(minor, currency);
  }

  /// Where the user went or is going, most recent trip first, each place
  /// once (a catalog place in any language counts as one).
  /// Where the latest trip with one started from (to fill a new trip).
  static String? lastOrigin(List<Trip> trips) {
    Trip? last;
    for (final Trip t in trips) {
      if ((t.origin ?? '').isEmpty) continue;
      if (last == null || t.createdAt.isAfter(last.createdAt)) last = t;
    }
    return last?.origin;
  }

  static List<String> pastDestinations(List<Trip> trips,
      {DestinationCatalog? catalog, int max = 5}) {
    final List<Trip> byRecent = List<Trip>.of(trips)
      ..sort((Trip a, Trip b) => b.createdAt.compareTo(a.createdAt));
    final Set<String> seen = <String>{};
    final List<String> out = <String>[];
    for (final Trip t in byRecent) {
      final String text = t.destination.trim();
      if (text.isEmpty) continue;
      final String key = catalog?.byText(text)?.id ?? PlaceText.normalize(text);
      if (!seen.add(key)) continue;
      out.add(text);
      if (out.length == max) break;
    }
    return out;
  }
}

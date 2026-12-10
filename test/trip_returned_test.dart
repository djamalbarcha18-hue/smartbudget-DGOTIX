import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/features/trips/domain/trip.dart';

void main() {
  // The Istanbul case: 8 to 10 December, today is the 10th.
  Trip trip({int start = 8, int end = 10}) => Trip(
        id: 't1',
        name: 'Istanbul',
        destination: 'Istanbul',
        start: DateTime(2026, 12, start),
        end: DateTime(2026, 12, end),
        createdAt: DateTime(2026, 12, 1),
      );

  final DateTime evening10 = DateTime(2026, 12, 10, 21, 30);

  test('without "I\'m back", the last day is still a travel day', () {
    expect(TripMath.status(trip(), evening10), TripStatus.active);
    expect(TripMath.status(trip(), DateTime(2026, 12, 11, 0, 1)),
        TripStatus.ended);
  });

  test('"I\'m back" on the last day: after the return at once, same dates',
      () {
    final Trip back = TripMath.markReturned(trip(), evening10);
    expect(TripMath.status(back, evening10), TripStatus.ended);
    expect(back.end, DateTime(2026, 12, 10));
    expect(back.plannedEnd, isNull);
    expect(back.returnedOn, DateTime(2026, 12, 10));
  });

  test('an early return brings the last day forward and keeps the plan', () {
    final Trip back =
        TripMath.markReturned(trip(end: 12), DateTime(2026, 12, 9, 18));
    expect(back.end, DateTime(2026, 12, 9));
    expect(back.plannedEnd, DateTime(2026, 12, 12));
    expect(TripMath.status(back, DateTime(2026, 12, 9, 18)), TripStatus.ended);
    // Expenses after the return day are no longer part of the trip.
    expect(TripMath.covers(back, DateTime(2026, 12, 10)), isFalse);

    // "I'm still travelling" puts the plan back.
    expect(TripMath.canUndoReturn(back, DateTime(2026, 12, 10)), isTrue);
    final Trip again = TripMath.undoReturn(back);
    expect(again.end, DateTime(2026, 12, 12));
    expect(again.returnedOn, isNull);
    expect(again.plannedEnd, isNull);
    expect(TripMath.status(again, DateTime(2026, 12, 10)), TripStatus.active);
  });

  test('no undo once the planned last day has passed', () {
    final Trip back = TripMath.markReturned(trip(), evening10);
    expect(TripMath.canUndoReturn(back, evening10), isTrue);
    expect(TripMath.canUndoReturn(back, DateTime(2026, 12, 11)), isFalse);
  });

  test('the return survives saving and loading (and older trips load as before)',
      () {
    final Trip back =
        TripMath.markReturned(trip(end: 12), DateTime(2026, 12, 9));
    final Trip loaded = Trip.fromJson(back.toJson());
    expect(loaded.returnedOn, DateTime(2026, 12, 9));
    expect(loaded.plannedEnd, DateTime(2026, 12, 12));
    expect(loaded.end, DateTime(2026, 12, 9));

    final Trip old = Trip.fromJson(trip().toJson());
    expect(old.returnedOn, isNull);
    expect(old.plannedEnd, isNull);
    expect(trip().toJson().containsKey('returnedOn'), isFalse);
  });
}

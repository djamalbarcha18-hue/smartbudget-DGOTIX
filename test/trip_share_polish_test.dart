import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/features/trips/domain/trip_item.dart';
import 'package:smartbudget/features/trips/presentation/trip_share_card.dart';

void main() {
  test('share images drop ".00" on whole amounts only', () {
    expect(MoneyFormatter.format(const Money(324000, 'EUR')),
        endsWith('3,240.00'));
    expect(
        MoneyFormatter.format(const Money(324000, 'EUR'),
            trimWholeDecimals: true),
        endsWith('3,240'));
    // A real fraction keeps its decimals.
    expect(
        MoneyFormatter.format(const Money(324050, 'EUR'),
            trimWholeDecimals: true),
        endsWith('3,240.50'));
  });
  test('the card shows the six essentials in a fixed order', () {
    expect(TripShareCard.essentials, <TripItem>[
      TripItem.flights,
      TripItem.stay,
      TripItem.package,
      TripItem.food,
      TripItem.transport,
      TripItem.activities,
      TripItem.gifts,
    ]);
    // Internet, emergencies and the rest go under "Other".
    for (final TripItem i in <TripItem>[
      TripItem.connectivity,
      TripItem.emergency,
      TripItem.other,
    ]) {
      expect(TripShareCard.essentials, isNot(contains(i)));
    }
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:smartbudget/features/trips/domain/trip_rate.dart';

void main() {
  const Map<String, double> rates = <String, double>{
    'USD': 1,
    'EUR': 0.9,
    'DZD': 135,
    'TRY': 36,
  };

  test('a weak base is quoted per 1 local unit, without losing precision', () {
    final double r = TripRate.market('DZD', 'EUR', rates)!;
    expect(r, closeTo(1 / 150, 1e-12));
    expect(TripRate.inverted(r), isTrue);
    expect(TripRate.shown(r, inverted: true), 150);
    // 30 EUR is 4500 DZD (it was 3000 with the rate rounded to 0.01).
    expect(30 / TripRate.fromShown(150, inverted: true)!, closeTo(4500, 1e-6));
  });

  test('a strong base is quoted per 1 base unit', () {
    final double r = TripRate.market('EUR', 'TRY', rates)!;
    expect(TripRate.inverted(r), isFalse);
    expect(TripRate.shown(r, inverted: false), 40);
    expect(TripRate.fromShown(40, inverted: false), 40);
  });

  test('no rate, no figure', () {
    expect(TripRate.market('DZD', 'XXX', rates), isNull);
    expect(TripRate.fromShown(null, inverted: true), isNull);
    expect(TripRate.fromShown(0, inverted: true), isNull);
  });
}

import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/features/dashboard/presentation/home_month_card.dart';

void main() {
  // A budget of 1000.00 (minor units), half the month gone.
  MonthPace pace(int spent) => PaceReading.of(spent, 100000, 0.5).pace;

  test('the message follows the gap between spent and month shares', () {
    expect(pace(50000), MonthPace.onPace);
    expect(pace(54000), MonthPace.onPace); // 4 points ahead
    expect(pace(60000), MonthPace.slightlyFast); // 10 points
    expect(pace(70000), MonthPace.fast); // 20 points
    expect(pace(40000), MonthPace.under); // 10 points behind
    expect(pace(100001), MonthPace.over);
  });

  test('the gap is how far spending is from the plan today', () {
    expect(PaceReading.of(70000, 100000, 0.5).gap, 20000);
    expect(PaceReading.of(30000, 100000, 0.5).gap, -20000);
  });

  test('a past month is measured against the whole month', () {
    expect(PaceReading.of(90000, 100000, 1).pace, MonthPace.under);
    expect(PaceReading.of(98000, 100000, 1).pace, MonthPace.onPace);
  });
}

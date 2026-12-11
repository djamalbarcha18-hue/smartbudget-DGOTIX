import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';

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
}

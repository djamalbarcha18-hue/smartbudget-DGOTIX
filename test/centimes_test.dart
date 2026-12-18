import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/money/centimes.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/money/number_style.dart';

void main() {
  setUp(() {
    MoneyFormatter.style = NumberStyle.commaDot;
    Centimes.enabled.value = true;
  });

  test('from 10,000 DA: millions of centimes, up to two decimals', () {
    final CentimesReading r = Centimes.readMinor(4010000)!; // 40,100 DA
    expect(r.number, '4.01');
    expect(r.unit, CentimesUnit.million);
    expect(r.approx, isFalse);

    final CentimesReading one = Centimes.readMinor(1000000)!; // 10,000 DA
    expect(one.number, '1');
    expect(one.approx, isFalse);

    final CentimesReading round = Centimes.readMinor(4012500)!; // 40,125 DA
    expect(round.number, '4.01');
    expect(round.approx, isTrue);

    expect(Centimes.readMinor(125000000)!.number, '125'); // 1,250,000 DA
  });

  test('1,000 to 9,999 DA: thousands of centimes', () {
    final CentimesReading r = Centimes.readMinor(300000)!; // 3,000 DA
    expect(r.number, '300');
    expect(r.unit, CentimesUnit.thousand);
    expect(r.approx, isFalse);
    expect(Centimes.readMinor(312550)!.approx, isTrue); // 3,125.50 DA
  });

  test('small amounts have no reading; the sign is ignored', () {
    expect(Centimes.readMinor(99999), isNull); // 999.99 DA
    expect(Centimes.readMinor(-4010000)!.number, '4.01');
  });

  test('only the Algerian dinar, and only while the setting is on', () {
    expect(Centimes.read(const Money(4010000, 'DZD')), isNotNull);
    expect(Centimes.read(const Money(4010000, 'EUR')), isNull);
    Centimes.enabled.value = false;
    expect(Centimes.read(const Money(4010000, 'DZD')), isNull);
  });

  test('follows the number style', () {
    MoneyFormatter.style = NumberStyle.dotComma;
    expect(Centimes.readMinor(4010000)!.number, '4,01');
  });
}

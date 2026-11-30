// Readings of real receipts the scanner was tested on (Nov 2026), checked
// by the analyzer: no false warnings on a clean US receipt.
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/features/receipts/domain/invoice_analyzer.dart';
import 'package:smartbudget/features/receipts/domain/invoice_reading.dart';

final DateTime today = DateTime(2026, 11, 30);

Map<String, dynamic> aldi({String cc = 'US'}) => <String, dynamic>{
      'r': true,
      'inv': '135179',
      'dt': '2026-10-31',
      'cur': 'USD',
      'sym': r'$',
      'cc': cc,
      'sup': 'ALDI',
      'cus': '',
      'cat': 'طعام',
      'it': <Map<String, dynamic>>[
        for (final List<String> l in <List<String>>[
          <String>['Large Eggs', '1.66'],
          <String>['Large Eggs', '1.66'],
          <String>['100% Wheat Bread', '1.89'],
          <String>['100% Wheat Bread', '1.89'],
          <String>['Bananas LRW', '1.33'],
          <String>['Chunk Tuna Water', '0.95'],
          <String>['Chunk Tuna Water', '0.95'],
          <String>['Fuji Apples', '2.65'],
          <String>['Yellow Potatoes', '3.79'],
        ])
          <String, dynamic>{'n': l[0], 'q': '', 'u': '', 't': l[1], 'c': 0.95},
      ],
      'sub': '16.77',
      'dis': '',
      'tax': '0.00',
      'tot': '16.77',
      'paid': '16.77',
      // "AMOUNT DUE 16.77": the total, printed before payment.
      'due': '16.77',
    };

void main() {
  test('US "Amount due" repeating the total is not a balance mismatch', () {
    final InvoiceReading r = InvoiceAnalyzer.analyze(aldi(), today: today);
    expect(r.checks.issues, isNot(contains(InvoiceIssue.dueMismatch)));
    expect(r.total, 16.77);
  });

  test('a real balance left to pay is still checked', () {
    final Map<String, dynamic> raw = aldi()
      ..['paid'] = '10.00'
      ..['due'] = '5.00';
    final InvoiceReading r = InvoiceAnalyzer.analyze(raw, today: today);
    expect(r.checks.issues, contains(InvoiceIssue.dueMismatch));
  });

  test(r'"$" in a US store is USD with confidence: no currency check', () {
    final InvoiceReading r = InvoiceAnalyzer.analyze(aldi(), today: today);
    expect(r.currency, 'USD');
    expect(r.confidence.currency, greaterThanOrEqualTo(0.9));
  });

  test(r'"$" with no country stays to be checked', () {
    final InvoiceReading r = InvoiceAnalyzer.analyze(aldi(cc: ''), today: today);
    expect(r.confidence.currency, lessThan(0.9));
  });

  test(r'"$" in Canada, model unsure: CAD from the country', () {
    final Map<String, dynamic> raw = aldi(cc: 'CA')..['cur'] = '';
    final InvoiceReading r = InvoiceAnalyzer.analyze(raw, today: today);
    expect(r.currency, 'CAD');
  });
}

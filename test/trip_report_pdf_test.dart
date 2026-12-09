import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/reports/data/report_fonts.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/trips/data/trip_report_pdf.dart';
import 'package:smartbudget/features/trips/domain/trip.dart';
import 'package:smartbudget/features/trips/domain/trip_report.dart';
import 'package:smartbudget/features/trips/presentation/trip_report_export.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

void main() {
  setUpAll(() async => initializeDateFormatting());

  final DateTime start = DateTime(2026, 11, 3);
  final Trip trip = Trip(
    id: 't',
    name: 'Istanbul',
    destination: 'Istanbul',
    start: start,
    end: DateTime(2026, 11, 9),
    plannedBudget: Money(100000, 'EUR'),
    travelers: 2,
    createdAt: DateTime(2026),
    localCurrency: 'TRY',
  );
  List<Transaction> txns(int n) => <Transaction>[
        for (int i = 0; i < n; i++)
          Transaction(
            id: 'x$i',
            date: start.add(Duration(days: i % 7)),
            type: TransactionType.expense,
            category: 'المطاعم',
            description: i.isEven ? 'Dinner $i' : '',
            // Every other one paid in liras, saved with its euro value.
            amount: i.isEven ? Money(400000, 'TRY') : Money(2500, 'EUR'),
            baseAmount: i.isEven ? Money(10000, 'EUR') : null,
            tripId: 't',
            createdAt: DateTime(2026),
          ),
      ];

  pw.Font font(String path) =>
      pw.Font.ttf(ByteData.view(File(path).readAsBytesSync().buffer));

  TripPdfData data(AppLang lang, List<Transaction> list) {
    final AppLocalizations l = lookupAppLocalizations(Locale(lang.code));
    final TripReport r =
        TripReport.of(trip, list, DateTime(2026, 12, 9), currency: 'EUR');
    return tripPdfData(
      l: l,
      lang: lang,
      locale: lang.code,
      place: 'Istanbul',
      dates: '3 – 9 Nov 2026',
      r: r,
      txns: list,
      now: DateTime(2026, 12, 9),
    );
  }

  test('the report: totals, items and every expense, with the rate', () {
    final TripPdfData d = data(AppLang.en, txns(4));
    expect(d.expenses, hasLength(4));
    expect(d.headValue, 'In EUR');
    final TripPdfExpense lira = d.expenses.first;
    expect(lira.paid, contains('TRY'));
    expect(lira.value, contains('EUR'));
    expect(lira.rate, '1 EUR = 40.0000 TRY');
    expect(d.expenses[1].rate, isNull);
    // 2 × 100 + 2 × 25 = 250 EUR spent of 1000.
    expect(d.summary.map((TripPdfLine x) => x.$2).join(' '),
        allOf(contains('1,000.00 EUR'), contains('250.00 EUR')));
    expect(d.details, contains('2'));
    expect(d.qrLink, isNotEmpty);
    expect(d.isRtl, isFalse);
    expect(data(AppLang.ar, txns(1)).isRtl, isTrue);
  });

  for (final AppLang lang in <AppLang>[AppLang.ar, AppLang.en, AppLang.ur]) {
    test('builds in ${lang.code}, long lists over several pages', () async {
      final ReportFontSet f = ReportFonts.forLanguage(lang);
      final Uint8List one = await TripReportPdf.build(
        data(lang, txns(3)),
        base: font(f.base),
        bold: font(f.bold),
        fallback: <pw.Font>[for (final String p in f.fallback) font(p)],
      );
      expect(String.fromCharCodes(one.take(5)), '%PDF-');
      final Uint8List many = await TripReportPdf.build(
        data(lang, txns(120)),
        base: font(f.base),
        bold: font(f.bold),
        fallback: <pw.Font>[for (final String p in f.fallback) font(p)],
      );
      expect(String.fromCharCodes(many.take(5)), '%PDF-');
      expect(many.length, greaterThan(one.length));
    });
  }
}

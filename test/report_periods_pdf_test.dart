/// The four report lengths, built end to end — real figures, the real
/// document, the real fonts — into PDF bytes, in the languages most of the
/// app's readers use, with and without the written analysis.
///
/// What each length holds is checked in report_document_test.dart; this
/// checks that every combination lays out.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/budget/domain/budget_target.dart';
import 'package:smartbudget/features/debts/domain/debt_calculator.dart';
import 'package:smartbudget/features/financial_health/domain/health_engine.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/reports/data/report_document.dart';
import 'package:smartbudget/features/reports/data/report_fonts.dart';
import 'package:smartbudget/features/reports/data/report_pdf.dart';
import 'package:smartbudget/features/reports/domain/report_figures.dart';
import 'package:smartbudget/features/reports/domain/report_period.dart';
import 'package:smartbudget/features/reports/domain/report_range.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

const String _cur = 'EUR';
Money _m(int major) => Money(major * 100, _cur);

/// A year with something in every month, one month in deficit.
final List<Transaction> _year = <Transaction>[
  for (int month = 1; month <= 12; month++) ...<Transaction>[
    Transaction(
      id: 'in-$month',
      date: DateTime(2026, month, 3),
      category: 'راتب أساسي',
      amount: _m(3000),
      type: TransactionType.income,
      createdAt: DateTime(2026, month, 3),
    ),
    for (final (String c, int v) in <(String, int)>[
      ('السكن', 900),
      ('الطعام', month == 5 ? 2900 : 600),
      ('النقل', 250),
      ('الصحة', 120),
      ('التعليم', 80),
      ('الترفيه', 60),
      ('الملابس', 40),
    ])
      Transaction(
        id: 'out-$month-$c',
        date: DateTime(2026, month, 9),
        category: c,
        amount: _m(v),
        type: TransactionType.expense,
        createdAt: DateTime(2026, month, 9),
      ),
  ],
];

ReportFigures _figures(ReportPeriod period, int sub) => ReportFigures.build(
      range: ReportRange(period: period, year: 2026, sub: sub),
      currency: _cur,
      transactions: _year,
      budgets: <BudgetTarget>[
        for (int month = 1; month <= 12; month++)
          BudgetTarget(
            id: 'b-$month',
            category: 'الطعام',
            month: month,
            year: 2026,
            planned: _m(700),
            createdAt: DateTime(2026),
          ),
      ],
      debts: const DebtSummary(
        owedToMe: Money(50000, _cur),
        owedByMe: Money(120000, _cur),
        net: Money(-70000, _cur),
        openCount: 2,
      ),
      healthScore: 68,
      risks: const <HealthRisk>[HealthRisk(RiskKind.noEmergencyBuffer)],
      goals: <Goal>[
        Goal(
          id: 'g1',
          name: 'Car',
          target: _m(8000),
          saved: _m(3000),
          createdAt: DateTime(2026),
        ),
      ],
    );

Future<Uint8List> _pdf(AppLang lang, ReportPeriod period, int sub,
    {String? insight}) async {
  final ReportPdfData data = ReportDocument.build(
    figures: _figures(period, sub),
    l: lookupAppLocalizations(Locale(lang.code)),
    lang: lang,
    now: DateTime(2026, 12, 7),
    logoSvg: File('assets/brand/dgotix-logo.svg').readAsStringSync(),
    insight: insight,
  );
  final ReportFontSet faces = ReportFonts.forLanguage(lang, currencySymbol: '€');
  pw.Font open(String path) =>
      pw.Font.ttf(ByteData.view(File(path).readAsBytesSync().buffer));
  return ReportPdfBuilder.build(
    data,
    base: open(faces.base),
    bold: open(faces.bold),
    fallback: <pw.Font>[for (final String p in faces.fallback) open(p)],
  );
}

void main() {
  const List<AppLang> langs = <AppLang>[
    AppLang.ar,
    AppLang.en,
    AppLang.fr,
    AppLang.ur,
    AppLang.fa,
    AppLang.tr,
    AppLang.ru,
    AppLang.de,
  ];
  const List<(ReportPeriod, int)> periods = <(ReportPeriod, int)>[
    (ReportPeriod.monthly, 1), // January: compared with an empty December
    (ReportPeriod.monthly, 5), // the deficit month
    (ReportPeriod.quarterly, 2),
    (ReportPeriod.halfYearly, 1),
    (ReportPeriod.yearly, 1),
  ];

  for (final AppLang lang in langs) {
    group(lang.code, () {
      for (final (ReportPeriod p, int sub) in periods) {
        test('${p.name} $sub', () async {
          final Uint8List bytes = await _pdf(lang, p, sub);
          expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
          expect(bytes.length, greaterThan(4000));
        });
      }
      test('with the written analysis on its own page', () async {
        final Uint8List plain = await _pdf(lang, ReportPeriod.monthly, 3);
        final Uint8List withAi = await _pdf(lang, ReportPeriod.monthly, 3,
            insight: 'You spent 2,450 of 3,000.\nHousing is 37%.');
        expect(String.fromCharCodes(withAi.take(5)), '%PDF-');
        expect(withAi.length, greaterThan(plain.length));
      });
    });
  }
}

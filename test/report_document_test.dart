/// The whole page, built the way the app builds it: real figures, real
/// translations, real category names. What the reader sees is decided here,
/// so this is where it is checked.
library;

import 'dart:io';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/budget/domain/budget_target.dart';
import 'package:smartbudget/features/debts/domain/debt_calculator.dart';
import 'package:smartbudget/features/financial_health/domain/health_engine.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/reports/data/report_document.dart';
import 'package:smartbudget/features/reports/data/report_pdf.dart';
import 'package:smartbudget/features/reports/domain/report_figures.dart';
import 'package:smartbudget/features/reports/domain/report_period.dart';
import 'package:smartbudget/features/reports/domain/report_range.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

const String _cur = 'DZD';
Money _m(int major) => Money(major * 100, _cur);

Transaction _t(int year, int month, int major, TransactionType type,
        String category) =>
    Transaction(
      id: '$year-$month-$category-$major',
      date: DateTime(year, month, 12),
      category: category,
      amount: _m(major),
      type: type,
      createdAt: DateTime(year, month, 12),
    );

final List<Transaction> _txns = <Transaction>[
  _t(2025, 12, 80000, TransactionType.income, 'راتب أساسي'),
  _t(2025, 12, 71000, TransactionType.expense, 'الطعام'),
  _t(2026, 1, 70000, TransactionType.income, 'راتب أساسي'),
  _t(2026, 1, 15000, TransactionType.income, 'عمل حر'),
  _t(2026, 1, 25000, TransactionType.expense, 'السكن'),
  _t(2026, 1, 20000, TransactionType.expense, 'الطعام'),
  _t(2026, 1, 17900, TransactionType.expense, 'النقل'),
];

ReportFigures _figures({
  ReportPeriod period = ReportPeriod.monthly,
  int sub = 1,
  int year = 2026,
  List<Transaction>? transactions,
  List<BudgetTarget> budgets = const <BudgetTarget>[],
  DebtSummary? debts,
  double? health,
  List<HealthRisk> risks = const <HealthRisk>[],
}) =>
    ReportFigures.build(
      range: ReportRange(period: period, year: year, sub: sub),
      currency: _cur,
      transactions: transactions ?? _txns,
      budgets: budgets,
      debts: debts,
      healthScore: health,
      risks: risks,
    );

ReportPdfData _doc(
  AppLang lang, {
  ReportFigures? figures,
  String? insight,
}) =>
    ReportDocument.build(
      figures: figures ?? _figures(),
      l: lookupAppLocalizations(Locale(lang.code)),
      lang: lang,
      now: DateTime(2026, 11, 3),
      insight: insight,
    );

void main() {
  group('the page, in the reader\'s language', () {
    test('Arabic reads right to left and names its own month', () {
      final ReportPdfData d = _doc(AppLang.ar);
      expect(d.isRtl, isTrue);
      expect(d.subtitle, contains('يناير'));
      expect(d.subtitle, contains('2026'));
      expect(d.generatedLabel, contains('نوفمبر'));
      expect(d.kpis.first.label, 'إجمالي الدخل');
      expect(d.comparisonTitle, 'مقارنة بالفترة السابقة');
      expect(d.topTitle, 'أكبر فئات الإنفاق');
    });

    test('English reads left to right with the same figures', () {
      final ReportPdfData d = _doc(AppLang.en);
      expect(d.isRtl, isFalse);
      expect(d.subtitle, contains('January'));
      expect(d.generatedLabel, contains('November'));
      expect(d.kpis.first.label, 'Total Income');
      expect(d.kpis.first.value, _doc(AppLang.ar).kpis.first.value,
          reason: 'the language changes the words, never the money');
    });

    test('French and Turkish come through their own translations', () {
      expect(
          _doc(AppLang.fr).comparisonTitle, 'Comparé à la période précédente');
      expect(_doc(AppLang.tr).topTitle, 'En büyük harcama kategorileri');
      expect(_doc(AppLang.fr).subtitle, contains('janvier'));
    });

    test('categories are named, never shown as their keys', () {
      final ReportPdfData ar = _doc(AppLang.ar);
      final ReportPdfData en = _doc(AppLang.en);
      // Categories are stored under their Arabic names; every other
      // language reads them through the catalogue.
      expect(en.expenses.map((ReportRow r) => r.label),
          containsAll(<String>['Housing', 'Groceries', 'Transport']));
      expect(ar.expenses.map((ReportRow r) => r.label),
          containsAll(<String>['السكن', 'الطعام', 'النقل']));
      expect(en.income.first.label, 'Base salary');
    });

    test('a quarter, a half and a year each name themselves', () {
      String sub(ReportPeriod p, int s) =>
          _doc(AppLang.en, figures: _figures(period: p, sub: s)).subtitle;
      expect(sub(ReportPeriod.quarterly, 1), contains('Q1'));
      expect(sub(ReportPeriod.halfYearly, 2), isNotEmpty);
      expect(sub(ReportPeriod.yearly, 1), contains('2026'));
      expect(sub(ReportPeriod.yearly, 1), isNot(contains('—')),
          reason: 'a year has no sub-period to name');
    });
  });

  group('what the page shows', () {
    test('the four headline figures, in order', () {
      final ReportPdfData d = _doc(AppLang.en);
      expect(d.kpis.length, 4);
      expect(d.kpis[0].value, contains('85'));
      expect(d.kpis[1].value, contains('62'));
      expect(d.kpis[3].value, contains('26'));
    });

    test('the comparison carries both periods and the move', () {
      final ReportPdfData d = _doc(AppLang.en);
      expect(d.hasComparison, isTrue);
      expect(d.comparison.length, 4);
      final ReportComparisonRow income = d.comparison.first;
      expect(income.before, contains('80'));
      expect(income.change, '+6.3%');
      expect(income.up, isTrue);
    });

    test('spending less is shown as the good direction', () {
      final ReportComparisonRow expenses = _doc(AppLang.en).comparison[1];
      expect(expenses.change, startsWith('-'));
      expect(expenses.up, isTrue, reason: 'down is up, for spending');
    });

    test('the savings rate moves in points, not in percent of a percent', () {
      final ReportComparisonRow rate = _doc(AppLang.en).comparison[3];
      // 11.25% -> 26.0%, which is 14.75 points.
      expect(rate.change, contains('14.8'));
      expect(rate.change, contains('pts'));
    });

    test('a move too small to print is not shown as a direction', () {
      // January 2026 against a December with the same figures to a decimal:
      // the page must not read "-0.0" in red.
      final ReportPdfData d = _doc(
        AppLang.en,
        figures: _figures(transactions: <Transaction>[
          _t(2025, 12, 80000, TransactionType.income, 'راتب أساسي'),
          _t(2025, 12, 60000, TransactionType.expense, 'الطعام'),
          _t(2026, 1, 80001, TransactionType.income, 'راتب أساسي'),
          _t(2026, 1, 60001, TransactionType.expense, 'الطعام'),
        ]),
      );
      for (final ReportComparisonRow r in d.comparison) {
        expect(r.change, isNot(startsWith('-0.0')), reason: r.label);
      }
      expect(d.comparison.last.change, isNot(contains('-')));
      expect(d.comparison.last.up, isNull, reason: 'flat is not a direction');
    });

    test('a first period says so instead of showing an empty table', () {
      final ReportPdfData d =
          _doc(AppLang.en, figures: _figures(year: 2025, sub: 12));
      expect(d.comparison, isEmpty);
      expect(d.hasComparison, isTrue, reason: 'the line is still printed');
      expect(d.noComparisonLabel, 'No earlier period to compare with');
    });

    test('a month is charted beside the one before it', () {
      final ReportPdfData d = _doc(AppLang.en);
      expect(d.trend.length, 2);
      expect(d.hasTrend, isTrue);
      expect(d.trend.first.label, 'Dec',
          reason: 'January is set beside December of the year before');
      expect(d.trend.first.income, 8000000);
      expect(d.trend.last.income, 8500000);
      expect(d.trend.last.expense, 6290000);
      expect(d.trend.last.net, 8500000 - 6290000,
          reason: 'the blue bar is the month\'s own left-over');
      expect(d.hasMonths, isFalse, reason: 'a month has no month table');
    });

    test('the year chart is twelve months of real totals', () {
      final ReportPdfData d =
          _doc(AppLang.en, figures: _figures(period: ReportPeriod.yearly));
      expect(d.trend.length, 12);
      expect(d.hasTrend, isTrue);
      expect(d.trend.first.income, 8500000);
      expect(d.trend.first.expense, 6290000);
      expect(d.trend.last.income, 0, reason: 'December 2025 is another year');
      expect(d.trendHeight, greaterThan(_doc(AppLang.en).trendHeight));
    });

    test('a quarter charts and lists only its own three months', () {
      final ReportPdfData d = _doc(AppLang.en,
          figures: _figures(period: ReportPeriod.quarterly));
      expect(d.trend.length, 3);
      expect(d.months.length, 3);
      expect(d.months.first.label, 'January');
      expect(d.months.first.income, contains('85'));
      expect(d.months.first.savedSoFar, isNull,
          reason: 'the running total is for a half and a year');
      expect(d.monthsHeaders.length, 4);
      expect(d.months[1].deficit, isFalse);
    });

    test('a half-year adds what was saved so far', () {
      final ReportPdfData d = _doc(AppLang.en,
          figures: _figures(period: ReportPeriod.halfYearly));
      expect(d.months.length, 6);
      expect(d.monthsHeaders.length, 5);
      expect(d.months.first.savedSoFar, contains('22'));
      expect(d.months.last.savedSoFar, d.months.first.savedSoFar,
          reason: 'nothing recorded after January');
    });

    test('the comparison names both periods and the change', () {
      final ReportPdfData d = _doc(AppLang.en);
      expect(d.comparisonHeaders,
          <String>['January 2026', 'December 2025', 'Change']);
      expect(_doc(AppLang.ar).comparisonHeaders.first, contains('يناير'));
    });

    test('the period is the headline', () {
      expect(_doc(AppLang.en).headline, 'January 2026');
      expect(_doc(AppLang.ar).headline, contains('يناير'));
      expect(
          _doc(AppLang.en, figures: _figures(period: ReportPeriod.yearly))
              .headline,
          '2026');
      expect(
          _doc(AppLang.en, figures: _figures(period: ReportPeriod.quarterly))
              .headline,
          contains('Q1'));
    });

    test('the chart says which colour is which, in the page\'s language', () {
      expect(_doc(AppLang.en).trendLegend,
          <String>['Total Income', 'Total Expenses', 'Left over']);
      expect(_doc(AppLang.ar).trendLegend.first, 'إجمالي الدخل');
    });

    test('the largest categories are bars against the largest', () {
      final ReportPdfData d = _doc(AppLang.en);
      expect(d.hasTop, isTrue);
      expect(d.top.first.ratio, 1.0);
      expect(d.top.length, 3);
      expect(d.top[1].ratio, closeTo(20000 / 25000, 1e-9));
      // Sorted, largest first.
      expect(d.top[1].ratio, lessThan(d.top[0].ratio));
      // Each carries its share of all spending: 25,000 of 62,900.
      expect(d.top.first.share, '40%');
    });

    test('a month shows its top three; the rest are one "other" line', () {
      final ReportPdfData d = _doc(AppLang.en,
          figures: _figures(transactions: <Transaction>[
            ..._txns,
            _t(2026, 1, 3000, TransactionType.expense, 'الصحة'),
            _t(2026, 1, 1000, TransactionType.expense, 'التعليم'),
          ]));
      expect(d.top.length, 4);
      expect(d.top.last.label, 'Remaining categories');
      expect(d.top.last.value, contains('4,000'));
      expect(d.showExpenseTable, isFalse,
          reason: 'the bars already carry every amount');
    });

    test('the year shows every category, without repeating them', () {
      final ReportPdfData few =
          _doc(AppLang.en, figures: _figures(period: ReportPeriod.yearly));
      expect(few.top.length, 3);
      expect(few.showExpenseTable, isFalse,
          reason: 'all three are already in the bars');
      final ReportPdfData many = _doc(AppLang.en,
          figures: _figures(period: ReportPeriod.yearly, transactions: <Transaction>[
            ..._txns,
            for (int i = 0; i < 9; i++)
              _t(2026, 2, 100 + i, TransactionType.expense, 'extra $i'),
          ]));
      expect(many.top.length, 11, reason: 'ten bars and one "other" line');
      expect(many.showExpenseTable, isTrue);
    });
  });

  group('the panels appear only when there is something to show', () {
    test('no budget, no debts, no score: no panels at all', () {
      expect(_doc(AppLang.en).panels, isEmpty);
    });

    test('a budget brings its plan, its spend and a meter', () {
      final ReportPdfData d = _doc(
        AppLang.en,
        figures: _figures(budgets: <BudgetTarget>[
          BudgetTarget(
            id: 'b',
            year: 2026,
            month: 1,
            category: 'السكن',
            planned: _m(30000),
            createdAt: DateTime(2026, 1, 1),
          ),
        ]),
      );
      expect(d.panels.length, 1);
      final ReportPanel p = d.panels.first;
      expect(p.title, 'Budget');
      expect(p.rows.map((ReportRow r) => r.label),
          <String>['Planned', 'Spent', 'Left']);
      expect(p.meter, closeTo(25000 / 30000, 1e-9));
      expect(p.overMeter, isFalse);
      expect(p.meterLabel, contains('1'), reason: 'one budgeted category');
    });

    test('a budget already overspent is marked as overspent', () {
      final ReportPdfData d = _doc(
        AppLang.en,
        figures: _figures(budgets: <BudgetTarget>[
          BudgetTarget(
            id: 'b',
            year: 2026,
            month: 1,
            category: 'السكن',
            planned: _m(10000),
            createdAt: DateTime(2026, 1, 1),
          ),
        ]),
      );
      expect(d.panels.first.overMeter, isTrue);
      // The meter is clamped by the drawing, but the figure stays true.
      expect(d.panels.first.meter, greaterThan(1));
    });

    const DebtSummary someDebts = DebtSummary(
      owedToMe: Money(1000000, _cur),
      owedByMe: Money(2500000, _cur),
      net: Money(-1500000, _cur),
      openCount: 2,
    );

    test('debts and the health score each bring their own panel', () {
      final ReportPdfData d = _doc(
        AppLang.en,
        figures: _figures(
            period: ReportPeriod.yearly, debts: someDebts, health: 72.4),
      );
      expect(d.panels.length, 2);
      expect(d.panels[0].title, 'Debts & Loans');
      expect(d.panels[1].rows.first.value, '72/100');
      expect(d.panels[1].meter, closeTo(0.724, 1e-9));
    });

    test('a month stays simple: no debts, no health score', () {
      final ReportPdfData d = _doc(AppLang.en,
          figures: _figures(debts: someDebts, health: 72.4));
      expect(d.panels, isEmpty);
    });

    test('a quarter has the debts in brief, but no health score', () {
      final ReportPdfData d = _doc(AppLang.en,
          figures: _figures(
              period: ReportPeriod.quarterly, debts: someDebts, health: 72.4));
      expect(d.panels.map((ReportPanel p) => p.title),
          <String>['Debts & Loans']);
    });

    test('a half-year adds the health score', () {
      final ReportPdfData d = _doc(AppLang.en,
          figures: _figures(
              period: ReportPeriod.halfYearly, debts: someDebts, health: 72.4));
      expect(d.panels.length, 2);
    });

    test('no score is printed when there was too little data to score', () {
      final ReportPdfData d = _doc(AppLang.en,
          figures: _figures(period: ReportPeriod.yearly));
      expect(d.panels, isEmpty);
    });
  });

  group('the summary sentence', () {
    test('says how much was kept, against the period before', () {
      // January: 85,000 in, 62,900 out — 26% kept; December kept 11%.
      final ReportPdfData d = _doc(AppLang.en);
      expect(d.summary, startsWith('You kept 26% of your income'));
      expect(d.summary, contains('Better than the period before (11%)'));
      expect(d.summaryWarning, isFalse);
      expect(_doc(AppLang.ar).summary, contains('ادّخرت'));
    });

    test('a period that spent more than it earned says by how much', () {
      final ReportPdfData d = _doc(AppLang.en,
          figures: _figures(transactions: <Transaction>[
            _t(2026, 1, 10000, TransactionType.income, 'راتب أساسي'),
            _t(2026, 1, 13000, TransactionType.expense, 'السكن'),
          ]));
      expect(d.summary, contains('3,000'));
      expect(d.summary, contains('more than you earned'));
      expect(d.summaryWarning, isTrue);
    });

    test('spending with no income is said plainly', () {
      final ReportPdfData d = _doc(AppLang.en,
          figures: _figures(transactions: <Transaction>[
            _t(2026, 1, 5000, TransactionType.expense, 'السكن'),
          ]));
      expect(d.summary, contains('no income recorded'));
    });

    test('an empty period has no summary', () {
      expect(
          _doc(AppLang.en,
                  figures: _figures(sub: 7, transactions: const <Transaction>[]))
              .summary,
          isNull);
    });

    test('every language has every sentence', () {
      for (final AppLang lang in AppLang.values) {
        expect(_doc(lang).summary?.trim(), isNotEmpty, reason: lang.code);
      }
    });
  });

  test('the last page carries the code to the site, in the page\'s language',
      () {
    final ReportPdfData en = _doc(AppLang.en);
    expect(en.hasQr, isTrue);
    expect(en.qrLink, startsWith('https://dgotix.com'));
    expect(en.qrNote, contains('SmartBudget'));
    expect(_doc(AppLang.ar).qrNote, contains('امسح'));
  });

  group('giving, in the yearly report', () {
    final List<Transaction> gave = <Transaction>[
      ..._txns,
      _t(2026, 3, 2125, TransactionType.expense, 'زكاة'),
      _t(2026, 4, 1000, TransactionType.expense, 'صدقة وتبرّعات'),
    ];
    ReportFigures year({bool islamic = true}) => ReportFigures.build(
          range: const ReportRange(
              period: ReportPeriod.yearly, year: 2026, sub: 1),
          currency: _cur,
          transactions: gave,
          budgets: const <BudgetTarget>[],
          islamic: islamic,
        );

    test('names zakat and charity, and their share of income', () {
      final ReportPdfData d = _doc(AppLang.en, figures: year());
      expect(d.givingTitle, 'Zakat & charity');
      expect(d.giving.map((ReportRow r) => r.label),
          <String>['Zakat', 'Charity & donations', 'Share of your income']);
      // 3,125 of 85,000.
      expect(d.giving.last.value, '3.7%');
      expect(_doc(AppLang.ar, figures: year()).givingTitle, 'الزكاة والصدقات');
    });

    test('with the Islamic features off, it speaks only of giving', () {
      final ReportPdfData d =
          _doc(AppLang.en, figures: year(islamic: false));
      expect(d.givingTitle, 'Giving');
      expect(d.giving.map((ReportRow r) => r.label),
          isNot(contains('Zakat')));
    });

    test('nothing given, nothing printed; shorter reports never show it', () {
      expect(
          _doc(AppLang.en, figures: _figures(period: ReportPeriod.yearly))
              .hasGiving,
          isFalse);
      expect(_doc(AppLang.en).hasGiving, isFalse);
    });
  });

  group('income sources', () {
    final List<Transaction> manySources = <Transaction>[
      ..._txns,
      _t(2026, 1, 9000, TransactionType.income, 'source a'),
      _t(2026, 1, 8000, TransactionType.income, 'source b'),
      _t(2026, 1, 7000, TransactionType.income, 'source c'),
    ];

    test('a short report keeps the largest three and sums the rest', () {
      final ReportPdfData d =
          _doc(AppLang.en, figures: _figures(transactions: manySources));
      expect(d.income.length, 4);
      expect(d.income.last.label, 'Remaining categories');
      // 8,000 + 7,000 = 15,000 for the two smallest sources.
      expect(d.income.last.value, contains('15,000'));
    });

    test('the year lists every source', () {
      final ReportPdfData d = _doc(AppLang.en,
          figures: _figures(
              period: ReportPeriod.yearly, transactions: manySources));
      expect(d.income.length, 5);
    });
  });

  group('the year, as a whole', () {
    test('names its best month for saving', () {
      final ReportPdfData d = _doc(AppLang.en,
          figures: _figures(
              period: ReportPeriod.yearly,
              transactions: <Transaction>[
                ..._txns,
                _t(2026, 3, 50000, TransactionType.income, 'راتب أساسي'),
                _t(2026, 3, 10000, TransactionType.expense, 'الطعام'),
              ]));
      expect(d.bestMonth, contains('March'));
      expect(d.bestMonth, contains('40,000'));
    });

    test('one active month is not a "best"', () {
      expect(
          _doc(AppLang.en, figures: _figures(period: ReportPeriod.yearly))
              .bestMonth,
          isNull);
    });

    test('shorter periods do not name one', () {
      expect(_doc(AppLang.en).bestMonth, isNull);
    });

    test('shows the goals, nearest to done first', () {
      final ReportFigures f = ReportFigures.build(
        range: const ReportRange(
            period: ReportPeriod.yearly, year: 2026, sub: 1),
        currency: _cur,
        transactions: _txns,
        budgets: const <BudgetTarget>[],
        goals: <Goal>[
          Goal(
            id: 'a',
            name: 'Car',
            target: _m(100000),
            saved: _m(25000),
            createdAt: DateTime(2026),
          ),
          Goal(
            id: 'b',
            name: 'Hajj',
            target: _m(50000),
            saved: _m(40000),
            createdAt: DateTime(2026),
          ),
        ],
      );
      final ReportPdfData d = _doc(AppLang.en, figures: f);
      expect(d.hasGoals, isTrue);
      expect(d.goals.first.name, 'Hajj');
      expect(d.goals.first.ratio, closeTo(0.8, 1e-9));
      expect(_doc(AppLang.en, figures: _figures()).hasGoals, isFalse,
          reason: 'goals belong to the year');
    });
  });

  group('what the figures warn about', () {
    test('an account with no risks gets no risk block', () {
      final ReportPdfData d = _doc(AppLang.en);
      expect(d.risks, isEmpty);
      expect(d.hasRisks, isFalse);
    });

    test('risks are left out of shorter reports and unscored years', () {
      const List<HealthRisk> r = <HealthRisk>[
        HealthRisk(RiskKind.negativeCashFlow),
      ];
      expect(_doc(AppLang.en, figures: _figures(health: 40, risks: r)).hasRisks,
          isFalse);
      expect(
          _doc(AppLang.en,
                  figures: _figures(period: ReportPeriod.yearly, risks: r))
              .hasRisks,
          isFalse,
          reason: 'too little data to score is too little to warn on');
    });

    test('each risk is stated in the report\'s language', () {
      final ReportFigures f = _figures(
          period: ReportPeriod.yearly,
          health: 40,
          risks: const <HealthRisk>[
            HealthRisk(RiskKind.negativeCashFlow),
            HealthRisk(RiskKind.highDebtToIncome),
          ]);
      final ReportPdfData en = _doc(AppLang.en, figures: f);
      expect(en.hasRisks, isTrue);
      expect(en.risks.length, 2);
      expect(en.risks.first, contains('spending more than you earn'));

      final ReportPdfData ar = _doc(AppLang.ar, figures: f);
      expect(ar.risks.first, isNot(en.risks.first));
      expect(ar.risksTitle, isNot(en.risksTitle));
    });

    test('every kind the engine can raise has a sentence', () {
      for (final RiskKind kind in RiskKind.values) {
        final ReportPdfData d = _doc(AppLang.en,
            figures: _figures(
                period: ReportPeriod.yearly,
                health: 40,
                risks: <HealthRisk>[HealthRisk(kind)]));
        expect(d.risks.single.trim(), isNotEmpty, reason: kind.name);
      }
    });

    test('the wording is the health screen\'s own, not a second opinion', () {
      final String screen = File(
              'lib/features/financial_health/presentation/financial_health_page.dart')
          .readAsStringSync();
      final String doc = File('lib/features/reports/data/report_document.dart')
          .readAsStringSync();
      for (final RiskKind kind in RiskKind.values) {
        final String key = 'RiskKind.${kind.name} =>';
        expect(screen.contains(key), isTrue, reason: kind.name);
        expect(doc.contains(key), isTrue, reason: kind.name);
      }
    });
  });

  group('money the totals could not include', () {
    ReportPdfData withForeign(AppLang lang) => _doc(
          lang,
          figures: _figures(transactions: <Transaction>[
            ..._txns,
            Transaction(
              id: 'eur-no-rate',
              date: DateTime(2026, 1, 20),
              category: 'السكن',
              amount: const Money(10000, 'EUR'),
              type: TransactionType.expense,
              createdAt: DateTime(2026, 1, 20),
            ),
          ]),
        );

    test('an ordinary report says nothing, because nothing was left out', () {
      expect(_doc(AppLang.en).excludedNote, isNull);
    });

    test('a record with no recorded rate is named on the page', () {
      final ReportPdfData d = withForeign(AppLang.en);
      expect(d.excludedNote, isNotNull);
      expect(d.excludedNote, contains('EUR'));
      expect(d.excludedNote, contains('1'));
    });

    test('the note is in the report\'s own language', () {
      expect(withForeign(AppLang.ar).excludedNote, contains('سعر صرف'));
      expect(withForeign(AppLang.fr).excludedNote, contains('taux de change'));
    });

    test('the totals themselves are unchanged by it', () {
      // The valued records still add up exactly as before; only the note
      // is new.
      expect(withForeign(AppLang.en).kpis[1].value,
          _doc(AppLang.en).kpis[1].value);
    });
  });

  group('the written analysis', () {
    test('is absent unless one was written', () {
      final ReportPdfData d = _doc(AppLang.en);
      expect(d.hasInsight, isFalse);
      expect(d.insightTitle, isNull);
    });

    test('brings its own heading when it is there', () {
      final ReportPdfData d = _doc(AppLang.ar, insight: 'الإنفاق 74%.');
      expect(d.hasInsight, isTrue);
      expect(d.insightTitle, 'قراءة في أرقامك');
    });

    test('is asked for under the same period label the page prints', () {
      final ReportFigures f = _figures();
      final String label = ReportDocument.periodText(
          f, lookupAppLocalizations(const Locale('ar')), AppLang.ar);
      expect(_doc(AppLang.ar, figures: f).subtitle, label);
    });
  });

  test('an empty period still produces a complete page', () {
    final ReportPdfData d = _doc(AppLang.ar,
        figures: _figures(sub: 7, transactions: const <Transaction>[]));
    expect(d.kpis.length, 4);
    expect(d.income, isEmpty);
    expect(d.expenses, isEmpty);
    expect(d.top, isEmpty);
    expect(d.hasTop, isFalse);
    expect(d.hasTrend, isFalse, reason: 'no bars worth drawing');
    expect(d.emptyLabel, isNotEmpty);
  });

  group('a stronger report', () {
    test('the same period a year earlier gets its own column', () {
      final ReportPdfData d = _doc(AppLang.en,
          figures: _figures(transactions: <Transaction>[
            ..._txns,
            _t(2025, 1, 50000, TransactionType.income, 'راتب أساسي'),
            _t(2025, 1, 40000, TransactionType.expense, 'الطعام'),
          ]));
      expect(d.comparisonHeaders.length, 4);
      expect(d.comparisonHeaders.last, contains('January 2025'));
      // Income 85,000 against 50,000 a year before: +70.0%.
      expect(d.comparison.first.yearAgo, '+70.0%');
      expect(d.comparison.first.yearAgoUp, isTrue);
    });

    test('no year-ago column without a year-ago period', () {
      expect(_doc(AppLang.en).comparisonHeaders.length, 3);
      expect(_doc(AppLang.en).comparison.first.yearAgo, isNull);
    });

    test('each income source with its share and its move', () {
      final ReportPdfData d = _doc(AppLang.en,
          figures: _figures(transactions: <Transaction>[
            ..._txns,
            _t(2025, 12, 10000, TransactionType.income, 'عمل حر'),
          ]));
      // January: salary 70,000 and freelance 15,000 of 85,000.
      expect(d.income.first.share, '82%');
      expect(d.income[1].share, '18%');
      // Freelance 15,000 against 10,000 in December: +50.0%.
      expect(d.income[1].change, '+50.0%');
      expect(d.income[1].changeUp, isTrue);
    });

    test('a half-year says how many sources and the largest share', () {
      final ReportPdfData d = _doc(AppLang.en,
          figures: _figures(period: ReportPeriod.halfYearly));
      expect(d.incomeNote, contains('2 sources'));
      expect(d.incomeNote, contains('82%'));
    });

    test('a change from nothing is a dash, a huge one a multiple', () {
      final ReportPdfData d = _doc(AppLang.en,
          figures: _figures(transactions: <Transaction>[
            _t(2025, 12, 5000, TransactionType.income, 'راتب أساسي'),
            _t(2026, 1, 70000, TransactionType.income, 'راتب أساسي'),
            _t(2026, 1, 20000, TransactionType.expense, 'الطعام'),
          ]));
      // Income 70,000 against 5,000: fourteen times.
      expect(d.comparison[0].change, '×14.0');
      // No spending in December: nothing to measure the change against.
      expect(d.comparison[1].change, '—');
    });

    test('an empty month reads as a dash', () {
      final ReportPdfData d = _doc(AppLang.en,
          figures: _figures(period: ReportPeriod.quarterly));
      expect(d.months[1].income, '—');
    });

    test('the largest expenses, largest first', () {
      final ReportPdfData d = _doc(AppLang.en);
      expect(d.hasLargest, isTrue);
      expect(d.largest.length, 3);
      expect(d.largest.first.value, contains('25,000'));
      expect(d.largest.first.label, contains('12 Jan'));
    });
  });
}

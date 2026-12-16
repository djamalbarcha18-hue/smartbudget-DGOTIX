/// Turns the figures into the page the PDF builder lays out.
///
/// Every string the document shows is chosen here — titles, category names,
/// amounts, percentages, the date — in the report's own language. Keeping it
/// out of the widget means the whole document can be built in a test, for
/// every language, without a running app.
library;

import 'package:flutter/services.dart' show rootBundle;

import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/l10n/month_names.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/features/debts/domain/debt_calculator.dart';
import 'package:smartbudget/features/financial_health/domain/health_engine.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/goals/domain/goal_calculator.dart';
import 'package:smartbudget/features/reports/data/report_pdf.dart';
import 'package:smartbudget/features/reports/domain/report_figures.dart';
import 'package:smartbudget/features/reports/domain/report_links.dart';
import 'package:smartbudget/features/reports/domain/report_period.dart';
import 'package:smartbudget/features/reports/domain/report_range.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

abstract final class ReportDocument {
  /// The whole page, ready to lay out.
  ///
  /// [now] is passed in rather than read from the clock so a test can fix
  /// the date on the page. [insight] is the written analysis when the reader
  /// asked for one and it came back; null leaves that block out entirely.
  /// [compare] false (FREE, [Feature.performanceFull]) leaves out the
  /// comparison with the period before and a month's two-month chart.
  static ReportPdfData build({
    required ReportFigures figures,
    required AppLocalizations l,
    required AppLang lang,
    required DateTime now,
    String? logoSvg,
    String? insight,
    bool compare = true,
  }) {
    final FinanceSummary s = figures.summary;
    String money(Money m) => MoneyFormatter.format(m);

    // What each length of report holds. A month stays short and simple; the
    // longer the period, the more there is to compare and to assess:
    //
    //   monthly    figures, the month before, a small chart, top 3
    //   quarterly  + month by month, debts in brief
    //   half-year  + saved so far, the health score (when there is enough
    //              data to score)
    //   yearly     + best month, health risks, goals, the full expense list
    final ReportPeriod period = figures.range.period;
    final bool monthly = period == ReportPeriod.monthly;
    final bool yearly = period == ReportPeriod.yearly;
    final bool assessed = period == ReportPeriod.halfYearly || yearly;

    final List<MonthPoint> months = _rangeMonths(figures);

    return ReportPdfData(
      logoSvg: logoSvg,
      title: l.navReports,
      headline: headline(figures, l, lang),
      subtitle: periodText(figures, l, lang),
      generatedLabel: l.reportGeneratedOn(today(lang, now)),
      kpis: <ReportRow>[
        ReportRow(l.kpiTotalIncome, money(s.income)),
        ReportRow(l.kpiTotalExpenses, money(s.expense)),
        ReportRow(l.kpiNetProfit, money(s.net)),
        ReportRow(l.kpiSavingsRate, MoneyFormatter.percent(s.savingsRate)),
      ],
      summary: _summary(figures, l, money),
      summaryWarning: s.net.minorUnits < 0,
      excludedNote: figures.hasExcluded
          ? l.reportExcludedNote(
              figures.excludedCount,
              (figures.excludedCurrencies.toList()..sort()).join(' · '),
            )
          : null,
      comparisonTitle: compare ? l.reportVsPrevious : null,
      comparison: _comparison(figures, l, money),
      comparisonHeaders: figures.hasComparison
          ? <String>[
              _rangeLabel(figures.range, l, lang),
              _rangeLabel(figures.range.previous, l, lang),
              l.reportColChange,
              // The same period a year earlier, when there was one.
              if (figures.lastYear != null)
                l.reportColVsYearAgo(_rangeLabel(
                    ReportRange(
                        period: figures.range.period,
                        year: figures.range.year - 1,
                        sub: figures.range.sub),
                    l,
                    lang)),
            ]
          : const <String>[],
      noComparisonLabel: l.reportNoPrevious,
      panels: _panels(figures, l, money,
          debts: !monthly, health: assessed),
      trendTitle: l.sectionIncomeExpenseTrend,
      trend: monthly
          ? (compare ? _monthPair(figures, lang) : const <ReportTrendPoint>[])
          : <ReportTrendPoint>[
              for (final MonthPoint m in months)
                ReportTrendPoint(
                  MonthNames.short(lang: lang)[m.monthIndex],
                  m.income.minorUnits,
                  m.expense.minorUnits,
                  m.net.minorUnits,
                ),
            ],
      trendHeight: switch (period) {
        ReportPeriod.monthly => 70,
        ReportPeriod.quarterly => 62,
        ReportPeriod.halfYearly => 70,
        ReportPeriod.yearly => 100,
      },
      trendLegend: <String>[
        l.kpiTotalIncome,
        l.kpiTotalExpenses,
        l.kpiNetProfit,
      ],
      monthsTitle: monthly ? null : l.reportByMonth,
      monthsHeaders: monthly
          ? const <String>[]
          : <String>[
              l.reportColMonth,
              l.kpiTotalIncome,
              l.kpiTotalExpenses,
              l.kpiNetProfit,
              if (assessed) l.reportColSavedSoFar,
            ],
      months: monthly
          ? const <ReportMonthRow>[]
          : _monthRows(months, lang, money, running: assessed),
      bestMonth: yearly ? _bestMonth(months, l, lang, money) : null,
      // Risks belong to the full assessment, and only when the engine had
      // enough data to score: a warning drawn from too little is a guess.
      risksTitle: l.healthRisks,
      risks: yearly && figures.healthScore != null
          ? <String>[for (final HealthRisk r in figures.risks) _risk(r, l)]
          : const <String>[],
      largestTitle: l.reportLargestTitle,
      // Only with a few expenses to rank: one or two would repeat the
      // categories above them.
      largest: figures.largest.length < 3
          ? const <ReportRow>[]
          : <ReportRow>[
        for (final Transaction t in figures.largest)
          ReportRow(
            '${t.date.day} ${MonthNames.short(lang: lang)[t.date.month - 1]}'
            ' · ${Catalog.label(t.category, lang: lang)}'
            '${t.description.trim().isEmpty || t.description.trim() == t.category ? '' : ' — ${t.description.trim()}'}',
            money(t.amount),
          ),
      ],
      topTitle: l.reportTopCategories,
      // One category is 100% of the spending: a bar that says nothing.
      top: figures.expenses.length < 2
          ? const <ReportBar>[]
          : _top(figures, lang, money, l, count: _topCount(period)),
      givingTitle: yearly
          ? (figures.islamic ? l.reportGivingTitleIslamic : l.reportGivingTitle)
          : null,
      giving: yearly ? _giving(figures, lang, l, money) : const <ReportRow>[],
      goalsTitle: yearly ? l.sectionGoals : null,
      goals: yearly ? _goals(figures.goals, money) : const <ReportGoalRow>[],
      incomeTitle: l.reportIncomeByCategory,
      // A year lists every source; shorter reports the largest few and the
      // rest summed, so a long list does not push the page over.
      // Each source with its share of the income and its move against the
      // period before: where the money comes from, and what is growing.
      income: _incomeRows(figures, lang, l, all: yearly),
      incomeNote: assessed && figures.income.length >= 2
          ? l.reportIncomeSources(
              '${figures.income.length}',
              '${(figures.income.first.amount.minorUnits * 100 / figures.summary.income.minorUnits).round()}%')
          : null,
      expenseTitle: l.reportExpenseByCategory,
      expenses: _rows(figures.expenses, lang),
      // The year's breakdown is every category: in the bars, and in the
      // full list only when there are more than the bars show.
      showExpenseTable:
          yearly && figures.expenses.length > _topCount(period),
      emptyLabel: l.emptyTransactionsMessage,
      footer: 'DGOTIX Analytics · SmartBudget',
      qrLink: kReportQrLink,
      renewalsTitle: monthly && figures.renewals.isNotEmpty
          ? l.reportRenewalsTitle(
              MonthNames.full(lang: lang)[figures.renewals.first.first.month - 1])
          : null,
      renewals: monthly
          ? _renewals(figures.renewals, lang, money)
          : const <ReportRow>[],
      qrNote: l.reportQrNote,
      isRtl: lang.rtl,
      insightTitle: insight == null ? null : l.reportInsightTitle,
      insight: insight,
    );
  }

  /// How many expense categories get their own bar; the rest share one
  /// "other" line. A month stays short; a year shows nearly all of them.
  static int _topCount(ReportPeriod p) => switch (p) {
        ReportPeriod.monthly => 3,
        ReportPeriod.quarterly => 3,
        ReportPeriod.halfYearly => 4,
        ReportPeriod.yearly => 10,
      };

  /// The figures in one or two plain sentences: how much of the income was
  /// kept (or by how much spending passed it), then how that compares with
  /// the period before. Built from the same summary the cards print, so the
  /// sentence and the numbers cannot disagree. Null for an empty period.
  static String? _summary(
      ReportFigures f, AppLocalizations l, String Function(Money) money) {
    final FinanceSummary s = f.summary;
    final int income = s.income.minorUnits;
    final int expense = s.expense.minorUnits;
    if (income == 0 && expense == 0) return null;

    if (income == 0) {
      return l.reportSummaryNoIncome(money(s.expense));
    }
    if (s.net.minorUnits < 0) {
      return l.reportSummaryOverspent(money(
          Money(-s.net.minorUnits, s.net.currencyCode)));
    }

    final String first =
        l.reportSummarySaved(MoneyFormatter.percent(s.savingsRate, decimals: 0));
    final FinanceSummary? was = f.previous;
    // A comparison only means something against a period that had income
    // to keep a share of.
    if (was == null || was.income.minorUnits == 0) return first;
    final double points = (s.savingsRate - was.savingsRate) * 100;
    final String before =
        MoneyFormatter.percent(was.savingsRate, decimals: 0);
    final String second = points.abs() < 1
        ? l.reportSummarySame
        : points > 0
            ? l.reportSummaryBetter(before)
            : l.reportSummaryWorse(before);
    return '$first $second';
  }

  /// Next month's subscription charges: the service, then the day (or how
  /// many times, for a weekly plan) and the amount. Six at most, soonest
  /// first; the rest are in the app.
  static List<ReportRow> _renewals(List<UpcomingCharge> charges, AppLang lang,
      String Function(Money) money) {
    final List<String> months = MonthNames.short(lang: lang);
    return <ReportRow>[
      for (final UpcomingCharge c in charges.take(6))
        ReportRow(
          c.name,
          '${c.count > 1 ? '${c.count}x · ' : '${c.first.day} ${months[c.first.month - 1]} · '}'
              '${money(c.total)}',
        ),
    ];
  }

  /// The expense categories that are giving: zakat (only with the Islamic
  /// features on) and charity & donations — read from the category totals
  /// the report already holds, not counted again.
  static const String _zakatCategory = 'زكاة';
  static const String _charityCategory = 'صدقة وتبرّعات';

  /// The year's giving: each category given to, then the share of the
  /// income it came to. Empty when nothing was given.
  static List<ReportRow> _giving(ReportFigures f, AppLang lang,
      AppLocalizations l, String Function(Money) money) {
    final List<String> wanted = <String>[
      if (f.islamic) _zakatCategory,
      _charityCategory,
    ];
    final List<CategoryTotal> given = <CategoryTotal>[
      for (final String c in wanted)
        ...f.expenses.where(
            (CategoryTotal t) => t.category == c && t.amount.minorUnits > 0),
    ];
    if (given.isEmpty) return const <ReportRow>[];
    final int total =
        given.fold<int>(0, (int a, CategoryTotal t) => a + t.amount.minorUnits);
    final int income = f.summary.income.minorUnits;
    return <ReportRow>[
      ..._rows(given, lang),
      if (income > 0)
        ReportRow(l.reportGivingShare,
            MoneyFormatter.percent(total / income)),
    ];
  }

  /// The period in large type: "December 2026", "Q4 2026", "2026".
  static String headline(
      ReportFigures figures, AppLocalizations l, AppLang lang) {
    final ReportRange r = figures.range;
    if (r.period == ReportPeriod.yearly) return '${r.year}';
    return '${_subLabel(r.period, r.sub, l, lang)} ${r.year}';
  }

  /// A column heading for a range: the month, the quarter, the half or the
  /// year, with the year whenever it is not the report's own.
  static String _rangeLabel(
      ReportRange r, AppLocalizations l, AppLang lang) {
    if (r.period == ReportPeriod.yearly) return '${r.year}';
    return '${_subLabel(r.period, r.sub, l, lang)} ${r.year}';
  }

  /// The months of the report's range, from the year series the figures
  /// already hold — no second calculation.
  static List<MonthPoint> _rangeMonths(ReportFigures f) {
    final Set<int> wanted = <int>{
      for (final ({int month, int year}) m in f.range.months) m.month - 1,
    };
    return <MonthPoint>[
      for (final MonthPoint m in f.year)
        if (wanted.contains(m.monthIndex)) m,
    ];
  }

  /// A month beside the one before it, for the monthly report's chart. The
  /// earlier month comes from the comparison figures, so January is set
  /// beside December of the year before. Just the month when there is no
  /// earlier one on record.
  static List<ReportTrendPoint> _monthPair(ReportFigures f, AppLang lang) {
    final List<String> names = MonthNames.short(lang: lang);
    final FinanceSummary now = f.summary;
    final FinanceSummary? was = f.previous;
    return <ReportTrendPoint>[
      if (was != null)
        ReportTrendPoint(
          names[(f.range.previous.sub - 1).clamp(0, 11)],
          was.income.minorUnits,
          was.expense.minorUnits,
          was.net.minorUnits,
        ),
      ReportTrendPoint(
        names[(f.range.sub - 1).clamp(0, 11)],
        now.income.minorUnits,
        now.expense.minorUnits,
        now.net.minorUnits,
      ),
    ];
  }

  /// Each month of the range on a line, with the running total of what was
  /// saved when [running].
  static List<ReportMonthRow> _monthRows(
    List<MonthPoint> months,
    AppLang lang,
    String Function(Money) money, {
    required bool running,
  }) {
    final List<String> names = MonthNames.full(lang: lang);
    int soFar = 0;
    final List<ReportMonthRow> out = <ReportMonthRow>[];
    for (final MonthPoint m in months) {
      soFar += m.net.minorUnits;
      // A month with nothing recorded says so, not "0.00" three times over.
      final bool empty = m.income.minorUnits == 0 && m.expense.minorUnits == 0;
      out.add(ReportMonthRow(
        names[m.monthIndex],
        empty ? '—' : money(m.income),
        empty ? '—' : money(m.expense),
        empty ? '—' : money(m.net),
        savedSoFar:
            running ? money(Money(soFar, m.net.currencyCode)) : null,
        deficit: m.net.minorUnits < 0,
      ));
    }
    return out;
  }

  /// The month that saved the most, when at least two months hold records
  /// and the best of them saved something. One month is not a "best".
  static String? _bestMonth(List<MonthPoint> months, AppLocalizations l,
      AppLang lang, String Function(Money) money) {
    final List<MonthPoint> active = months
        .where((MonthPoint m) =>
            m.income.minorUnits != 0 || m.expense.minorUnits != 0)
        .toList();
    if (active.length < 2) return null;
    MonthPoint best = active.first;
    for (final MonthPoint m in active) {
      if (m.net.minorUnits > best.net.minorUnits) best = m;
    }
    if (best.net.minorUnits <= 0) return null;
    return l.reportBestMonth(
        MonthNames.full(lang: lang)[best.monthIndex], money(best.net));
  }

  /// Goals in progress and reached, nearest to done first. A goal with no
  /// target has nothing to measure and is left out.
  static List<ReportGoalRow> _goals(
      List<Goal> goals, String Function(Money) money) {
    final List<Goal> measured =
        goals.where((Goal g) => g.target.minorUnits > 0).toList()
          ..sort((Goal a, Goal b) => GoalCalculator.progress(b)
              .compareTo(GoalCalculator.progress(a)));
    return <ReportGoalRow>[
      for (final Goal g in measured.take(6))
        ReportGoalRow(
          g.name,
          '${money(g.saved)} / ${money(g.target)}',
          GoalCalculator.progress(g),
        ),
    ];
  }

  /// "Monthly — January · 2026". Also the label the written analysis is
  /// asked for, so the document and the request name the same period.
  static String periodText(
      ReportFigures figures, AppLocalizations l, AppLang lang) {
    final ReportPeriod period = figures.range.period;
    final int year = figures.range.year;
    if (period == ReportPeriod.yearly) {
      return '${_periodLabel(period, l)} · $year';
    }
    return '${_periodLabel(period, l)} — '
        '${_subLabel(period, figures.range.sub, l, lang)} · $year';
  }

  /// Today, written in the report's own language. `intl` would need its
  /// locale data loaded for twenty-three languages; the app already keeps
  /// month names for all of them.
  static String today(AppLang lang, DateTime now) {
    return '${now.day} ${MonthNames.full(lang: lang)[now.month - 1]} '
        '${now.year}';
  }

  /// The DGOTIX mark, or null when the asset cannot be read — a report must
  /// not fail over its own logo.
  static Future<String?> logo() async {
    try {
      return await rootBundle.loadString('assets/brand/dgotix-logo.svg');
    } catch (_) {
      return null;
    }
  }

  /// This period beside the one before it. Empty when there is no earlier
  /// period: the document then prints the "nothing to compare" line.
  static List<ReportComparisonRow> _comparison(
    ReportFigures f,
    AppLocalizations l,
    String Function(Money) money,
  ) {
    final FinanceSummary? was = f.previous;
    if (was == null) return const <ReportComparisonRow>[];

    String pct(PeriodChange c) {
      final double? r = c.ratio;
      // Nothing the period before: a change from nothing is not a rate (a
      // first month of income is not "+2,658,744.30"); a dash says it.
      if (r == null) return '—';
      // Beyond ten times, a percentage stops reading ("+1291.2%"): the
      // multiple says the same plainly ("×13.9").
      if (r >= 9) return '×${(r + 1).toStringAsFixed(1)}';
      if (_roundsToZero(r * 100)) return '0.0%';
      final String sign = r >= 0 ? '+' : '';
      return '$sign${(r * 100).toStringAsFixed(1)}%';
    }

    // A move too small to print is not a direction. Without this a month
    // that gained 0.004 points would be flagged in red as a fall, and the
    // page would read "-0.0".
    bool? dir(PeriodChange c, {bool invert = false}) {
      if (c.isFlat) return null;
      final double? r = c.ratio;
      if (r != null && _roundsToZero(r * 100)) return null;
      return invert ? !c.isUp : c.isUp;
    }

    // Against the same period a year earlier, when there was one.
    final FinanceSummary? ya = f.lastYear;
    PeriodChange? yc(Money now, Money then) =>
        ya == null ? null : PeriodChange(now: now, before: then);
    final PeriodChange? yInc = ya == null ? null : yc(f.summary.income, ya.income);
    final PeriodChange? yExp =
        ya == null ? null : yc(f.summary.expense, ya.expense);
    final PeriodChange? yNet = ya == null ? null : yc(f.summary.net, ya.net);
    final double? yRate =
        ya == null ? null : f.summary.savingsRate - ya.savingsRate;

    // Spending less is the good direction, so the arrow is inverted for it:
    // colour follows what the figure means, not which way it moved.
    return <ReportComparisonRow>[
      ReportComparisonRow(l.kpiTotalIncome, money(f.summary.income),
          money(was.income), pct(f.incomeChange!),
          up: dir(f.incomeChange!),
          yearAgo: yInc == null ? null : pct(yInc),
          yearAgoUp: yInc == null ? null : dir(yInc)),
      ReportComparisonRow(l.kpiTotalExpenses, money(f.summary.expense),
          money(was.expense), pct(f.expenseChange!),
          up: dir(f.expenseChange!, invert: true),
          yearAgo: yExp == null ? null : pct(yExp),
          yearAgoUp: yExp == null ? null : dir(yExp, invert: true)),
      ReportComparisonRow(l.kpiNetProfit, money(f.summary.net), money(was.net),
          pct(f.netChange!),
          up: dir(f.netChange!),
          yearAgo: yNet == null ? null : pct(yNet),
          yearAgoUp: yNet == null ? null : dir(yNet)),
      ReportComparisonRow(
        l.kpiSavingsRate,
        MoneyFormatter.percent(f.summary.savingsRate),
        MoneyFormatter.percent(was.savingsRate),
        l.reportPointsChange(_points(f.savingsRateChange!)),
        up: _roundsToZero(f.savingsRateChange! * 100)
            ? null
            : f.savingsRateChange! > 0,
        yearAgo: yRate == null ? null : l.reportPointsChange(_points(yRate)),
        yearAgoUp: yRate == null || _roundsToZero(yRate * 100)
            ? null
            : yRate > 0,
      ),
    ];
  }

  /// A risk as the health screen words it, so the two never disagree about
  /// what the same finding means.
  static String _risk(HealthRisk r, AppLocalizations l) => switch (r.kind) {
        RiskKind.negativeCashFlow => l.riskNegativeCashFlow,
        RiskKind.spendingExceedsIncome => l.riskSpendingExceedsIncome,
        RiskKind.highDebtService => l.riskHighDebtService,
        RiskKind.highDebtToIncome => l.riskHighDebtToIncome,
        RiskKind.noEmergencyBuffer => l.riskNoEmergencyBuffer,
        RiskKind.incomeInstability => l.riskIncomeInstability,
      };

  /// Below half of the last printed decimal: the page would show it as zero,
  /// so it is treated as zero everywhere rather than only in the text.
  static bool _roundsToZero(double value) => value.abs() < 0.05;

  /// Percentage points, signed: a savings rate moving 11.3% -> 26.0% rose
  /// by 14.7 points, not by 130%.
  static String _points(double change) {
    final double pts = change * 100;
    if (_roundsToZero(pts)) return '0.0';
    return '${pts >= 0 ? '+' : ''}${pts.toStringAsFixed(1)}';
  }

  /// Budget, debts and health — only the ones the account has something to
  /// show. A panel of zeroes tells the reader nothing.
  static List<ReportPanel> _panels(
    ReportFigures f,
    AppLocalizations l,
    String Function(Money) money, {
    bool debts = true,
    bool health = true,
  }) {
    final List<ReportPanel> out = <ReportPanel>[];

    if (f.budget.hasBudget) {
      final double used = f.budget.used!;
      out.add(ReportPanel(
        title: l.reportBudgetTitle,
        rows: <ReportRow>[
          ReportRow(l.reportPlanned, money(f.budget.planned)),
          ReportRow(l.reportSpent, money(f.budget.spent)),
          ReportRow(l.reportLeft, money(f.budget.remaining)),
        ],
        meter: used,
        overMeter: f.budget.isOver,
        meterLabel: l.reportBudgetUsed(
            MoneyFormatter.percent(used), f.budget.categories),
      ));
    }

    // Only an account with open debts has a debt panel (the figures hold
    // none otherwise), and a month leaves it out to stay simple.
    final DebtSummary? d = debts ? f.debts : null;
    if (d != null) {
      out.add(ReportPanel(
        title: l.sectionDebts,
        rows: <ReportRow>[
          ReportRow(l.debtOwedToMe, money(d.owedToMe)),
          ReportRow(l.debtOwedByMe, money(d.owedByMe)),
          ReportRow(l.kpiNetProfit, money(d.net)),
        ],
      ));
    }

    // Null when the engine had too little data to score: no score is
    // printed rather than one worked out from almost nothing.
    final double? score = health ? f.healthScore : null;
    if (score != null) {
      out.add(ReportPanel(
        title: l.sectionFinancialHealth,
        rows: <ReportRow>[
          ReportRow(l.healthScore, '${score.toStringAsFixed(0)}/100'),
        ],
        meter: (score / 100).clamp(0.0, 1.0),
      ));
    }

    return out;
  }

  /// The largest expense categories as bars against the largest, each with
  /// its share of all spending; the rest summed on one "other" line so the
  /// bars still add up to the total.
  static List<ReportBar> _top(
    ReportFigures f,
    AppLang lang,
    String Function(Money) money,
    AppLocalizations l, {
    int count = 5,
  }) {
    if (f.expenses.isEmpty) return const <ReportBar>[];
    final int peak = f.expenses.first.amount.minorUnits;
    if (peak <= 0) return const <ReportBar>[];
    final int total = f.expenses
        .fold<int>(0, (int a, CategoryTotal t) => a + t.amount.minorUnits);
    String? share(int minor) => total > 0
        ? MoneyFormatter.percent(minor / total, decimals: 0)
        : null;

    final List<CategoryTotal> shown = f.expenses.take(count).toList();
    final int rest = f.expenses
        .skip(count)
        .fold<int>(0, (int a, CategoryTotal t) => a + t.amount.minorUnits);
    return <ReportBar>[
      for (final CategoryTotal t in shown)
        ReportBar(Catalog.label(t.category, lang: lang), money(t.amount),
            t.amount.minorUnits / peak,
            share: share(t.amount.minorUnits)),
      if (rest > 0)
        ReportBar(
          l.reportOtherCategories,
          money(Money(rest, f.currency)),
          (rest / peak).clamp(0.0, 1.0),
          share: share(rest),
        ),
    ];
  }

  /// The largest [keep] lines and, when there are more, one line with the
  /// rest summed — so the total still adds up.
  static List<ReportRow> _incomeRows(
      ReportFigures f, AppLang lang, AppLocalizations l,
      {required bool all}) {
    final int total = f.summary.income.minorUnits;
    if (total <= 0) return _rows(f.income, lang);
    final Map<String, int> before = <String, int>{
      for (final CategoryTotal t in f.previousIncome)
        t.category: t.amount.minorUnits,
    };
    String share(int v) => '${(v * 100 / total).round()}%';
    ReportRow row(String label, int v, int? was) {
      String? change;
      bool? up;
      if (f.hasComparison && was != null && was > 0) {
        final double r = (v - was) / was * 100;
        if (_roundsToZero(r)) {
          change = '0.0%';
        } else {
          change = '${r >= 0 ? '+' : ''}${r.toStringAsFixed(1)}%';
          up = r > 0;
        }
      }
      return ReportRow(label, MoneyFormatter.format(Money(v, f.currency)),
          share: share(v), change: change, changeUp: up);
    }

    const int keep = 3;
    final List<CategoryTotal> shown = all || f.income.length <= keep + 1
        ? f.income
        : f.income.take(keep).toList();
    final List<ReportRow> rows = <ReportRow>[
      for (final CategoryTotal t in shown)
        row(Catalog.label(t.category, lang: lang), t.amount.minorUnits,
            before[t.category]),
    ];
    if (shown.length < f.income.length) {
      final int rest = f.income
          .skip(keep)
          .fold<int>(0, (int a, CategoryTotal t) => a + t.amount.minorUnits);
      rows.add(row(l.reportOtherCategories, rest, null));
    }
    return rows;
  }

  static List<ReportRow> _rows(List<CategoryTotal> totals, AppLang lang) =>
      totals
          .map((CategoryTotal t) => ReportRow(
              Catalog.label(t.category, lang: lang),
              MoneyFormatter.format(t.amount)))
          .toList();

  static String _periodLabel(ReportPeriod p, AppLocalizations l) => switch (p) {
        ReportPeriod.monthly => l.periodMonthly,
        ReportPeriod.quarterly => l.periodQuarterly,
        ReportPeriod.halfYearly => l.periodHalfYearly,
        ReportPeriod.yearly => l.periodYearly,
      };

  static String _subLabel(
      ReportPeriod p, int s, AppLocalizations l, AppLang lang) {
    switch (p) {
      case ReportPeriod.monthly:
        return MonthNames.full(lang: lang)[(s - 1).clamp(0, 11)];
      case ReportPeriod.quarterly:
        return lang.pick('الربع $s', 'Q$s',
            fr: 'T$s',
            id: 'K$s',
            es: 'T$s',
            tr: '$s. Çeyrek',
            ms: 'Suku $s',
            ur: 'سہ ماہی $s',
            de: 'Q$s',
            pt: '$sº tri',
            it: 'T$s',
            nl: 'K$s',
            bs: 'K$s',
            sq: 'T$s',
            ru: '$s кв.',
            sw: 'Robo $s',
            ha: 'Kwata $s',
            af: 'K$s',
            fa: 'فصل $s',
            hi: 'तिमाही $s',
            zh: '第$s季度',
            ja: '第$s四半期',
            ko: '$s분기');
      case ReportPeriod.halfYearly:
        return s == 2 ? l.half2 : l.half1;
      case ReportPeriod.yearly:
        return '';
    }
  }
}

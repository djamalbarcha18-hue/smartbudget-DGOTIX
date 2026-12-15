/// Everything a report prints, worked out once and without the assistant.
///
/// The document, the charts and the brief the assistant is given all read
/// from this one object, so a figure cannot differ between the table, the
/// bar beside it and the sentence about it.
///
/// Pure: raw lists in, figures out. No providers, no Flutter, no network —
/// see test/report_figures_test.dart.
library;

import 'package:flutter/foundation.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/budget/domain/budget_target.dart';
import 'package:smartbudget/features/debts/domain/debt_calculator.dart';
import 'package:smartbudget/features/financial_health/domain/health_engine.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/reports/domain/report_period.dart';
import 'package:smartbudget/features/reports/domain/report_range.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

/// How a figure moved against the period before it.
@immutable
class PeriodChange {
  const PeriodChange({required this.now, required this.before});

  final Money now;
  final Money before;

  Money get delta =>
      Money(now.minorUnits - before.minorUnits, now.currencyCode);

  /// The move as a share of the earlier figure, or null when there is nothing
  /// to divide by. A report that printed "+100%" against a zero month would
  /// be stating a fact it does not have.
  double? get ratio {
    if (before.minorUnits == 0) return null;
    return (now.minorUnits - before.minorUnits) / before.minorUnits.abs();
  }

  bool get isUp => delta.minorUnits > 0;
  bool get isFlat => delta.minorUnits == 0;
}

/// The plan against the spending, over the report's own months.
@immutable
class BudgetFigures {
  const BudgetFigures({
    required this.planned,
    required this.spent,
    required this.categories,
  });

  /// Everything planned in the range's months, in the base currency.
  final Money planned;

  /// Spent in the range **in the budgeted categories only**, so the two sides
  /// measure the same thing. Spending in a category with no budget is in the
  /// expense table, not here.
  final Money spent;

  /// How many categories carry a plan in this range.
  final int categories;

  bool get hasBudget => planned.minorUnits > 0;

  Money get remaining =>
      Money(planned.minorUnits - spent.minorUnits, planned.currencyCode);

  /// Spent over planned; null when nothing is planned.
  double? get used {
    if (planned.minorUnits <= 0) return null;
    return spent.minorUnits / planned.minorUnits;
  }

  bool get isOver =>
      planned.minorUnits > 0 && spent.minorUnits > planned.minorUnits;

  static BudgetFigures none(String currency) => BudgetFigures(
        planned: Money(0, currency),
        spent: Money(0, currency),
        categories: 0,
      );
}

/// A subscription charge due in the month after a monthly report.
@immutable
class UpcomingCharge {
  const UpcomingCharge({
    required this.name,
    required this.first,
    required this.count,
    required this.total,
  });

  /// The service, as the user named it.
  final String name;

  /// The first charge in that month.
  final DateTime first;

  /// How many charges fall in it: more than one for a weekly plan.
  final int count;

  /// All of them together, in the subscription's own currency.
  final Money total;
}

/// The whole report, as numbers.
@immutable
class ReportFigures {
  const ReportFigures({
    required this.range,
    required this.currency,
    required this.summary,
    required this.income,
    required this.expenses,
    required this.budget,
    required this.year,
    this.previous,
    this.lastYear,
    this.largest = const <Transaction>[],
    this.previousIncome = const <CategoryTotal>[],
    this.debts,
    this.healthScore,
    this.excludedCount = 0,
    this.excludedCurrencies = const <String>{},
    this.risks = const <HealthRisk>[],
    this.goals = const <Goal>[],
    this.renewals = const <UpcomingCharge>[],
    this.islamic = true,
  });

  final ReportRange range;
  final String currency;

  final FinanceSummary summary;
  final List<CategoryTotal> income;
  final List<CategoryTotal> expenses;
  final BudgetFigures budget;

  /// The twelve months of [ReportRange.year], for the trend chart. Always the
  /// whole year, whatever the period, so a monthly report still shows where
  /// its month sits.
  final List<MonthPoint> year;

  /// The period before this one, or null when it holds nothing at all —
  /// a first month has no comparison to make.
  final FinanceSummary? previous;

  /// Debts as they stand today. Not period figures: a debt is a standing
  /// balance, and the report says so.
  final DebtSummary? debts;

  /// 0..100, or null when there is too little data to score.
  final double? healthScore;

  /// Records inside the period that carry no value in the base currency, so
  /// no total could include them.
  ///
  /// They are never guessed at a rate they were not recorded with — today's
  /// rate would restate last January — but a report that drops money without
  /// saying so is a report that lies by omission. The document prints a line
  /// naming how many and in which currencies.
  final int excludedCount;
  final Set<String> excludedCurrencies;

  bool get hasExcluded => excludedCount > 0;

  /// The standing risks the health engine found — spending above income, a
  /// debt load too heavy, no buffer. Already computed for the health screen;
  /// the report states them rather than working them out a second time.
  final List<HealthRisk> risks;

  bool get hasRisks => risks.isNotEmpty;

  /// The account's financial goals as they stand today (saved against
  /// target). Standing figures like [debts], not period ones; the yearly
  /// report shows them.
  final List<Goal> goals;

  /// Subscription charges due in the month after this one, soonest first.
  /// Worked out by the caller from the subscription schedule — the monthly
  /// report lists them so a reader can cancel in time. Empty otherwise.
  final List<UpcomingCharge> renewals;

  /// Whether the reader has the Islamic features on: the yearly report then
  /// names zakat beside charity; off, it speaks only of giving.
  final bool islamic;

  /// The same period a year earlier (not for a yearly report, whose period
  /// before already is the year before); null when nothing was recorded then.
  final FinanceSummary? lastYear;

  /// The period's largest expenses, in the report's currency, largest first.
  final List<Transaction> largest;

  /// The period before's income by source (each source's change).
  final List<CategoryTotal> previousIncome;

  bool get hasComparison => previous != null;

  PeriodChange? get incomeChange => previous == null
      ? null
      : PeriodChange(now: summary.income, before: previous!.income);

  PeriodChange? get expenseChange => previous == null
      ? null
      : PeriodChange(now: summary.expense, before: previous!.expense);

  PeriodChange? get netChange => previous == null
      ? null
      : PeriodChange(now: summary.net, before: previous!.net);

  /// Savings-rate points gained or lost, or null without a comparison.
  double? get savingsRateChange =>
      previous == null ? null : summary.savingsRate - previous!.savingsRate;

  /// Builds the figures from the raw records.
  ///
  /// [transactions] is every transaction the account has: the range before
  /// this one may sit in the year before, so filtering to one year first
  /// would quietly drop January's comparison.
  static ReportFigures build({
    required ReportRange range,
    required String currency,
    required List<Transaction> transactions,
    required List<BudgetTarget> budgets,
    DebtSummary? debts,
    double? healthScore,
    List<HealthRisk> risks = const <HealthRisk>[],
    List<Goal> goals = const <Goal>[],
    List<UpcomingCharge> renewals = const <UpcomingCharge>[],
    bool islamic = true,
  }) {
    // One record, once. Ids are unique in the ledger, but a report is the
    // last place a merge or an import bug should be allowed to show up as
    // money that does not exist.
    final List<Transaction> ledger = _unique(transactions);

    final List<Transaction> inRange = ledger
        .where((Transaction t) => range.contains(t.date))
        .toList(growable: false);

    final ReportRange before = range.previous;
    final ReportRange? yearAgo = range.period == ReportPeriod.yearly
        ? null
        : ReportRange(period: range.period, year: range.year - 1, sub: range.sub);
    final List<Transaction> inYearAgo = yearAgo == null
        ? const <Transaction>[]
        : ledger
            .where((Transaction t) => yearAgo.contains(t.date))
            .toList(growable: false);
    // The largest expenses, as the report's currency counts them.
    final List<Transaction> spent = <Transaction>[
      for (final Transaction t in inRange)
        if (!t.isIncome)
          if (t.inCurrency(currency) case final Transaction v) v,
    ]..sort((Transaction a, Transaction b) =>
        b.amount.minorUnits.compareTo(a.amount.minorUnits));
    final List<Transaction> inBefore = ledger
        .where((Transaction t) => before.contains(t.date))
        .toList(growable: false);

    // What no total could include, counted here so the page can say so.
    int excluded = 0;
    final Set<String> excludedCurrencies = <String>{};
    for (final Transaction t in inRange) {
      if (t.inCurrency(currency) == null) {
        excluded++;
        excludedCurrencies.add(t.amount.currencyCode);
      }
    }

    return ReportFigures(
      range: range,
      currency: currency,
      summary: FinanceCalculator.summarize(inRange, currency),
      income: FinanceCalculator.categoryTotals(
          inRange, TransactionType.income, currency),
      expenses: FinanceCalculator.categoryTotals(
          inRange, TransactionType.expense, currency),
      budget: _budget(range, currency, inRange, budgets),
      year: FinanceCalculator.monthlyTotals(transactions, range.year, currency),
      previous: inBefore.isEmpty
          ? null
          : FinanceCalculator.summarize(inBefore, currency),
      lastYear: inYearAgo.isEmpty
          ? null
          : FinanceCalculator.summarize(inYearAgo, currency),
      largest: spent.take(5).toList(growable: false),
      previousIncome: FinanceCalculator.categoryTotals(
          inBefore, TransactionType.income, currency),
      debts: debts,
      healthScore: healthScore,
      excludedCount: excluded,
      excludedCurrencies: excludedCurrencies,
      risks: risks,
      goals: goals,
      renewals: renewals,
      islamic: islamic,
    );
  }

  /// The ledger with each id kept once, in the order it first appears.
  static List<Transaction> _unique(List<Transaction> all) {
    final Set<String> seen = <String>{};
    final List<Transaction> out = <Transaction>[];
    for (final Transaction t in all) {
      if (seen.add(t.id)) out.add(t);
    }
    return out;
  }

  static BudgetFigures _budget(
    ReportRange range,
    String currency,
    List<Transaction> inRange,
    List<BudgetTarget> budgets,
  ) {
    final Set<int> months =
        range.months.map((({int month, int year}) m) => m.month).toSet();

    int planned = 0;
    final Set<String> budgeted = <String>{};
    // Spending counts against a budget only in the months that budget was
    // set for (the same rule as the dashboard).
    final Set<String> budgetedMonth = <String>{};
    for (final BudgetTarget b in budgets) {
      if (b.year != range.year) continue;
      if (!months.contains(b.month)) continue;
      if (b.planned.currencyCode != currency) continue;
      planned += b.planned.minorUnits;
      budgeted.add(b.category);
      budgetedMonth.add('${b.month}|${b.category}');
    }
    if (planned == 0) return BudgetFigures.none(currency);

    int spent = 0;
    for (final Transaction t in inRange) {
      if (t.isIncome) continue;
      if (!budgetedMonth.contains('${t.date.month}|${t.category}')) continue;
      // Foreign-currency spending counts by its recorded base value, as on
      // the dashboard.
      final Transaction? v = t.inCurrency(currency);
      if (v == null) continue;
      spent += v.amount.minorUnits;
    }

    return BudgetFigures(
      planned: Money(planned, currency),
      spent: Money(spent, currency),
      categories: budgeted.length,
    );
  }
}

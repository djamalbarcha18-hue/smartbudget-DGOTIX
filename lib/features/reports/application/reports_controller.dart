import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/settings/islamic_features.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/budget/application/budget_controller.dart';
import 'package:smartbudget/features/budget/domain/budget_target.dart';
import 'package:smartbudget/features/debts/application/debts_controller.dart';
import 'package:smartbudget/features/debts/domain/debt_calculator.dart';
import 'package:smartbudget/features/financial_health/application/health_controller.dart';
import 'package:smartbudget/features/financial_health/domain/health_engine.dart';
import 'package:smartbudget/features/goals/application/goals_controller.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/reports/domain/report_figures.dart';
import 'package:smartbudget/features/reports/domain/report_period.dart';
import 'package:smartbudget/features/reports/domain/report_range.dart';
import 'package:smartbudget/features/reports/domain/report_renewals.dart';
import 'package:smartbudget/features/subscriptions/application/subscriptions_controller.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/billing/application/feature_gate_provider.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';

/// Aggregated report for the selected period.
@immutable
class ReportResult {
  const ReportResult({
    required this.summary,
    required this.incomeCategories,
    required this.expenseCategories,
  });

  final FinanceSummary summary;
  final List<CategoryTotal> incomeCategories;
  final List<CategoryTotal> expenseCategories;
}

/// The reports page opens on this month: the report most people want.
final selectedReportPeriodProvider =
    StateProvider<ReportPeriod>((ref) => ReportPeriod.monthly);

final selectedReportSubProvider = StateProvider<int>(
    (ref) => ReportPeriods.defaultSub(ReportPeriod.monthly, AppClock.now()));

/// Whether every report period (and the PDF export) is open on this plan.
final reportsFullProvider = Provider<bool>(
    (ref) => ref.watch(featureGateProvider(Feature.advancedReports)).allowed);

/// The months a plan without full reports can open: this month and the one
/// before it, within the current year.
List<int> freeReportMonths(DateTime now) =>
    <int>[if (now.month > 1) now.month - 1, now.month];

/// The period actually shown: monthly when the plan has no full reports.
final effectiveReportPeriodProvider = Provider<ReportPeriod>((ref) =>
    ref.watch(reportsFullProvider)
        ? ref.watch(selectedReportPeriodProvider)
        : ReportPeriod.monthly);

/// The sub-period actually shown: without full reports, the chosen month when
/// it is this month or the one before, otherwise this month.
final effectiveReportSubProvider = Provider<int>((ref) {
  final int sub = ref.watch(selectedReportSubProvider);
  if (ref.watch(reportsFullProvider)) return sub;
  final DateTime now = AppClock.now();
  final bool monthly =
      ref.watch(selectedReportPeriodProvider) == ReportPeriod.monthly;
  return monthly && freeReportMonths(now).contains(sub) ? sub : now.month;
});

/// Transactions for the selected year filtered to the selected period's months.
final reportTransactionsProvider = Provider<List<Transaction>>((ref) {
  final List<Transaction> yearTxns = ref.watch(yearTransactionsProvider);
  final ReportPeriod period = ref.watch(effectiveReportPeriodProvider);
  final int sub = ref.watch(effectiveReportSubProvider);
  final Set<int> months = ReportPeriods.monthsIn(period, sub).toSet();
  return yearTxns
      .where((Transaction t) => months.contains(t.date.month))
      .toList();
});

/// 12-month income/expense/net series for the selected year (period-independent
/// so the trend chart always shows the full year for context).
final reportMonthlyTrendProvider = Provider<List<MonthPoint>>((ref) {
  final List<Transaction> yearTxns = ref.watch(yearTransactionsProvider);
  final int year = ref.watch(selectedYearProvider);
  final String currency = ref.watch(baseCurrencyProvider);
  return FinanceCalculator.monthlyTotals(yearTxns, year, currency);
});

final reportResultProvider = Provider<ReportResult>((ref) {
  final List<Transaction> txns = ref.watch(reportTransactionsProvider);
  final String currency = ref.watch(baseCurrencyProvider);
  return ReportResult(
    summary: FinanceCalculator.summarize(txns, currency),
    incomeCategories: FinanceCalculator.categoryTotals(
        txns, TransactionType.income, currency),
    expenseCategories: FinanceCalculator.categoryTotals(
        txns, TransactionType.expense, currency),
  );
});

/// The span the report covers, as the screen currently has it set.
final reportRangeProvider = Provider<ReportRange>((ref) => ReportRange(
      period: ref.watch(effectiveReportPeriodProvider),
      year: ref.watch(selectedYearProvider),
      sub: ref.watch(effectiveReportSubProvider),
    ));

/// Every figure the PDF prints, worked out in one place.
///
/// Reads every transaction rather than the selected year's: the period before
/// January sits in the year before it, and a comparison that silently went
/// missing each January would be worse than none.
final reportFiguresProvider = Provider<ReportFigures>((ref) {
  final List<Transaction> all =
      ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[];
  final List<BudgetTarget> budgets =
      ref.watch(budgetsProvider).valueOrNull ?? const <BudgetTarget>[];
  final DebtSummary debts = ref.watch(debtSummaryProvider);
  final HealthReport health = ref.watch(healthReportProvider);

  final ReportRange range = ref.watch(reportRangeProvider);
  // A monthly report lists the subscription charges of the month after it,
  // so they can be cancelled in time. Other lengths don't.
  final List<UpcomingCharge> renewals = range.period == ReportPeriod.monthly
      ? ReportRenewals.inMonth(
          ref.watch(subscriptionItemsProvider),
          year: range.sub == 12 ? range.year + 1 : range.year,
          month: range.sub == 12 ? 1 : range.sub + 1,
          now: AppClock.now(),
        )
      : const <UpcomingCharge>[];

  return ReportFigures.build(
    range: range,
    currency: ref.watch(baseCurrencyProvider),
    transactions: all,
    budgets: budgets,
    debts: debts.openCount > 0 ? debts : null,
    healthScore: health.hasData ? health.score : null,
    risks: health.risks,
    goals: ref.watch(goalsProvider).valueOrNull ?? const <Goal>[],
    renewals: renewals,
    islamic: ref.watch(islamicFeaturesProvider),
  );
});

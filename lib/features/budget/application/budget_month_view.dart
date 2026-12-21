import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/settings/islamic_features.dart';
import 'package:smartbudget/features/budget/application/budget_controller.dart';
import 'package:smartbudget/features/ramadan/application/ramadan_controller.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_plan.dart';
import 'package:smartbudget/features/seasons/application/seasons_controller.dart';
import 'package:smartbudget/features/seasons/domain/season.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

/// The month's budget as the budget screens read it.
///
/// For most people it is exactly the budgets they set, against what each
/// category spent. In a month Ramadan falls in, for someone who shows the
/// Islamic features and planned Ramadan, one more line comes in: the
/// Ramadan plan's money for those days, and the expenses Ramadan counts move
/// onto it out of their own categories. Food bought for Ramadan then doesn't
/// push "Food" over its usual budget, and nothing is counted twice. Only the
/// budget's reading changes: the month's totals, net and charts stay as
/// they are, since every expense is still where it was.

/// Ramadan in the selected month, or null for anyone it doesn't concern.
final budgetRamadanMonthProvider = Provider<RamadanMonth?>((ref) {
  if (!ref.watch(islamicFeaturesProvider)) return null;
  final List<SeasonPlan> plans =
      ref.watch(seasonPlansProvider).valueOrNull ?? const <SeasonPlan>[];
  final String currency = ref.watch(baseCurrencyProvider);
  final int year = ref.watch(selectedYearProvider);
  final int month = ref.watch(selectedMonthProvider);
  // Most months hold no Ramadan: no work done for them.
  final DateTime first = DateTime(year, month);
  final DateTime last = DateTime(year, month + 1, 0);
  for (final SeasonPlan p in plans) {
    final RamadanDetails? r = p.ramadan;
    if (r == null || p.kind != SeasonKind.ramadan) continue;
    // A plan in another currency waits: its figures would read wrong here.
    if (p.budget.currencyCode != currency) continue;
    if (addDays(p.start, -RamadanMonth.prepDays).isAfter(last) ||
        p.end.isBefore(first)) {
      continue;
    }
    final RamadanMonth? m = RamadanMonth.of(
        p,
        r,
        ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[],
        year,
        month,
        ref.watch(seasonTodayProvider));
    if (m != null) return m;
  }
  return null;
});

/// Planned per line: the budgets set, and Ramadan's share when it is there.
final budgetPlannedViewProvider = Provider<Map<String, Money>>((ref) {
  final Map<String, Money> set = ref.watch(monthPlannedByCategoryProvider);
  final RamadanMonth? r = ref.watch(budgetRamadanMonthProvider);
  if (r == null) return set;
  return <String, Money>{
    ...set,
    RamadanMonth.budgetKey:
        Money(r.planned, ref.watch(baseCurrencyProvider)),
  };
});

/// Spent per line, largest first: Ramadan's expenses on its own line.
final budgetActualViewProvider = Provider<List<CategoryTotal>>((ref) {
  final RamadanMonth? r = ref.watch(budgetRamadanMonthProvider);
  if (r == null) return ref.watch(monthExpenseCategoryTotalsProvider);
  return BudgetLines.totals(ref.watch(monthTransactionsProvider),
      ref.watch(baseCurrencyProvider), r.ids);
});

/// The expenses that sit on the Ramadan line this month (empty most months).
final budgetRamadanIdsProvider = Provider<Set<String>>(
    (ref) => ref.watch(budgetRamadanMonthProvider)?.ids ?? const <String>{});

abstract final class BudgetLines {
  /// Expense totals by budget line: [ramadan] expenses on the Ramadan line,
  /// the rest in their categories.
  static List<CategoryTotal> totals(
      List<Transaction> txns, String currency, Set<String> ramadan) {
    if (ramadan.isEmpty) {
      return FinanceCalculator.categoryTotals(
          txns, TransactionType.expense, currency);
    }
    return FinanceCalculator.categoryTotals(<Transaction>[
      for (final Transaction t in txns)
        ramadan.contains(t.id)
            ? t.copyWith(category: RamadanMonth.budgetKey)
            : t,
    ], TransactionType.expense, currency);
  }
}

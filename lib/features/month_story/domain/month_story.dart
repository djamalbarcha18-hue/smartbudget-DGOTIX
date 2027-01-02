import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/budget/domain/budget_target.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/goals/domain/goal_milestones.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

/// A goal milestone reached during the month (for the "wins" page).
class StoryGoalWin {
  const StoryGoalWin({required this.name, required this.reached});
  final String name;

  /// 50 or 100.
  final int reached;
}

/// One row of the month's waterfall: the income, something taken from it,
/// or what is left.
enum StoryStepKind { income, category, remaining }

class StoryStep {
  const StoryStep(this.kind, this.minor, {this.category});
  final StoryStepKind kind;
  final int minor;

  /// The expense category (only for [StoryStepKind.category]).
  final String? category;
}

/// "Your month's story": the month's facts worth telling, each one taken
/// from the user's own entries. A fact that the data does not support is
/// simply absent (null or empty), never estimated. Pure, so it is tested on
/// its own.
class MonthStory {
  const MonthStory({
    required this.year,
    required this.month,
    required this.summary,
    required this.previousRate,
    required this.top,
    required this.biggestDay,
    required this.biggestDayAmount,
    required this.noSpendDays,
    required this.streak,
    required this.budgetsKept,
    required this.budgetsTotal,
    required this.goalWins,
    this.throughDay,
  });

  /// The month is still running: its story goes up to this day (today);
  /// null for a month that is over.
  final int? throughDay;

  bool get partial => throughDay != null;

  final int year;
  final int month;
  final FinanceSummary summary;

  /// The month before's savings rate, when it had income.
  final double? previousRate;

  /// The three biggest expense categories.
  final List<CategoryTotal> top;

  final DateTime? biggestDay;
  final Money? biggestDayAmount;

  /// Days (up to today for the current month) with no expense at all.
  final int noSpendDays;

  /// The longest run of days spent within the daily share of the budget
  /// (only with a budget for the month).
  final int? streak;

  /// Budgeted categories that stayed within their budget, of those budgeted.
  final int budgetsKept;
  final int budgetsTotal;

  final List<StoryGoalWin> goalWins;

  /// Fewer entries than this: no story (it would be an empty one).
  static const int minEntries = 10;

  bool get hasIncome => summary.income.minorUnits > 0;
  bool get deficit => summary.net.minorUnits < 0;

  /// Expense share of each top category (0..1).
  double shareOf(CategoryTotal t) => summary.expense.minorUnits == 0
      ? 0
      : t.amount.minorUnits / summary.expense.minorUnits;

  /// The change in savings rate against the month before, in points.
  int? get ratePoints => previousRate == null || !hasIncome
      ? null
      : ((summary.savingsRate - previousRate!) * 100).round();

  /// The app's own "Other" category.
  static const String otherCategory = 'أخرى';

  /// Income, then the biggest categories and everything else taken from it,
  /// then what is left. Empty when it cannot be drawn truthfully: no income,
  /// no spending, or more spent than earned.
  List<StoryStep> get waterfall {
    if (!hasIncome || deficit || top.isEmpty) return const <StoryStep>[];
    final Map<String, int> out = <String, int>{
      for (final CategoryTotal t in top) t.category: t.amount.minorUnits,
    };
    final int rest = summary.expense.minorUnits -
        out.values.fold<int>(0, (int s, int v) => s + v);
    // "Other" may already be one of the three: one row for both.
    if (rest > 0) {
      out.update(otherCategory, (int v) => v + rest, ifAbsent: () => rest);
    }
    return <StoryStep>[
      StoryStep(StoryStepKind.income, summary.income.minorUnits),
      for (final MapEntry<String, int> e in out.entries)
        StoryStep(StoryStepKind.category, e.value, category: e.key),
      StoryStep(StoryStepKind.remaining, summary.net.minorUnits),
    ];
  }

  bool get hasHighlights =>
      biggestDay != null || noSpendDays > 0 || (streak ?? 0) > 1;

  /// Days without spending worth celebrating as a win.
  static const int calmDaysWin = 3;

  /// Each thing worth celebrating: budgets kept, goals reached or halfway,
  /// calm days, a savings rate that rose.
  int get winCount =>
      (budgetsKept > 0 ? 1 : 0) +
      goalWins.length +
      (noSpendDays >= calmDaysWin ? 1 : 0) +
      ((ratePoints ?? 0) > 0 && !deficit ? 1 : 0);

  bool get hasWins => winCount > 0;

  static MonthStory? build({
    required List<Transaction> all,
    required int year,
    required int month,
    required String currency,
    required DateTime now,
    List<BudgetTarget> budgets = const <BudgetTarget>[],
    List<Goal> goals = const <Goal>[],
    MilestoneLog milestones = const <String, Map<int, DateTime>>{},
  }) {
    final List<Transaction> txns = FinanceCalculator.forMonth(all, year, month);
    if (txns.length < minEntries) return null;
    final FinanceSummary summary = FinanceCalculator.summarize(txns, currency);

    final DateTime prevStart = DateTime(year, month - 1);
    final FinanceSummary prev = FinanceCalculator.summarize(
        FinanceCalculator.forMonth(all, prevStart.year, prevStart.month),
        currency);

    final List<CategoryTotal> cats = FinanceCalculator.categoryTotals(
        txns, TransactionType.expense, currency);

    // Day by day (in the base currency).
    final int days = DateTime(year, month + 1, 0).day;
    final bool current = now.year == year && now.month == month;
    final int lastDay = current ? now.day : days;
    final List<int> spent = List<int>.filled(days + 1, 0);
    final Map<String, int> byCategory = <String, int>{};
    for (final Transaction t in txns) {
      if (t.isIncome) continue;
      final Transaction? b = t.inCurrency(currency);
      if (b == null) continue;
      spent[t.date.day] += b.amount.minorUnits;
      byCategory.update(t.category, (int v) => v + b.amount.minorUnits,
          ifAbsent: () => b.amount.minorUnits);
    }
    int best = 0;
    int bestDay = 0;
    int calm = 0;
    for (int d = 1; d <= lastDay; d++) {
      if (spent[d] > best) {
        best = spent[d];
        bestDay = d;
      }
      if (spent[d] == 0) calm++;
    }

    // Budgets of the month, in the base currency.
    final Map<String, int> planned = <String, int>{
      for (final BudgetTarget b in budgets)
        if (b.year == year &&
            b.month == month &&
            b.planned.currencyCode == currency &&
            b.planned.minorUnits > 0)
          b.category: b.planned.minorUnits,
    };
    int kept = 0;
    for (final MapEntry<String, int> e in planned.entries) {
      if ((byCategory[e.key] ?? 0) <= e.value) kept++;
    }

    // The longest run of days within the budget's daily share (spending in
    // budgeted categories only, as on the budget page).
    int? streak;
    if (planned.isNotEmpty) {
      final int plannedTotal =
          planned.values.fold<int>(0, (int s, int v) => s + v);
      final double perDay = plannedTotal / days;
      final List<int> budgetedSpent = List<int>.filled(days + 1, 0);
      for (final Transaction t in txns) {
        if (t.isIncome || !planned.containsKey(t.category)) continue;
        final Transaction? b = t.inCurrency(currency);
        if (b != null) budgetedSpent[t.date.day] += b.amount.minorUnits;
      }
      int run = 0;
      int longest = 0;
      for (int d = 1; d <= lastDay; d++) {
        if (budgetedSpent[d] <= perDay) {
          run++;
          if (run > longest) longest = run;
        } else {
          run = 0;
        }
      }
      streak = longest;
    }

    // Goal milestones reached during the month (not the "before" mark).
    final List<StoryGoalWin> wins = <StoryGoalWin>[];
    for (final Goal g in goals) {
      final Map<int, DateTime>? m = milestones[g.id];
      if (m == null) continue;
      for (final int level in GoalMilestones.levels.reversed) {
        final DateTime? at = m[level];
        if (at != null && at.year == year && at.month == month) {
          wins.add(StoryGoalWin(name: g.name, reached: level));
          break;
        }
      }
    }

    return MonthStory(
      year: year,
      month: month,
      summary: summary,
      previousRate: prev.income.minorUnits > 0 ? prev.savingsRate : null,
      top: cats.take(3).toList(),
      biggestDay: best > 0 ? DateTime(year, month, bestDay) : null,
      biggestDayAmount: best > 0 ? Money(best, currency) : null,
      noSpendDays: calm,
      streak: streak,
      budgetsKept: kept,
      budgetsTotal: planned.length,
      goalWins: wins,
      throughDay: current && now.day < days ? now.day : null,
    );
  }
}

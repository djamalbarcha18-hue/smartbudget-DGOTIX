import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/dashboard/presentation/performance_tab.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';

/// What a note says; the screen words it in the user's language.
enum PerfNoteKind {
  /// Spending this period against the period before (same days of last
  /// month for "this month").
  spendDown,
  spendUp,

  /// The category that moved most against the period before.
  categoryUp,
  categoryDown,

  /// Spending went over income in the period.
  overspent,

  /// The share of income kept.
  saved,

  /// The largest category's share of spending.
  topShare,

  /// Days with no spending at all (periods counted in days).
  noSpendDays,

  /// The day with the most spending (periods counted in days).
  biggestDay,
}

enum PerfNoteTone { positive, info, warning }

/// One short sentence about the period shown on the Performance tab, with
/// its figures. Every figure comes from the user's own records.
class PerfNote {
  const PerfNote(this.kind, this.tone,
      {this.amount, this.percent, this.category, this.date, this.count});

  final PerfNoteKind kind;
  final PerfNoteTone tone;
  final Money? amount;

  /// 0.25 = 25 %, always positive (the sentence says up or down).
  final double? percent;
  final String? category;
  final DateTime? date;
  final int? count;
}

/// The notes for a period: at most three, the most useful first, each one
/// only when the records say something worth saying. Pure and on the
/// device; no guessing: a note whose comparison has nothing behind it
/// (no spending in the period before, too few days) is left out.
abstract final class PerfNotes {
  static const int max = 3;

  /// Changes smaller than this are noise, not news.
  static const double minChange = 0.05;
  static const double minCategoryChange = 0.20;

  /// A category's move must also be a real share of the spending.
  static const double minCategoryWeight = 0.05;
  static const double minTopShare = 0.30;
  static const double minSaved = 0.10;

  static List<PerfNote> of(PerfData d) {
    final String cur = d.currency;
    final int spent = d.summary.expense.minorUnits;
    final int before = d.previous.expense.minorUnits;
    final int income = d.summary.income.minorUnits;
    final List<PerfNote> out = <PerfNote>[];

    // ① Spending against the period before.
    if (spent > 0 && before > 0) {
      final int diff = spent - before;
      final double pct = diff.abs() / before;
      if (pct >= minChange) {
        out.add(PerfNote(
          diff < 0 ? PerfNoteKind.spendDown : PerfNoteKind.spendUp,
          diff < 0 ? PerfNoteTone.positive : PerfNoteTone.warning,
          amount: Money(diff.abs(), cur),
          percent: pct,
        ));
      }
    }

    // ② The category that moved most.
    final PerfNote? mover = _mover(d.expenseByCategory,
        d.previousExpenseByCategory, spent, before, cur);
    if (mover != null) out.add(mover);

    // ③ Income kept, or spending over income.
    if (income > 0) {
      final int net = income - spent;
      if (net < 0) {
        out.add(PerfNote(PerfNoteKind.overspent, PerfNoteTone.warning,
            amount: Money(-net, cur)));
      } else if (net / income >= minSaved) {
        out.add(PerfNote(PerfNoteKind.saved, PerfNoteTone.positive,
            percent: net / income));
      }
    }

    // ④ Where most of it went (when it is not the category above).
    final List<CategoryTotal> cats = d.expenseByCategory;
    if (spent > 0 && cats.length >= 2 && cats.first.category != mover?.category) {
      final double share = cats.first.amount.minorUnits / spent;
      if (share >= minTopShare) {
        out.add(PerfNote(PerfNoteKind.topShare, PerfNoteTone.info,
            category: cats.first.category, percent: share));
      }
    }

    // ⑤ ⑥ Day by day (only when the period is counted in days).
    if (_daily(d) && spent > 0) {
      final int days = d.todayIndex + 1;
      int none = 0;
      int best = -1;
      for (int i = 0; i < days; i++) {
        final int v = d.expense[i];
        if (v == 0) none++;
        if (best < 0 || v > d.expense[best]) best = i;
      }
      if (days >= 7 && none >= 3) {
        out.add(PerfNote(PerfNoteKind.noSpendDays, PerfNoteTone.positive,
            count: none));
      }
      if (days >= 3 && best >= 0 && d.expense[best] > 0) {
        out.add(PerfNote(PerfNoteKind.biggestDay, PerfNoteTone.info,
            date: d.window.bucketStarts[best],
            amount: Money(d.expense[best], cur)));
      }
    }

    return out.take(max).toList(growable: false);
  }

  static bool _daily(PerfData d) {
    final List<DateTime> b = d.window.bucketStarts;
    if (d.window.monthly || b.length < 2) return false;
    return b[1].difference(b[0]).inDays == 1;
  }

  static PerfNote? _mover(List<CategoryTotal> now, List<CategoryTotal> then,
      int spent, int before, String cur) {
    if (spent <= 0 || before <= 0) return null;
    final Map<String, int> prev = <String, int>{
      for (final CategoryTotal t in then) t.category: t.amount.minorUnits,
    };
    CategoryTotal? up;
    int upDiff = 0;
    for (final CategoryTotal t in now) {
      final int p = prev[t.category] ?? 0;
      final int diff = t.amount.minorUnits - p;
      if (p > 0 &&
          diff > upDiff &&
          diff / p >= minCategoryChange &&
          diff / spent >= minCategoryWeight) {
        up = t;
        upDiff = diff;
      }
    }
    if (up != null) {
      return PerfNote(PerfNoteKind.categoryUp, PerfNoteTone.warning,
          category: up.category,
          amount: Money(upDiff, cur),
          percent: upDiff / prev[up.category]!);
    }
    final Map<String, int> curr = <String, int>{
      for (final CategoryTotal t in now) t.category: t.amount.minorUnits,
    };
    String? down;
    int downDiff = 0;
    for (final CategoryTotal t in then) {
      final int p = t.amount.minorUnits;
      final int diff = p - (curr[t.category] ?? 0);
      if (p > 0 &&
          diff > downDiff &&
          diff / p >= minCategoryChange &&
          diff / before >= minCategoryWeight) {
        down = t.category;
        downDiff = diff;
      }
    }
    if (down == null) return null;
    return PerfNote(PerfNoteKind.categoryDown, PerfNoteTone.positive,
        category: down,
        amount: Money(downDiff, cur),
        percent: downDiff / prev[down]!);
  }
}

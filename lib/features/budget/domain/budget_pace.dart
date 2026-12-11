/// Where "today" sits in a budget month, for the small mark on budget bars.
///
/// 60% of a food budget gone on the 25th is fine; on the 5th it is not. The
/// colour alone can't tell those apart, the mark can: a bar ahead of it is
/// spending faster than the month is passing. The colour never changes with
/// the date, so the mark only informs, it never alarms.
///
/// Only for steady day-to-day spending ([Catalog.steadySpending]): rent,
/// bills or school fees are paid once, often on the 1st, and a mark would
/// call that "too fast" when it is simply how they are paid.
///
/// Pure (no Flutter, no providers) so it can be tested on its own.
library;

abstract final class BudgetPace {
  /// The share of [year]/[month] passed by the end of [now]'s day (the 15th
  /// of a 30-day month → 0.5). Null when [now] is not in that month: a past
  /// month is over and a future one hasn't started, so there is no "today".
  static double? monthElapsed(int year, int month, DateTime now) {
    if (now.year != year || now.month != month) return null;
    // Day zero of the next month is the last day of this one.
    final int days = DateTime(year, month + 1, 0).day;
    return now.day / days;
  }
}

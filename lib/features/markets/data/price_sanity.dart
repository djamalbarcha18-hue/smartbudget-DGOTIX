import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/markets/data/price_history.dart';
import 'package:smartbudget/features/markets/domain/market_models.dart';

/// Guards against a source sending a wrong price (security audit L-10).
///
/// A new price far off the last good one (a misplaced decimal, a unit
/// mix-up) is refused and the last good one stays shown. The last good price
/// is trusted only for [trustFor]: a move that lasts longer is real, and is
/// then taken, so a price can never stay stuck.
abstract final class PriceSanity {
  static const Duration trustFor = Duration(days: 3);

  /// Parallel (Square) rates: more than twice, or under half, the last one.
  static const double maxParallelJump = 2;

  /// Whether a last good price dated [at] may still judge a new one.
  static bool recent(DateTime? at, [DateTime? now]) =>
      at != null && (now ?? AppClock.now()).difference(at) <= trustFor;

  /// [next] with each quote that is far off its [previous] one (same
  /// currency, still recent) replaced by that previous quote; [replaced]
  /// tells whether any was, so the caller keeps the old copy cached.
  static ({List<FxQuote> quotes, bool replaced}) mergeParallel(
    List<FxQuote> previous,
    List<FxQuote> next, {
    double maxRatio = maxParallelJump,
    DateTime? now,
  }) {
    bool replaced = false;
    final List<FxQuote> out = <FxQuote>[];
    for (final FxQuote q in next) {
      FxQuote? before;
      for (final FxQuote p in previous) {
        if (p.currency == q.currency) before = p;
      }
      if (before != null &&
          recent(before.updatedAt, now) &&
          (!_ok(before.buy, q.buy, maxRatio) ||
              !_ok(before.sell, q.sell, maxRatio) ||
              !_ok(before.rate, q.rate, maxRatio))) {
        out.add(before);
        replaced = true;
      } else {
        out.add(q);
      }
    }
    return (quotes: out, replaced: replaced);
  }

  static bool _ok(double? before, double? value, double maxRatio) =>
      value == null ||
      before == null ||
      PriceHistory.plausible(before, value, maxRatio: maxRatio);
}

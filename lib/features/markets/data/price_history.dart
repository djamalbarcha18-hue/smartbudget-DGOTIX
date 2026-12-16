import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// One observed price: [t] is milliseconds since epoch (UTC), [v] the value.
class PricePoint {
  const PricePoint(this.t, this.v);
  final int t;
  final double v;

  List<num> toJson() => <num>[t, v];

  static PricePoint? fromJson(Object? j) {
    if (j is! List || j.length < 2) return null;
    final Object? t = j[0];
    final Object? v = j[1];
    if (t is! num || v is! num) return null;
    final double d = v.toDouble();
    if (!d.isFinite || d <= 0) return null;
    return PricePoint(t.toInt(), d);
  }
}

/// A short on-device price history, used where a free source gives only
/// today's price (gold-api.com spot, open.er-api.com FX): every price the app
/// fetches anyway is noted here, and the 24-hour change and the 7-day line
/// are read back from it. Nothing is ever fetched for it, and nothing is
/// invented: with no point old enough there is simply no change to show.
///
/// Pure helpers (tested without storage) plus a tiny store.
abstract final class PriceHistory {
  /// At most one point per [bucket]; a newer price in the same bucket
  /// replaces the last one.
  static const Duration bucket = Duration(hours: 1);

  /// Points older than this are dropped.
  static const Duration keep = Duration(days: 8);

  /// The reference for the "24 h" change is the point closest to 24 hours
  /// ago whose age lies in [minRefAge, maxRefAge].
  static const Duration minRefAge = Duration(hours: 20);
  static const Duration maxRefAge = Duration(hours: 48);

  /// The line covers this window, and is drawn only when its points span at
  /// least [minSpan] (a few minutes of one day would be a flat, empty line).
  static const Duration window = Duration(days: 7);
  static const Duration minSpan = Duration(hours: 20);

  /// [points] with [p] added (sorted, one per bucket, old ones dropped).
  static List<PricePoint> add(List<PricePoint> points, PricePoint p) {
    final List<PricePoint> out = <PricePoint>[
      for (final PricePoint q in points)
        if (p.t - q.t < keep.inMilliseconds && q.t <= p.t) q,
    ]..sort((PricePoint a, PricePoint b) => a.t.compareTo(b.t));
    final int b = bucket.inMilliseconds;
    if (out.isNotEmpty && out.last.t ~/ b == p.t ~/ b) out.removeLast();
    out.add(p);
    return out;
  }

  /// Whether [value] is believable next to [previous], the last good price
  /// of the same series (security audit L-10). A source that sends a price
  /// [maxRatio] times higher or lower than the last one (a misplaced decimal,
  /// grams for ounces) is wrong, not news: the caller keeps the last good
  /// price instead. With no previous price, anything positive passes.
  static bool plausible(double? previous, double value,
      {required double maxRatio}) {
    if (!value.isFinite || value <= 0) return false;
    if (previous == null || !previous.isFinite || previous <= 0) return true;
    final double r = value > previous ? value / previous : previous / value;
    return r <= maxRatio;
  }

  /// The point to compare the latest one with, or null.
  static PricePoint? reference(List<PricePoint> points, int nowMs) {
    const int target = 24 * 60 * 60 * 1000;
    PricePoint? best;
    int bestGap = 0;
    for (final PricePoint q in points) {
      final int age = nowMs - q.t;
      if (age < minRefAge.inMilliseconds || age > maxRefAge.inMilliseconds) {
        continue;
      }
      final int gap = (age - target).abs();
      if (best == null || gap < bestGap) {
        best = q;
        bestGap = gap;
      }
    }
    return best;
  }

  /// Change in percent of the latest point against [reference], or null.
  static double? changePct(List<PricePoint> points, int nowMs) {
    if (points.isEmpty) return null;
    final PricePoint? ref = reference(points, nowMs);
    if (ref == null || ref.v == 0) return null;
    return (points.last.v - ref.v) / ref.v * 100;
  }

  /// The values of the last [window], or null when too short to draw.
  static List<double>? spark(List<PricePoint> points, int nowMs) {
    final List<PricePoint> w = <PricePoint>[
      for (final PricePoint q in points)
        if (nowMs - q.t <= window.inMilliseconds) q,
    ];
    if (w.length < 3 || w.last.t - w.first.t < minSpan.inMilliseconds) {
      return null;
    }
    return <double>[for (final PricePoint q in w) q.v];
  }
}

/// The saved histories, one per series key ("XAU", "fx_USD_EUR"…). Kept out
/// of the market cache's prefix, so a manual refresh never clears them.
class PriceHistoryStore {
  const PriceHistoryStore();

  static const String _prefix = 'sb_phist_';

  Future<List<PricePoint>> read(String key) async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      final String? raw = p.getString('$_prefix$key');
      if (raw == null || raw.isEmpty) return const <PricePoint>[];
      final Object? list = jsonDecode(raw);
      if (list is! List) return const <PricePoint>[];
      return <PricePoint>[
        for (final Object? j in list)
          if (PricePoint.fromJson(j) case final PricePoint q) q,
      ]..sort((PricePoint a, PricePoint b) => a.t.compareTo(b.t));
    } catch (_) {
      return const <PricePoint>[];
    }
  }

  /// Notes [value] at [at] and returns the updated history.
  Future<List<PricePoint>> record(String key, double value, DateTime at) async {
    final List<PricePoint> now = await read(key);
    if (!value.isFinite || value <= 0) return now;
    final List<PricePoint> next =
        PriceHistory.add(now, PricePoint(at.millisecondsSinceEpoch, value));
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setString('$_prefix$key',
          jsonEncode(<Object>[for (final PricePoint q in next) q.toJson()]));
    } catch (_) {
      // Best-effort: the history is a nicety, never needed for a price.
    }
    return next;
  }
}

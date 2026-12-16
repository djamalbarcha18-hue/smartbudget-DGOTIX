import 'package:smartbudget/features/markets/data/market_http.dart';
import 'package:smartbudget/features/markets/data/price_history.dart';
import 'package:smartbudget/features/markets/data/price_sanity.dart';
import 'package:smartbudget/features/markets/data/rate_cache.dart';
import 'package:smartbudget/features/markets/domain/market_models.dart';
import 'package:smartbudget/features/markets/domain/market_repository.dart';

/// Official mid-market FX rates from open.er-api.com (keyless, CORS-enabled).
///
/// Response: `{ result:"success", rates:{DZD:.., EUR:..}, time_last_update_unix, provider }`.
class OpenErApiFxRepository implements FxRatesRepository {
  OpenErApiFxRepository({MarketHttp? http, RateCache? cache})
      : _http = http ?? const MarketHttp(),
        _cache = cache ?? const RateCache();

  final MarketHttp _http;
  final RateCache _cache;

  static const String _cacheKey = 'fx_usd';
  static const Duration _ttl = Duration(hours: 1);
  static final Uri _url = Uri.parse('https://open.er-api.com/v6/latest/USD');

  /// A rate more than three times, or under a third of, the last good one
  /// is a source error rather than a devaluation (audit L-10).
  static const double maxRateJump = 3;

  /// [next] with each rate that is far off its value in [previous] replaced
  /// by that previous value. Rates new to [next] pass as they are.
  static Map<String, dynamic> saneRates(
      Map<String, dynamic> previous, Map<String, dynamic> next) {
    return <String, dynamic>{
      for (final MapEntry<String, dynamic> e in next.entries)
        e.key: _keep(asDoubleOrNull(previous[e.key]), e.value),
    };
  }

  static dynamic _keep(double? previous, dynamic value) {
    final double? v = asDoubleOrNull(value);
    if (v == null) return previous ?? value;
    return PriceHistory.plausible(previous, v, maxRatio: maxRateJump)
        ? value
        : previous;
  }

  @override
  Future<FxSnapshot> latestVsUsd() async {
    final dynamic cached = await _cache.read(_cacheKey, maxAge: _ttl);
    if (cached is Map) return FxSnapshot.fromErApi(Map<String, dynamic>.from(cached));

    try {
      final dynamic data = await _http.getJson(_url);
      if (data is Map && data['result'] == 'success') {
        final Map<String, dynamic> map = Map<String, dynamic>.from(data);
        final dynamic stale = await _cache.readStale(_cacheKey);
        if (stale is Map &&
            stale['rates'] is Map &&
            map['rates'] is Map &&
            PriceSanity.recent(FxSnapshot.fromErApi(
                    Map<String, dynamic>.from(stale))
                .updatedAt)) {
          final Map<String, dynamic> got =
              Map<String, dynamic>.from(map['rates'] as Map);
          final Map<String, dynamic> kept = saneRates(
              Map<String, dynamic>.from(stale['rates'] as Map), got);
          if (kept.keys.any((String k) => kept[k] != got[k])) {
            // A wild rate: shown as the last good one, and the last good
            // copy stays cached (audit L-10).
            map['rates'] = kept;
            return FxSnapshot.fromErApi(map);
          }
        }
        await _cache.write(_cacheKey, map);
        return FxSnapshot.fromErApi(map);
      }
      throw MarketFetchException('unexpected FX payload');
    } catch (_) {
      final dynamic stale = await _cache.readStale(_cacheKey);
      if (stale is Map) return FxSnapshot.fromErApi(Map<String, dynamic>.from(stale));
      rethrow;
    }
  }
}

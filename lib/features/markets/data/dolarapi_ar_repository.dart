import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/markets/data/market_http.dart';
import 'package:smartbudget/features/markets/data/price_sanity.dart';
import 'package:smartbudget/features/markets/data/rate_cache.dart';
import 'package:smartbudget/features/markets/domain/market_config.dart';
import 'package:smartbudget/features/markets/domain/market_models.dart';
import 'package:smartbudget/features/markets/domain/market_repository.dart';

/// Argentina parallel ("blue") USD market from dolarapi.com (keyless, CORS).
///
/// Response: `{ compra: <buy>, venta: <sell>, fechaActualizacion: "ISO" }`.
/// Only the USD blue rate is exposed reliably; other pairs stay unavailable.
class DolarApiArRepository implements ParallelMarketRepository {
  DolarApiArRepository({MarketHttp? http, RateCache? cache})
      : _http = http ?? const MarketHttp(),
        _cache = cache ?? const RateCache();

  final MarketHttp _http;
  final RateCache _cache;

  @override
  String get id => 'dolarapi_ar';
  @override
  String get source => 'dolarapi.com (blue)';

  static const String _cacheKey = 'par_ar';
  static const Duration _ttl = Duration(minutes: 30);
  static final Uri _url = Uri.parse('https://dolarapi.com/v1/dolares/blue');

  @override
  Future<List<FxQuote>> quotes(CountryMarket market) async {
    Map<String, dynamic>? data;
    final dynamic cached = await _cache.read(_cacheKey, maxAge: _ttl);
    if (cached is Map) data = Map<String, dynamic>.from(cached);

    if (data == null) {
      final dynamic old = await _cache.readStale(_cacheKey);
      final Map<String, dynamic>? stale =
          old is Map ? Map<String, dynamic>.from(old) : null;
      try {
        final dynamic fetched = await _http.getJson(_url);
        if (fetched is Map) {
          final Map<String, dynamic> got = Map<String, dynamic>.from(fetched);
          // A rate far off the last good one is a source error (audit
          // L-10): the last good one is shown and stays cached.
          final ({List<FxQuote> quotes, bool replaced}) checked =
              PriceSanity.mergeParallel(
                  stale == null ? const <FxQuote>[] : parse(stale, market, source),
                  parse(got, market, source));
          if (!checked.replaced) await _cache.write(_cacheKey, got);
          return checked.quotes;
        }
      } catch (_) {
        if (stale == null) return const <FxQuote>[]; // never fabricate
        data = stale;
      }
    }

    return parse(data ?? <String, dynamic>{}, market, source);
  }

  /// Pure parser (unit-tested).
  static List<FxQuote> parse(
    Map<String, dynamic> data,
    CountryMarket market,
    String source,
  ) {
    final double? buy = asDoubleOrNull(data['compra']);
    final double? sell = asDoubleOrNull(data['venta']);
    if (buy == null && sell == null) return const <FxQuote>[];
    DateTime updated = AppClock.now();
    final dynamic f = data['fechaActualizacion'];
    if (f is String) {
      final DateTime? p = DateTime.tryParse(f);
      if (p != null) updated = p;
    }
    return <FxQuote>[
      FxQuote(
        currency: 'USD',
        baseCurrency: market.base,
        country: market.country,
        marketType: MarketType.parallel,
        buy: buy,
        sell: sell,
        source: source,
        updatedAt: updated,
      ),
    ];
  }
}

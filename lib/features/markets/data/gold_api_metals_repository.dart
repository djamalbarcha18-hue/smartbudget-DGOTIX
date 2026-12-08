import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/markets/data/market_http.dart';
import 'package:smartbudget/features/markets/data/price_history.dart';
import 'package:smartbudget/features/markets/data/rate_cache.dart';
import 'package:smartbudget/features/markets/domain/commodity_config.dart';
import 'package:smartbudget/features/markets/domain/commodity_models.dart';
import 'package:smartbudget/features/markets/domain/market_category.dart';
import 'package:smartbudget/features/markets/domain/market_data_provider.dart';
import 'package:smartbudget/features/markets/domain/market_models.dart' show asDoubleOrNull;

/// Precious-metals spot from gold-api.com (keyless, USD per troy ounce).
///
/// Response: `{ name, price, symbol, updatedAt }`. Prices are indicative /
/// delayed and labelled as such; on failure a metal is marked unavailable
/// rather than fabricated.
///
/// The source gives today's price only, so each fetched price is noted in a
/// small on-device history ([PriceHistoryStore]); the 24-hour change and the
/// 7-day line come from it once it holds a point old enough.
class GoldApiMetalsRepository implements MarketDataProvider {
  GoldApiMetalsRepository(
      {MarketHttp? http, RateCache? cache, PriceHistoryStore? history})
      : _http = http ?? const MarketHttp(),
        _cache = cache ?? const RateCache(),
        _history = history ?? const PriceHistoryStore();

  final MarketHttp _http;
  final RateCache _cache;
  final PriceHistoryStore _history;

  @override
  MarketCategory get category => MarketCategory.preciousMetals;

  static const Duration _ttl = Duration(minutes: 15);

  @override
  Future<List<CommodityQuote>> fetch(List<CommoditySpec> specs) async {
    final List<CommodityQuote> out = <CommodityQuote>[];
    for (final CommoditySpec spec in specs) {
      out.add(await _one(spec));
    }
    return out;
  }

  Future<CommodityQuote> _one(CommoditySpec spec) async {
    final String sym = spec.apiSymbol ?? spec.code;
    final String key = 'metal_$sym';
    Map<String, dynamic>? data;
    bool fresh = false;

    final dynamic cached = await _cache.read(key, maxAge: _ttl);
    if (cached is Map) data = Map<String, dynamic>.from(cached);

    if (data == null) {
      try {
        final dynamic fetched =
            await _http.getJson(Uri.parse('https://api.gold-api.com/price/$sym'));
        if (fetched is Map) {
          data = Map<String, dynamic>.from(fetched);
          await _cache.write(key, data);
          fresh = true;
        }
      } catch (_) {
        final dynamic stale = await _cache.readStale(key);
        if (stale is Map) data = Map<String, dynamic>.from(stale);
      }
    }

    final CommodityQuote base = parse(spec, data);
    final double? price = base.priceUsd;
    if (price == null) return base;
    final List<PricePoint> points = fresh
        ? await _history.record(sym, price, base.updatedAt)
        : await _history.read(sym);
    return parse(spec, data,
        history: points, nowMs: AppClock.now().millisecondsSinceEpoch);
  }

  /// Pure parser (unit-tested). With a [history], the 24-hour change and the
  /// trend line are added when it holds enough points.
  static CommodityQuote parse(CommoditySpec spec, Map<String, dynamic>? data,
      {List<PricePoint>? history, int? nowMs}) {
    final double? price = data == null ? null : asDoubleOrNull(data['price']);
    if (price == null) return _unavailable(spec);
    DateTime updated = AppClock.now();
    final dynamic u = data!['updatedAt'];
    if (u is String) {
      final DateTime? p = DateTime.tryParse(u);
      if (p != null) updated = p;
    }
    final int now = nowMs ?? AppClock.now().millisecondsSinceEpoch;
    final List<PricePoint> h = history ?? const <PricePoint>[];
    final PricePoint? ref = PriceHistory.reference(h, now);
    return CommodityQuote(
      code: spec.code,
      nameEn: spec.nameEn,
      nameAr: spec.nameAr,
      category: spec.category,
      unitLabel: spec.unitLabel,
      currency: 'USD',
      priceUsd: price,
      previousUsd: ref?.v,
      change24h: PriceHistory.changePct(h, now),
      sparkline: PriceHistory.spark(h, now),
      source: 'gold-api.com',
      updatedAt: updated,
      quality: PriceQuality.delayed,
    );
  }

  static CommodityQuote _unavailable(CommoditySpec spec) => CommodityQuote(
        code: spec.code,
        nameEn: spec.nameEn,
        nameAr: spec.nameAr,
        category: spec.category,
        unitLabel: spec.unitLabel,
        currency: 'USD',
        source: 'gold-api.com',
        updatedAt: AppClock.now(),
        quality: PriceQuality.unavailable,
      );
}

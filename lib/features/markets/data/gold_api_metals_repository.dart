import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/markets/data/market_http.dart';
import 'package:smartbudget/features/markets/data/price_history.dart';
import 'package:smartbudget/features/markets/data/price_sanity.dart';
import 'package:smartbudget/features/markets/data/rate_cache.dart';
import 'package:smartbudget/features/markets/domain/commodity_config.dart';
import 'package:smartbudget/features/markets/domain/commodity_models.dart';
import 'package:smartbudget/features/markets/domain/market_category.dart';
import 'package:smartbudget/features/markets/domain/market_data_provider.dart';
import 'package:smartbudget/features/markets/domain/market_models.dart' show asDoubleOrNull;

/// Metal prices from gold-api.com (keyless): precious metals in USD per troy
/// ounce, copper (HG, COMEX) in USD per pound, shown per tonne.
///
/// Response: `{ name, price, symbol, updatedAt }`. The source updates every
/// few seconds, so prices are near real time; they are kept [_ttl] at most,
/// and refreshed every minute while the Markets page is open. On failure a
/// metal is marked unavailable rather than fabricated.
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

  /// Just under a minute, so the page's one-minute refresh always brings a
  /// new price.
  static const Duration _ttl = Duration(seconds: 50);

  /// A metal price more than twice, or under half, the last good one is
  /// refused (audit L-10). Real moves stay well inside: even silver's
  /// sharpest days are near 30%.
  static const double maxMetalJump = 2;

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
      Map<String, dynamic>? stale;
      final dynamic old = await _cache.readStale(key);
      if (old is Map) stale = Map<String, dynamic>.from(old);
      try {
        final dynamic fetched =
            await _http.getJson(Uri.parse('https://api.gold-api.com/price/$sym'));
        if (fetched is Map) {
          final Map<String, dynamic> got = Map<String, dynamic>.from(fetched);
          // A price far off the last good one is a source error: kept out
          // of the cache and the history; the last good price stays shown.
          final double? next = parse(spec, got).priceUsd;
          // Judged only against a recent price: a lasting move is real.
          final CommodityQuote? before = stale == null ? null : parse(spec, stale);
          final double? last =
              PriceSanity.recent(before?.updatedAt) ? before?.priceUsd : null;
          if (next != null &&
              PriceHistory.plausible(last, next, maxRatio: maxMetalJump)) {
            data = got;
            await _cache.write(key, data);
            fresh = true;
          } else {
            data = stale;
          }
        }
      } catch (_) {
        data = stale;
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
    final double? raw = data == null ? null : asDoubleOrNull(data['price']);
    if (raw == null || raw <= 0) return _unavailable(spec);
    final double price = toUnit(spec, raw);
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
      quality: PriceQuality.nearRealtime,
    );
  }

  static const double poundsPerTonne = 2204.62262185;

  /// The source's price in the spec's unit: copper comes per pound and is
  /// shown per tonne. A price already in tonne range (thousands of dollars)
  /// is kept as it is.
  static double toUnit(CommoditySpec spec, double raw) =>
      spec.unitLabel == 'USD/t' && raw < 100 ? raw * poundsPerTonne : raw;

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

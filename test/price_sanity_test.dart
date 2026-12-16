import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/features/markets/data/gold_api_metals_repository.dart';
import 'package:smartbudget/features/markets/data/market_http.dart';
import 'package:smartbudget/features/markets/data/open_erapi_fx_repository.dart';
import 'package:smartbudget/features/markets/data/price_history.dart';
import 'package:smartbudget/features/markets/data/rate_cache.dart';
import 'package:smartbudget/features/markets/domain/commodity_config.dart';
import 'package:smartbudget/features/markets/domain/commodity_models.dart';
import 'package:smartbudget/features/markets/domain/market_category.dart';

/// Serves the prices queued in [answers], one per call.
class _QueuedHttp extends MarketHttp {
  _QueuedHttp(this.answers);
  final List<Object?> answers;

  @override
  Future<dynamic> getJson(Uri url) async => answers.removeAt(0);
}

/// Never fresh, so every fetch goes to the source; the last good value is
/// still kept (readStale/write are the real ones).
class _AlwaysExpiredCache extends RateCache {
  const _AlwaysExpiredCache();

  @override
  Future<dynamic> read(String key, {required Duration maxAge}) async => null;
}

const CommoditySpec _gold = CommoditySpec(
  code: 'XAU',
  nameEn: 'Gold',
  nameAr: 'الذهب',
  category: MarketCategory.preciousMetals,
  unitLabel: 'USD/oz',
  providerId: 'gold_api',
  apiSymbol: 'XAU',
);

void main() {
  group('PriceHistory.plausible (audit L-10)', () {
    test('no previous price: any positive price passes', () {
      expect(PriceHistory.plausible(null, 2650, maxRatio: 2), isTrue);
    });
    test('ordinary moves pass, both ways', () {
      expect(PriceHistory.plausible(2650, 2700, maxRatio: 2), isTrue);
      expect(PriceHistory.plausible(32, 23, maxRatio: 2), isTrue); // -28%
    });
    test('a misplaced decimal or a unit mix-up is refused', () {
      expect(PriceHistory.plausible(2650, 265, maxRatio: 2), isFalse);
      expect(PriceHistory.plausible(2650, 26500, maxRatio: 2), isFalse);
      expect(PriceHistory.plausible(2650, 85.2, maxRatio: 2), isFalse); // per gram
    });
    test('zero, negative and non-numbers are refused', () {
      expect(PriceHistory.plausible(2650, 0, maxRatio: 2), isFalse);
      expect(PriceHistory.plausible(2650, -1, maxRatio: 2), isFalse);
      expect(PriceHistory.plausible(2650, double.nan, maxRatio: 2), isFalse);
    });
  });

  group('OpenErApiFxRepository.saneRates', () {
    test('keeps believable rates and replaces wild ones by the last good one',
        () {
      final Map<String, dynamic> out = OpenErApiFxRepository.saneRates(
        <String, dynamic>{'EUR': 0.92, 'DZD': 134.5, 'EGP': 30.9},
        <String, dynamic>{'EUR': 0.93, 'DZD': 13.45, 'EGP': 48.0, 'NEW': 7.0},
      );
      expect(out['EUR'], 0.93); // normal move
      expect(out['DZD'], 134.5); // ten times off: the last good rate stays
      expect(out['EGP'], 48.0); // a real devaluation (+55%) passes
      expect(out['NEW'], 7.0); // nothing to compare with
    });
  });

  group('GoldApiMetalsRepository keeps the last good price', () {
    setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

    test('a price ten times off is not shown, cached or recorded', () async {
      final _QueuedHttp http = _QueuedHttp(<Object?>[
        <String, dynamic>{'price': 2650.0, 'updatedAt': '2026-12-16T10:00:00Z'},
        <String, dynamic>{'price': 265.0, 'updatedAt': '2026-12-16T10:01:00Z'},
        <String, dynamic>{'price': 2672.0, 'updatedAt': '2026-12-16T10:02:00Z'},
      ]);
      final GoldApiMetalsRepository repo = GoldApiMetalsRepository(
          http: http, cache: const _AlwaysExpiredCache());

      final CommodityQuote first = (await repo.fetch(<CommoditySpec>[_gold])).single;
      expect(first.priceUsd, 2650.0);

      final CommodityQuote wild = (await repo.fetch(<CommoditySpec>[_gold])).single;
      expect(wild.priceUsd, 2650.0, reason: 'the wrong 265 is refused');

      final CommodityQuote next = (await repo.fetch(<CommoditySpec>[_gold])).single;
      expect(next.priceUsd, 2672.0, reason: 'the next good price is taken');

      final List<PricePoint> h = await const PriceHistoryStore().read('XAU');
      expect(h.map((PricePoint p) => p.v), isNot(contains(265.0)));
    });

    test('with no earlier price, a first price is taken as it is', () async {
      final GoldApiMetalsRepository repo = GoldApiMetalsRepository(
        http: _QueuedHttp(<Object?>[
          <String, dynamic>{'price': 2650.0, 'updatedAt': '2026-12-16T10:00:00Z'},
        ]),
        cache: const _AlwaysExpiredCache(),
      );
      final CommodityQuote q = (await repo.fetch(<CommoditySpec>[_gold])).single;
      expect(q.priceUsd, 2650.0);
    });
  });
}

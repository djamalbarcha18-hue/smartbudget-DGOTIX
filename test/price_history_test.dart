import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/features/markets/application/markets_controllers.dart';
import 'package:smartbudget/features/markets/data/gold_api_metals_repository.dart';
import 'package:smartbudget/features/markets/data/price_history.dart';
import 'package:smartbudget/features/markets/domain/commodity_config.dart';
import 'package:smartbudget/features/markets/domain/commodity_models.dart';
import 'package:smartbudget/features/markets/domain/market_category.dart';

const int _h = 60 * 60 * 1000;

void main() {
  final int now = DateTime.utc(2026, 12, 8, 12).millisecondsSinceEpoch;

  group('PriceHistory.add', () {
    test('keeps one point per hour, the newest', () {
      List<PricePoint> h = <PricePoint>[];
      h = PriceHistory.add(h, PricePoint(now, 100));
      h = PriceHistory.add(h, PricePoint(now + 10 * 60 * 1000, 101));
      expect(h.length, 1);
      expect(h.single.v, 101);
      h = PriceHistory.add(h, PricePoint(now + _h, 102));
      expect(h.length, 2);
    });

    test('drops points older than eight days', () {
      List<PricePoint> h = <PricePoint>[PricePoint(now - 9 * 24 * _h, 90)];
      h = PriceHistory.add(h, PricePoint(now, 100));
      expect(h.map((PricePoint p) => p.v).toList(), <double>[100]);
    });
  });

  group('PriceHistory.changePct', () {
    test('compares with the point closest to 24 hours ago', () {
      final List<PricePoint> h = <PricePoint>[
        PricePoint(now - 30 * _h, 95),
        PricePoint(now - 24 * _h, 100),
        PricePoint(now - 2 * _h, 104),
        PricePoint(now, 102),
      ];
      expect(PriceHistory.changePct(h, now), closeTo(2.0, 1e-9));
    });

    test('no change without a point old enough (never invented)', () {
      final List<PricePoint> h = <PricePoint>[
        PricePoint(now - 5 * _h, 100),
        PricePoint(now, 102),
      ];
      expect(PriceHistory.changePct(h, now), isNull);
      expect(PriceHistory.changePct(const <PricePoint>[], now), isNull);
    });

    test('ignores a reference older than two days', () {
      final List<PricePoint> h = <PricePoint>[
        PricePoint(now - 72 * _h, 80),
        PricePoint(now, 100),
      ];
      expect(PriceHistory.changePct(h, now), isNull);
    });
  });

  group('PriceHistory.spark', () {
    test('needs three points spanning most of a day', () {
      final List<PricePoint> short = <PricePoint>[
        PricePoint(now - 3 * _h, 1),
        PricePoint(now - 2 * _h, 2),
        PricePoint(now, 3),
      ];
      expect(PriceHistory.spark(short, now), isNull);
      final List<PricePoint> day = <PricePoint>[
        PricePoint(now - 26 * _h, 1),
        PricePoint(now - 12 * _h, 2),
        PricePoint(now, 3),
      ];
      expect(PriceHistory.spark(day, now), <double>[1, 2, 3]);
    });
  });

  group('PricePoint.fromJson', () {
    test('rejects bad entries', () {
      expect(PricePoint.fromJson(<Object>[1, 2.5])?.v, 2.5);
      expect(PricePoint.fromJson(<Object>[1, 0]), isNull);
      expect(PricePoint.fromJson('x'), isNull);
      expect(PricePoint.fromJson(<Object>[1]), isNull);
    });
  });

  group('PriceHistoryStore', () {
    test('records and reads back, separately per key', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      const PriceHistoryStore store = PriceHistoryStore();
      await store.record('XAU', 3700, DateTime.fromMillisecondsSinceEpoch(now - 24 * _h));
      final List<PricePoint> h =
          await store.record('XAU', 3774, DateTime.fromMillisecondsSinceEpoch(now));
      expect(h.length, 2);
      expect(PriceHistory.changePct(h, now), closeTo(2.0, 1e-9));
      expect(await store.read('XAG'), isEmpty);
    });
  });

  group('GoldApiMetalsRepository.parse with history', () {
    const CommoditySpec gold = CommoditySpec(
      code: 'XAU',
      nameEn: 'Gold',
      nameAr: 'الذهب',
      category: MarketCategory.preciousMetals,
      unitLabel: 'USD/oz',
      providerId: 'gold_api',
      apiSymbol: 'XAU',
    );

    test('adds the day change and the line once history allows', () {
      final List<PricePoint> h = <PricePoint>[
        PricePoint(now - 24 * _h, 3700),
        PricePoint(now - 12 * _h, 3740),
        PricePoint(now, 3774),
      ];
      final CommodityQuote q = GoldApiMetalsRepository.parse(
        gold,
        <String, dynamic>{'price': 3774, 'updatedAt': '2026-12-08T12:00:00Z'},
        history: h,
        nowMs: now,
      );
      expect(q.change24h, closeTo(2.0, 1e-9));
      expect(q.previousUsd, 3700);
      expect(q.sparkline, <double>[3700, 3740, 3774]);
    });

    test('a first price has no change and no line', () {
      final CommodityQuote q = GoldApiMetalsRepository.parse(
          gold, <String, dynamic>{'price': 3774}, nowMs: now);
      expect(q.priceUsd, 3774);
      expect(q.change24h, isNull);
      expect(q.sparkline, isNull);
    });
  });

  group('FxPulse.pick', () {
    test('leaves the user\'s own currency out', () {
      expect(FxPulse.pick('EUR'), <String>['USD', 'GBP', 'JPY']);
      expect(FxPulse.pick('USD'), <String>['EUR', 'GBP', 'JPY']);
      expect(FxPulse.pick('DZD'), <String>['USD', 'EUR', 'GBP']);
    });
  });
}

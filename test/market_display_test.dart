import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/features/markets/data/gold_api_metals_repository.dart';
import 'package:smartbudget/features/markets/domain/commodity_config.dart';
import 'package:smartbudget/features/markets/domain/commodity_models.dart';
import 'package:smartbudget/features/markets/domain/market_category.dart';
import 'package:smartbudget/features/markets/presentation/commodity_sections.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

void main() {
  group('updatedText', () {
    late AppLocalizations l;
    setUpAll(() async {
      l = await AppLocalizations.delegate.load(const Locale('en'));
    });
    final DateTime now = DateTime(2026, 12, 8, 3, 30);

    test('just now, minutes, hours, then the date', () {
      expect(updatedText(l, now.subtract(const Duration(seconds: 20)), now),
          l.updatedJustNow);
      expect(updatedText(l, now.subtract(const Duration(minutes: 2)), now),
          l.updatedMinutesAgo(2));
      expect(updatedText(l, now.subtract(const Duration(hours: 3)), now),
          l.updatedHoursAgo(3));
      expect(updatedText(l, DateTime(2026, 10, 26, 9, 5), now),
          contains('2026-10-26 09:05'));
    });

    test('units in words', () {
      expect(unitText(l, 'USD/t'), l.perTonne);
      expect(unitText(l, 'USD/dmt'), l.perTonne);
      expect(unitText(l, 'USD/oz'), l.perOunce);
      expect(unitText(l, 'USD/bbl'), l.perBarrel);
      expect(unitText(l, 'USD/bu'), 'USD/bu');
    });
  });

  group('copper from gold-api.com', () {
    final CommoditySpec copper = CommodityConfig.all
        .firstWhere((CommoditySpec s) => s.code == 'XCU');

    test('is live from the COMEX price', () {
      expect(copper.providerId, 'gold_api');
      expect(copper.apiSymbol, 'HG');
      expect(copper.category, MarketCategory.industrialMetals);
    });

    test('a price per pound is shown per tonne', () {
      final CommodityQuote q = GoldApiMetalsRepository.parse(
          copper, <String, dynamic>{'price': 6.0});
      expect(q.priceUsd, closeTo(6.0 * 2204.62262185, 1e-6));
      expect(q.quality, PriceQuality.nearRealtime);
    });

    test('a price already per tonne is kept', () {
      final CommodityQuote q = GoldApiMetalsRepository.parse(
          copper, <String, dynamic>{'price': 13200.0});
      expect(q.priceUsd, 13200.0);
    });
  });
}

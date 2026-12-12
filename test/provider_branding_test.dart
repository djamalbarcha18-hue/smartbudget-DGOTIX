import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/features/markets/presentation/market_attribution.dart';
import 'package:smartbudget/features/receipts/presentation/receipt_scan_button.dart';

/// Provider names stay out of the app's own text (the assistant is DGOTIX
/// AI); only the credits whose
/// free terms require them remain (small linked lines), plus the AI consent
/// and legal pages, where naming the AI provider is a disclosure.
void main() {
  group('market credits', () {
    test('only providers whose terms require it get a credit', () {
      expect(MarketCredit.forSource('open.er-api.com'),
          MarketCredit.exchangeRateApi);
      expect(MarketCredit.forSource('https://www.exchangerate-api.com'),
          MarketCredit.exchangeRateApi);
      expect(MarketCredit.forSource('CoinGecko'), MarketCredit.coinGecko);
      for (final String? s in <String?>[
        'gold-api.com',
        'dolarapi.com',
        'squarealgerie.com',
        'user',
        '',
        null,
      ]) {
        expect(MarketCredit.forSource(s), isNull, reason: '$s');
      }
    });

    test('credits use the wording the providers ask for', () {
      expect(MarketCredit.exchangeRateApi.text, 'Rates By Exchange Rate API');
      expect(MarketCredit.exchangeRateApi.url,
          'https://www.exchangerate-api.com');
      expect(MarketCredit.coinGecko.url, 'https://www.coingecko.com');
    });
  });

  test('UI strings: no data-provider hosts, the assistant is DGOTIX AI',
      () {
    const List<String> hidden = <String>[
      'open.er-api.com',
      'ExchangeRate-API',
      'gold-api.com',
      'dolarapi',
      'squarealgerie',
    ];
    // Naming the AI provider stays where it is a disclosure: the consent.
    bool disclosure(String key) => key.startsWith('aiConsent');
    for (final FileSystemEntity f in Directory('lib/l10n').listSync()) {
      if (!f.path.endsWith('.arb')) continue;
      final Map<String, dynamic> arb =
          jsonDecode(File(f.path).readAsStringSync()) as Map<String, dynamic>;
      arb.forEach((String key, dynamic value) {
        if (key.startsWith('@') || value is! String) return;
        for (final String h in hidden) {
          expect(value.contains(h), isFalse, reason: '${f.path} $key: $h');
        }
        if (!disclosure(key)) {
          expect(value.contains('Gemini'), isFalse,
              reason: '${f.path} $key names the AI provider');
          expect(value.contains('CoinGecko'), isFalse,
              reason: '${f.path} $key names a data provider');
        }
      });
      expect(arb['brandAi'], 'DGOTIX AI', reason: f.path);
    }
  });

  test('scanner errors show only the short cause code', () {
    expect(scanCauseCode('model_400'), 'model_400');
    expect(
        scanCauseCode('model_400 * GenerateContentRequest: models/gemini-x '
            'at https://generativelanguage.googleapis.com is not found'),
        'model_400');
    expect(scanCauseCode('limit_daily'), 'limit_daily');
    expect(scanCauseCode(null), isNull);
    expect(scanCauseCode('  '), isNull);
  });
}

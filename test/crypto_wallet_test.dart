import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/backup/domain/backup_model.dart';
import 'package:smartbudget/features/exchange_rates/domain/exchange_rate_calculator.dart';
import 'package:smartbudget/features/markets/application/crypto_watchlist.dart';
import 'package:smartbudget/features/markets/domain/market_config.dart';
import 'package:smartbudget/features/crypto_wallet/domain/crypto_holding.dart';
import 'package:smartbudget/features/sync/domain/sync_merge.dart';

CryptoHolding _h(String symbol, double amount, {Money? paid}) => CryptoHolding(
      id: 'crypto-$symbol',
      symbol: symbol,
      amount: amount,
      paid: paid,
      createdAt: DateTime(2026, 12, 1),
    );

void main() {
  const Map<String, double> rates = <String, double>{
    'USD': 1,
    'EUR': 0.9,
    'DZD': 135,
  };

  test('a holding survives JSON, note and cost included', () {
    final CryptoHolding h = CryptoHolding(
      id: 'crypto-1',
      symbol: 'btc',
      amount: 0.05,
      note: 'Binance',
      paid: const Money(400000, 'EUR'),
      boughtOn: DateTime(2026, 3, 1),
      createdAt: DateTime(2026, 3, 2),
    );
    final CryptoHolding back = CryptoHolding.fromJson(h.toJson());
    expect(back.symbol, 'BTC');
    expect(back.amount, 0.05);
    expect(back.note, 'Binance');
    expect(back.paid!.minorUnits, 400000);
    expect(back.paid!.currencyCode, 'EUR');
    expect(back.boughtOn, DateTime(2026, 3, 1));
  });

  test('value is the live USD price in the user currency', () {
    final CryptoValue v =
        CryptoValuation.value(_h('BTC', 0.5, paid: const Money(4500000, 'EUR')),
            100000, 'EUR', rates)!;
    expect(v.value.minorUnits, 4500000); // 50 000 USD = 45 000 EUR
    expect(v.gainRatio, 0);
    expect(CryptoValuation.value(_h('BTC', 1), null, 'EUR', rates), isNull);
  });

  test('the summary leaves unpriced coins out, never guesses', () {
    final CryptoSummary s = CryptoValuation.summary(
      <CryptoHolding>[_h('USDT', 100), _h('SOL', 2)],
      <String, double>{'USDT': 1},
      'DZD',
      rates,
    );
    expect(s.total.minorUnits, Money.fromDouble(13500, 'DZD').minorUnits);
    expect(s.unpriced, <String>['SOL']);
    expect(s.gainRatio, isNull);
  });

  test('typed amounts: dot or comma, up to 8 decimals', () {
    expect(CryptoValuation.parseAmount('0.050'), 0.05);
    expect(CryptoValuation.parseAmount('0,050'), 0.05);
    expect(CryptoValuation.parseAmount('1,250.5'), 1250.5);
    expect(CryptoValuation.parseAmount('٠٫٥'), 0.5);
    expect(CryptoValuation.parseAmount('abc'), isNull);
    expect(CryptoValuation.amountText(0.00012345), '0.00012345');
    expect(CryptoValuation.amountText(1200), '1200');
  });

  test('BTC, ETH and USDT are free; the other coins are PRO', () {
    expect(CryptoPlan.isFree('BTC'), isTrue);
    expect(CryptoPlan.isFree('eth'), isTrue);
    expect(CryptoPlan.isFree('USDT'), isTrue);
    expect(CryptoPlan.isFree('SOL'), isFalse);
    expect(CryptoPlan.isFree('BNB'), isFalse);
  });

  test('coins are in backups and sync', () {
    expect(SyncMerge.listCollections, contains('crypto'));
    final BackupData data = BackupData(
      exportedAt: DateTime(2026, 12, 8),
      baseCurrency: 'DZD',
      transactions: const [],
      budgets: const [],
      customIncome: const <String>[],
      customExpense: const <String>[],
      crypto: <CryptoHolding>[_h('ETH', 1.5)],
    );
    final BackupData back = BackupData.fromJson(data.toJson());
    expect(back.crypto.single.symbol, 'ETH');
    expect(back.crypto.single.amount, 1.5);
  });

  test('the watchlist keeps known coins, in order, never empty', () {
    expect(CryptoWatchlist.normalize(<String>['doge', 'BTC', 'NOPE']),
        <String>['BTC', 'DOGE']);
    expect(CryptoWatchlist.normalize(<String>[]), CryptoWatchlist.defaults);
    final Set<String> known = <String>{
      for (final CryptoAsset a in MarketConfig.crypto) a.symbol,
    };
    expect(known, containsAll(<String>['TON', 'XRP', 'TRX', 'DOGE']));
    expect(CryptoPlan.isFree('TON'), isFalse);
  });

  test('USDT converts at its live dollar price', () {
    // 100 USDT at 0.999 USD, in DZD at 135 per USD.
    expect(
      ExchangeRateCalculator.convert(
        amount: 100,
        from: 'USDT',
        to: 'DZD',
        ratesVsUsd: <String, double>{...rates, 'USDT': 1 / 0.999},
      ),
      closeTo(13486.5, 0.001),
    );
  });
}

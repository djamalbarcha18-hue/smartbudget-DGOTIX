import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/storage/local_list_store.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/crypto_wallet/domain/crypto_holding.dart';
import 'package:smartbudget/features/exchange_rates/application/rates_controller.dart';
import 'package:smartbudget/features/markets/application/markets_controllers.dart';
import 'package:smartbudget/features/markets/domain/market_models.dart';

/// The user's coins, kept on the device (in backups, and synced on Pro like
/// the metals). Only the amounts: prices come from the live quotes.
final cryptoStoreProvider = Provider<LocalListStore<CryptoHolding>>((ref) {
  final String userId = ref.watch(authControllerProvider).user?.id ?? 'guest';
  final LocalListStore<CryptoHolding> store = LocalListStore<CryptoHolding>(
    key: 'sb_crypto_$userId',
    fromJson: CryptoHolding.fromJson,
    toJson: (CryptoHolding h) => h.toJson(),
    idOf: (CryptoHolding h) => h.id,
    compare: (CryptoHolding a, CryptoHolding b) =>
        a.createdAt.compareTo(b.createdAt),
  );
  ref.onDispose(store.dispose);
  return store;
});

final cryptoHoldingsProvider = StreamProvider<List<CryptoHolding>>(
    (ref) => ref.watch(cryptoStoreProvider).watchAll());

final cryptoActionsProvider =
    Provider<CryptoActions>((ref) => CryptoActions(ref.watch(cryptoStoreProvider)));

class CryptoActions {
  CryptoActions(this._store);
  final LocalListStore<CryptoHolding> _store;

  Future<void> save(CryptoHolding h) => _store.upsert(h);
  Future<void> delete(String id) => _store.delete(id);

  static String newId() =>
      'crypto-${AppClock.now().microsecondsSinceEpoch.toRadixString(36)}';
}

/// Today's price in US dollars of each coin the app quotes ("BTC" → 97000).
/// Empty until the quotes arrive (or when they can't be fetched).
final cryptoUsdPricesProvider = Provider<Map<String, double>>((ref) {
  final List<CryptoQuote> quotes =
      ref.watch(cryptoQuotesProvider).valueOrNull ?? const <CryptoQuote>[];
  return <String, double>{
    for (final CryptoQuote q in quotes)
      if (q.usd != null && q.usd! > 0) q.symbol: q.usd!,
  };
});

/// Everything held, in the user's currency.
final cryptoSummaryProvider = Provider<CryptoSummary>((ref) {
  return CryptoValuation.summary(
    ref.watch(cryptoHoldingsProvider).valueOrNull ?? const <CryptoHolding>[],
    ref.watch(cryptoUsdPricesProvider),
    ref.watch(baseCurrencyProvider),
    ref.watch(ratesProvider),
  );
});

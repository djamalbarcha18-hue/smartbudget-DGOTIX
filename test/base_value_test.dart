/// The value recorded with a foreign-currency amount stays for good, so it is
/// never taken from the rough built-in rates.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/features/exchange_rates/application/rates_controller.dart';
import 'package:smartbudget/features/markets/application/markets_controllers.dart';
import 'package:smartbudget/features/markets/domain/market_models.dart';
import 'package:smartbudget/features/markets/domain/market_repository.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/wallets/application/base_value.dart';
import 'package:smartbudget/features/wallets/application/wallets_controller.dart';

/// The rates feed, answering when the test says so.
class _Feed implements FxRatesRepository {
  final Completer<FxSnapshot> answer = Completer<FxSnapshot>();
  @override
  Future<FxSnapshot> latestVsUsd() => answer.future;
}

Future<void> _until(bool Function() done) async {
  for (int i = 0; i < 200 && !done(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const Map<String, double> rates = <String, double>{
    'USD': 1, 'DZD': 134.5, 'EUR': 0.92, 'SAR': 3.75, //
  };

  test('only at rates that can be trusted', () {
    const Money hundred = Money(10000, 'EUR');
    expect(trustedBaseValue(hundred, 'DZD', rates, const FxStatus()), isNull);
    // One side known is not enough.
    expect(
        trustedBaseValue(hundred, 'DZD', rates,
            const FxStatus(live: true, liveCodes: <String>{'EUR'})),
        isNull);
    expect(
        trustedBaseValue(hundred, 'DZD', rates,
            const FxStatus(live: true, liveCodes: <String>{'EUR', 'DZD'})),
        isNotNull);
    expect(
        trustedBaseValue(hundred, 'DZD', rates,
            const FxStatus(manualCodes: <String>{'EUR', 'DZD'})),
        isNotNull);
    // A dollar peg is exact without the network.
    expect(
        trustedBaseValue(
            const Money(10000, 'USD'), 'SAR', rates, const FxStatus()),
        const Money(37500, 'SAR'));
  });

  test('saved before any live rate: valued at the live one when it comes',
      () async {
    SharedPreferences.setMockInitialValues(
        <String, Object>{'sb_base_currency': 'DZD'});
    final _Feed feed = _Feed();
    final ProviderContainer c = ProviderContainer(overrides: <Override>[
      fxRatesRepositoryProvider.overrideWithValue(feed),
    ]);
    addTearDown(c.dispose);
    c.listen(baseValueBackfillProvider, (_, __) {});
    c.listen(transactionsProvider, (_, __) {});
    await _until(() => c.read(baseCurrencyLoadedProvider));

    const Money amount = Money(10000, 'EUR'); // 100 €
    expect(c.read(baseValueProvider)(amount), isNull);
    await c.read(transactionActionsProvider).add(Transaction(
          id: 'hotel',
          date: DateTime(2026, 12, 20),
          type: TransactionType.expense,
          category: 'السفر',
          amount: amount,
          baseAmount: c.read(baseValueProvider)(amount),
          createdAt: DateTime(2026, 12, 20),
        ));

    Transaction? saved() => c
        .read(transactionsProvider)
        .valueOrNull
        ?.where((Transaction t) => t.id == 'hotel')
        .firstOrNull;
    await _until(() => saved() != null);
    expect(saved()!.baseAmount, isNull);

    feed.answer.complete(FxSnapshot(
      ratesPerUsd: const <String, double>{'DZD': 130, 'EUR': 0.8},
      updatedAt: DateTime(2026, 12, 20),
      source: 'test',
    ));
    await _until(() => saved()?.baseAmount != null);
    // 100 € = 125 USD = 16,250 DA, not the built-in 14,619.57 DA.
    expect(saved()!.baseAmount, const Money(1625000, 'DZD'));
  });
}

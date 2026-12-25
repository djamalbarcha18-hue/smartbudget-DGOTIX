import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/features/exchange_rates/application/rates_controller.dart';
import 'package:smartbudget/features/wallets/domain/wallet.dart';

/// The value in the base currency to record with an amount saved now.
///
/// Null when the amount is already in the base currency, and also when
/// either currency only has a rough built-in rate (no live rate yet, none
/// typed by hand): a recorded value stays for good, so a guess is never
/// recorded. `baseValueBackfillProvider` fills it once the rate can be
/// trusted.
final baseValueProvider = Provider<Money? Function(Money amount)>((ref) {
  final String base = ref.watch(baseCurrencyProvider);
  final Map<String, double> rates = ref.watch(ratesProvider);
  final FxStatus fx = ref.watch(fxStatusProvider);
  return (Money amount) => trustedBaseValue(amount, base, rates, fx);
});

/// [WalletMath.baseValue], only at rates that can be trusted.
Money? trustedBaseValue(
        Money amount, String base, Map<String, double> rates, FxStatus fx) =>
    fx.trusts(amount.currencyCode) && fx.trusts(base)
        ? WalletMath.baseValue(amount, base, rates)
        : null;

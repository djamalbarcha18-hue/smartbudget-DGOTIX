import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/features/markets/presentation/market_attribution.dart';
import 'package:smartbudget/core/money/amount_input.dart';
import 'package:smartbudget/core/money/currency.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/design_system/components/currency_flag.dart';
import 'package:smartbudget/design_system/components/ds_text_field.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/components/latin_digits_formatter.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/exchange_rates/application/rates_controller.dart';
import 'package:smartbudget/features/exchange_rates/domain/exchange_rate_calculator.dart';
import 'package:smartbudget/features/crypto_wallet/application/crypto_wallet_controller.dart';
import 'package:smartbudget/features/markets/application/markets_controllers.dart';
import 'package:smartbudget/features/markets/domain/market_models.dart';
import 'package:smartbudget/features/markets/presentation/crypto_icon.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';

class ExchangeRatesPage extends ConsumerStatefulWidget {
  const ExchangeRatesPage({super.key});

  @override
  ConsumerState<ExchangeRatesPage> createState() => _ExchangeRatesPageState();
}

/// USDT in the converter: not a currency of the app, a dollar stablecoin
/// priced live (about 1 USD).
const Currency _usdt = Currency(
  code: 'USDT',
  symbol: '₮',
  nameEn: 'Tether (USDT)',
  nameAr: 'تيثر (USDT)',
  country: 'us',
);

/// DZD per 1 USD on the Algerian parallel market (mid of buy/sell), or null.
double? _parallelUsdDzd(List<FxQuote> quotes) {
  for (final FxQuote q in quotes) {
    if (q.currency != 'USD') continue;
    if (q.rate != null && q.rate! > 0) return q.rate;
    final double? b = q.buy;
    final double? s = q.sell;
    if (b != null && s != null && b > 0 && s > 0) return (b + s) / 2;
    if (b != null && b > 0) return b;
    if (s != null && s > 0) return s;
  }
  return null;
}

class _ExchangeRatesPageState extends ConsumerState<ExchangeRatesPage> {
  final TextEditingController _amount = TextEditingController(text: '100');
  String _from = 'USD';
  String _to = 'SAR';

  @override
  void initState() {
    super.initState();
    // Recompute while the amount is typed, not only when it is submitted.
    _amount.addListener(_onAmountChanged);
  }

  void _onAmountChanged() => setState(() {});

  @override
  void dispose() {
    _amount.removeListener(_onAmountChanged);
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final Map<String, double> rates = ref.watch(ratesProvider);
    final FxStatus fx = ref.watch(fxStatusProvider);
    final String base = ref.watch(baseCurrencyProvider);
    final List<Currency> currencies = ref.watch(currenciesByStrengthProvider);

    // USDT joins the converter right after the dollar, at its live price
    // (CoinGecko). Without that price there is no USDT result: never a guess.
    final bool usdtInUse = _from == 'USDT' || _to == 'USDT';
    final double? usdtUsd =
        usdtInUse ? ref.watch(cryptoUsdPricesProvider)['USDT'] : null;
    final bool usdtMissing = usdtInUse && usdtUsd == null;
    final List<Currency> choices = <Currency>[
      for (final Currency cur in currencies) ...<Currency>[
        cur,
        if (AppEnv.crypto && cur.code == 'USD') _usdt,
      ],
    ];
    final Map<String, double> convRates = <String, double>{
      ...rates,
      if (usdtUsd != null) 'USDT': 1 / usdtUsd,
    };

    final double amount =
        AmountInput.parse(_amount.text) ?? 0;
    final double converted = ExchangeRateCalculator.convert(
      amount: amount,
      from: _from,
      to: _to,
      ratesVsUsd: convRates,
    );

    // USDT ↔ DZD: in Algeria it trades near the parallel dollar, so that
    // figure is shown too (Square Port-Saïd, unofficial; hidden if missing).
    final bool usdtDzd = (_from == 'USDT' && _to == 'DZD') ||
        (_from == 'DZD' && _to == 'USDT');
    final double? parUsd = usdtDzd
        ? _parallelUsdDzd(
            ref.watch(parallelQuotesProvider('dz')).valueOrNull ??
                const <FxQuote>[])
        : null;
    final double? parallel = parUsd == null || usdtUsd == null
        ? null
        : _from == 'USDT'
            ? amount * usdtUsd * parUsd
            : amount / parUsd / usdtUsd;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(DsSpacing.pageGutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l.navExchangeRates,
              style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(color: context.dsColors.onPage)),
          const SizedBox(height: DsSpacing.xl),

          // Base currency.
          GlassCard(
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(l.baseCurrency,
                          style: Theme.of(context).textTheme.titleSmall),
                      Text(l.baseCurrencyHint,
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: DsSpacing.md),
                // Flexible: on a narrow phone the button's label wraps
                // instead of pushing the card past the screen.
                Flexible(
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        CurrencyFlag(Currencies.byCode(base), width: 22),
                        const SizedBox(width: DsSpacing.sm),
                        Text(base,
                            style: Theme.of(context).textTheme.titleMedium),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: () => context.go('/settings/region'),
                      icon: const Icon(Icons.settings_outlined, size: 16),
                      label: Text(l.baseCurrencyChangeInSettings),
                    ),
                  ],
                ),
                ),
              ],
            ),
          ),
          const SizedBox(height: DsSpacing.lg),

          // Converter.
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l.converter,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: DsSpacing.lg),
                DsTextField(
                  label: l.fieldAmount,
                  controller: _amount,
                  prefixIcon: Icons.payments_outlined,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: DsSpacing.md),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _CurrencyDropdown(
                        value: _from,
                        currencies: choices,
                        onChanged: (String v) => setState(() => _from = v),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() {
                        final String t = _from;
                        _from = _to;
                        _to = t;
                      }),
                      icon: Icon(Icons.swap_horiz_rounded,
                          color: context.dsColors.brand),
                    ),
                    Expanded(
                      child: _CurrencyDropdown(
                        value: _to,
                        currencies: choices,
                        onChanged: (String v) => setState(() => _to = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: DsSpacing.lg),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(DsSpacing.md),
                  decoration: BoxDecoration(
                    color: context.dsColors.surfaceMuted,
                    borderRadius: DsRadius.brMd,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(l.result,
                          style: Theme.of(context).textTheme.labelSmall),
                      const SizedBox(height: 2),
                      Text(
                        usdtMissing
                            ? '—'
                            : MoneyFormatter.format(
                                Money.fromDouble(converted, _to)),
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      if (parallel != null) ...<Widget>[
                        const SizedBox(height: DsSpacing.xs),
                        Text(
                          l.usdtParallelLine(MoneyFormatter.format(
                              Money.fromDouble(parallel, _to))),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: context.dsColors.textMuted),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: DsSpacing.lg),

          // Rates list.
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(l.rateVsUsd,
                          style: Theme.of(context).textTheme.titleMedium),
                    ),
                    if (fx.loading)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      IconButton(
                        tooltip: l.fxRefreshRates,
                        onPressed: () =>
                            ref.read(ratesProvider.notifier).refresh(force: true),
                        icon: Icon(Icons.refresh_rounded,
                            size: 20, color: context.dsColors.brand),
                      ),
                  ],
                ),
                const SizedBox(height: DsSpacing.xs),
                _FxStatusLine(
                    status: fx, usesCrypto: usdtInUse && usdtUsd != null),
                const SizedBox(height: DsSpacing.md),
                for (final Currency cur in currencies)
                  _RateRow(
                    currency: cur,
                    rate: rates[cur.code] ?? 0,
                    tag: _tagFor(cur.code, fx),
                    onEdit: cur.code == 'USD'
                        ? null
                        : () => _editRate(context, cur, rates[cur.code] ?? 0),
                    onReset: fx.manualCodes.contains(cur.code)
                        ? () => ref
                            .read(ratesProvider.notifier)
                            .clearOverride(cur.code)
                        : null,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editRate(
    BuildContext context,
    Currency cur,
    double current,
  ) async {
    final AppLocalizations l = AppLocalizations.of(context);
    final TextEditingController ctrl =
        TextEditingController(text: AmountInput.text(current));
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text('${cur.code} · ${l.rateVsUsd}'),
        content: Semantics(
          label: '${cur.code} · ${l.rateVsUsd}',
          child: TextField(
            inputFormatters: LatinDigitsFormatter.only,
            controller: ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l.save),
          ),
        ],
      ),
    );
    if (ok == true) {
      final double n = AmountInput.parse(ctrl.text) ?? 0;
      if (n > 0) await ref.read(ratesProvider.notifier).setRate(cur.code, n);
    }
    ctrl.dispose();
  }
}

class _CurrencyDropdown extends StatelessWidget {
  const _CurrencyDropdown({
    required this.value,
    required this.onChanged,
    required this.currencies,
  });
  final String value;
  final ValueChanged<String> onChanged;
  final List<Currency> currencies;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: DsSpacing.md),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: DsRadius.brMd,
        border: Border.all(color: c.border),
      ),
      child: DropdownButton<String>(
        value: value,
        // Fill the box (the text may be large on a phone): the arrow stays
        // inside it and a long label is cut with an ellipsis.
        isExpanded: true,
        underline: const SizedBox.shrink(),
        dropdownColor: c.bgElevated,
        // The chosen currency shows flag and code only (fits a phone without
        // "…"); the open list also shows the symbol.
        selectedItemBuilder: (BuildContext context) => <Widget>[
          for (final Currency cur in currencies)
            Row(
              children: <Widget>[
                _Mark(cur),
                const SizedBox(width: DsSpacing.sm),
                Flexible(
                  child: Text(cur.code,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
        ],
        items: <DropdownMenuItem<String>>[
          for (final Currency cur in currencies)
            DropdownMenuItem<String>(
              value: cur.code,
              child: Row(
                children: <Widget>[
                  _Mark(cur),
                  const SizedBox(width: DsSpacing.sm),
                  Expanded(
                    child: Text('${cur.code} · ${cur.symbol}',
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ),
        ],
        onChanged: (String? v) => v == null ? null : onChanged(v),
      ),
    );
  }
}

/// A currency's flag, or the coin's logo for USDT.
class _Mark extends StatelessWidget {
  const _Mark(this.cur);
  final Currency cur;

  @override
  Widget build(BuildContext context) => cur.code == 'USDT'
      ? const SizedBox(
          width: 22, height: 16.5, child: Center(child: CryptoIcon('USDT', size: 18)))
      : CurrencyFlag(cur, width: 22);
}

/// How a listed rate is sourced, shown honestly next to each row.
enum _RateTag { none, live, manual, indicative }

_RateTag _tagFor(String code, FxStatus fx) {
  if (code == 'USD') return _RateTag.none;
  if (fx.manualCodes.contains(code)) return _RateTag.manual;
  if (fx.liveCodes.contains(code)) return _RateTag.live;
  return _RateTag.indicative;
}

class _RateRow extends StatelessWidget {
  const _RateRow({
    required this.currency,
    required this.rate,
    this.tag = _RateTag.none,
    this.onEdit,
    this.onReset,
  });
  final Currency currency;
  final double rate;
  final _RateTag tag;
  final VoidCallback? onEdit;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final AppLang lang = appLangOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DsSpacing.sm),
      child: Row(
        children: <Widget>[
          CurrencyFlag(currency, width: 24),
          const SizedBox(width: DsSpacing.md),
          SizedBox(
            width: 52,
            child: Text(currency.code,
                style: Theme.of(context).textTheme.titleSmall),
          ),
          // Name above its source tag: on a narrow phone both stay inside the
          // row (the tag shrinks if it has to).
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(lang.isAr ? currency.nameAr : currency.nameEn,
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                if (tag != _RateTag.none) ...<Widget>[
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: _RateTagChip(tag: tag),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: DsSpacing.sm),
          Text(MoneyFormatter.style.apply(rate.toString()),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: c.textPrimary,
                  )),
          if (onReset != null)
            IconButton(
              tooltip: l.fxResetToLive,
              onPressed: onReset,
              icon: Icon(Icons.settings_backup_restore_rounded,
                  size: 16, color: c.textMuted),
            ),
          if (onEdit != null)
            IconButton(
              onPressed: onEdit,
              icon: Icon(Icons.edit_outlined, size: 16, color: c.brand),
            )
          else
            const SizedBox(width: 40),
        ],
      ),
    );
  }
}

class _RateTagChip extends StatelessWidget {
  const _RateTagChip({required this.tag});
  final _RateTag tag;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final (String, Color) data = switch (tag) {
      _RateTag.live => (l.fxTagLive, c.income),
      _RateTag.manual => (l.fxTagManual, c.brand),
      _RateTag.indicative => (l.fxTagIndicative, c.textFaint),
      _RateTag.none => ('', c.textFaint),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: data.$2.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        data.$1,
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: data.$2, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Live-status line under the rates header: live + as-of + source, or an honest
/// "unavailable" note. Never shows a fabricated freshness claim.
class _FxStatusLine extends StatelessWidget {
  const _FxStatusLine({required this.status, this.usesCrypto = false});
  final FxStatus status;

  /// USDT is in the converter at its live crypto price.
  final bool usesCrypto;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final TextStyle? style =
        Theme.of(context).textTheme.bodySmall?.copyWith(color: c.textMuted);

    if (status.loading && !status.live) {
      return Text(l.fxUpdating, style: style);
    }
    if (status.live) {
      final List<String> parts = <String>[l.fxLiveRates];
      if (status.asOf != null) parts.add(l.fxAsOf(_fmtDate(status.asOf!)));
      // No provider name; only the credits their terms require.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.circle, size: 8, color: c.income),
              const SizedBox(width: DsSpacing.xs),
              Expanded(child: Text(parts.join(' · '), style: style)),
            ],
          ),
          MarketAttribution.forSource(status.source),
          if (usesCrypto) const MarketAttribution(MarketCredit.coinGecko),
        ],
      );
    }
    // Not live yet: either still starting up, or the feed failed.
    return Text(
      status.error ? l.fxUnavailableNote : l.ratesIndicative,
      style: style?.copyWith(color: status.error ? c.expense : c.textMuted),
    );
  }

  String _fmtDate(DateTime d) {
    final DateTime local = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)}';
  }
}

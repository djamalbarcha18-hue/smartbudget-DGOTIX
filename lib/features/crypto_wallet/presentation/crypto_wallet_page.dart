import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/features/markets/presentation/market_attribution.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/ds_skeleton.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/components/money_privacy.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/crypto_wallet/application/crypto_wallet_controller.dart';
import 'package:smartbudget/features/crypto_wallet/domain/crypto_holding.dart';
import 'package:smartbudget/features/crypto_wallet/presentation/crypto_editor_sheet.dart';
import 'package:smartbudget/features/exchange_rates/application/rates_controller.dart';
import 'package:smartbudget/features/markets/application/markets_controllers.dart';
import 'package:smartbudget/features/markets/presentation/crypto_icon.dart';
import 'package:smartbudget/features/sync/application/data_loading.dart';
import 'package:smartbudget/features/sync/presentation/page_skeleton.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The coins the user holds: each one's amount and what it is worth today in
/// their own currency, and the total.
class CryptoWalletPage extends ConsumerWidget {
  const CryptoWalletPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AsyncValue<List<CryptoHolding>> async =
        ref.watch(cryptoHoldingsProvider);
    final List<CryptoHolding> holdings =
        async.valueOrNull ?? const <CryptoHolding>[];
    final bool waiting = awaitingData(async,
        cloudPending: ref.watch(firstCloudCopyPendingProvider));

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(cryptoQuotesProvider),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(DsSpacing.pageGutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(l.cryptoTitle, style: t.headlineSmall
            ?.copyWith(color: context.dsColors.onPage)),
            const SizedBox(height: DsSpacing.xs),
            Text(l.cryptoHint,
                style: t.bodyMedium?.copyWith(color: c.onPageMuted)),
            const SizedBox(height: DsSpacing.lg),
            DsButton(
              label: l.cryptoAdd,
              icon: Icons.add_rounded,
              onPressed: () => CryptoEditorSheet.show(context),
            ),
            const SizedBox(height: DsSpacing.lg),
            if (waiting)
              const PageSkeleton(child: DsSkeletonCards(count: 2, lines: 2))
            else if (holdings.isEmpty) ...<Widget>[
              const SizedBox(height: DsSpacing.md),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  CryptoIcon('ETH', size: 44),
                  SizedBox(width: DsSpacing.sm),
                  CryptoIcon('BTC', size: 56),
                  SizedBox(width: DsSpacing.sm),
                  CryptoIcon('USDT', size: 44),
                ],
              ),
              const SizedBox(height: DsSpacing.lg),
              Text(l.cryptoEmptyTitle,
                  style: t.titleMedium, textAlign: TextAlign.center),
              const SizedBox(height: DsSpacing.xs),
              Text(l.cryptoEmptyMessage,
                  style: t.bodyMedium?.copyWith(color: c.textMuted),
                  textAlign: TextAlign.center),
            ] else ...<Widget>[
              const _SummaryCard(),
              const SizedBox(height: DsSpacing.lg),
              for (final CryptoHolding h in holdings)
                Padding(
                  padding: const EdgeInsets.only(bottom: DsSpacing.sm),
                  child: _HoldingTile(holding: h),
                ),
            ],
            const SizedBox(height: DsSpacing.md),
            Text(l.cryptoEstimate,
                style: t.bodySmall?.copyWith(color: c.textFaint)),
            // Prices come from CoinGecko, whose free terms require a credit.
            if (holdings.isNotEmpty)
              const MarketAttribution(MarketCredit.coinGecko),
            const SizedBox(height: DsSpacing.xl),
          ],
        ),
      ),
    );
  }
}

bool _masked(BuildContext context) =>
    MoneyPrivacy.maybeOf(context)?.masked ?? false;

String _money(BuildContext context, Money m) =>
    _masked(context) ? MoneyPrivacy.mask : MoneyFormatter.format(m);

String _percent(double r) {
  final String s = (r * 100).toStringAsFixed(1);
  return '\u2066${r >= 0 ? '+' : ''}$s%\u2069';
}

class _SummaryCard extends ConsumerWidget {
  const _SummaryCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final CryptoSummary s = ref.watch(cryptoSummaryProvider);
    final double? gain = s.gainRatio;
    final bool loading = ref.watch(cryptoQuotesProvider).isLoading;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(l.cryptoTotal,
              style: t.labelMedium?.copyWith(color: c.textMuted)),
          const SizedBox(height: DsSpacing.xs),
          Text(
            s.total.minorUnits == 0 && (loading || s.unpriced.isNotEmpty)
                ? '—'
                : _money(context, s.total),
            style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          // A coin without a price is left out of the total, and said so.
          if (s.unpriced.isNotEmpty && s.total.minorUnits > 0)
            Text(l.cryptoUnpriced(s.unpriced.join(', ')),
                style: t.labelSmall?.copyWith(color: c.warning)),
          if (gain != null && !_masked(context))
            Text(
              l.metalsSinceBought(_percent(gain)),
              style: t.labelMedium?.copyWith(
                  color: gain >= 0 ? c.income : c.expense,
                  fontWeight: FontWeight.w700),
            ),
        ],
      ),
    );
  }
}

class _HoldingTile extends ConsumerWidget {
  const _HoldingTile({required this.holding});
  final CryptoHolding holding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final CryptoHolding h = holding;
    final CryptoValue? v = CryptoValuation.value(
      h,
      ref.watch(cryptoUsdPricesProvider)[h.symbol],
      ref.watch(baseCurrencyProvider),
      ref.watch(ratesProvider),
    );
    final double? gain = v?.gainRatio;
    final String amount = _masked(context)
        ? MoneyPrivacy.mask
        : '\u2066${CryptoValuation.amountText(h.amount)} ${h.symbol}\u2069';

    return Material(
      color: c.surface,
      borderRadius: DsRadius.brMd,
      child: InkWell(
        borderRadius: DsRadius.brMd,
        onTap: () => CryptoEditorSheet.show(context, existing: h),
        child: Padding(
          padding: const EdgeInsets.all(DsSpacing.md),
          child: Row(
            children: <Widget>[
              CryptoIcon(h.symbol, size: 36),
              const SizedBox(width: DsSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(amount,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall),
                    if (h.note.isNotEmpty)
                      Text(h.note,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.labelSmall?.copyWith(color: c.textFaint)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(v == null ? '—' : _money(context, v.value),
                      textAlign: TextAlign.end,
                      style:
                          t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  if (gain != null && !_masked(context))
                    Text(_percent(gain),
                        style: t.labelSmall?.copyWith(
                            color: gain >= 0 ? c.income : c.expense,
                            fontWeight: FontWeight.w700)),
                ],
              ),
              PopupMenuButton<String>(
                icon:
                    Icon(Icons.more_vert_rounded, size: 18, color: c.textFaint),
                color: c.bgElevated,
                onSelected: (String choice) async {
                  if (choice == 'edit') {
                    await CryptoEditorSheet.show(context, existing: h);
                  } else if (choice == 'delete') {
                    final bool? ok = await showDialog<bool>(
                      context: context,
                      builder: (BuildContext ctx) => AlertDialog(
                        title: Text(l.cryptoDeleteTitle),
                        actions: <Widget>[
                          TextButton(
                              onPressed: () => Navigator.of(ctx).pop(false),
                              child: Text(l.cancel)),
                          TextButton(
                              onPressed: () => Navigator.of(ctx).pop(true),
                              child: Text(l.delete)),
                        ],
                      ),
                    );
                    if (ok == true) {
                      await ref.read(cryptoActionsProvider).delete(h.id);
                    }
                  }
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(value: 'edit', child: Text(l.edit)),
                  PopupMenuItem<String>(value: 'delete', child: Text(l.delete)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

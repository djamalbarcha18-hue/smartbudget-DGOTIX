import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/design_system/components/ds_section_header.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/exchange_rates/application/rates_controller.dart';
import 'package:smartbudget/features/markets/application/markets_controllers.dart';
import 'package:smartbudget/features/markets/domain/commodity_models.dart';
import 'package:smartbudget/features/markets/domain/market_category.dart';
import 'package:smartbudget/features/markets/domain/market_models.dart';
import 'package:smartbudget/features/markets/presentation/crypto_icon.dart';
import 'package:smartbudget/features/markets/presentation/sparkline.dart';
import 'package:smartbudget/features/metals/domain/metals_valuation.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/text/ltr.dart';

/// One global-market indicator tile (label + value + change/sub), data-backed.
class _Indicator {
  const _Indicator({
    required this.label,
    required this.value,
    this.sub,
    this.changePct,
    this.spark,
    this.cryptoSymbol,
  });
  final String label;
  final String value;
  final String? sub;
  final double? changePct;
  final List<double>? spark;

  /// Set for crypto tiles: shows the coin's logo before the label.
  final String? cryptoSymbol;
}

/// A cohesive "Global markets" strip on the dashboard: live gold/silver, crypto
/// and major FX pulled from the same keyless sources as the Markets page. Every
/// figure is real; anything a source doesn't provide shows "—" (never faked).
///
/// Everything is seen from the user's own currency: gold and silver per gram
/// (as on the metals page), and each major currency as what one unit costs in
/// it. Gold, silver and FX get their change and line from the on-device
/// history, so they show once it holds yesterday's price.
class GlobalMarketsSection extends ConsumerWidget {
  const GlobalMarketsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final AppLang lang = appLangOf(context);

    final String base = ref.watch(baseCurrencyProvider);
    final Map<String, double> rates = ref.watch(ratesProvider);
    final AsyncValue<List<FxPulse>> fx = ref.watch(fxPulseProvider);
    final AsyncValue<List<CryptoQuote>> crypto = ref.watch(cryptoQuotesProvider);
    final AsyncValue<List<CommodityQuote>> metals =
        ref.watch(commodityQuotesProvider(MarketCategory.preciousMetals));

    final List<_Indicator> tiles = <_Indicator>[
      _metal(metals, 'XAU', lang, l, base, rates),
      _metal(metals, 'XAG', lang, l, base, rates),
      _crypto(crypto, 'BTC'),
      _crypto(crypto, 'ETH'),
      for (final String code in FxPulse.pick(base)) _fx(fx, code, base),
    ];

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DsSectionHeader(
            title: l.sectionGlobalMarkets,
            icon: Icons.public_outlined,
            trailing: TextButton(
              onPressed: () => context.go('/markets'),
              child: Text(l.viewDetails),
            ),
          ),
          const SizedBox(height: DsSpacing.md),
          // An even grid: as many equal columns as fit, every tile the same
          // width, so rows line up edge to edge.
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints cons) {
              const double gap = DsSpacing.md;
              final int cols =
                  (cons.maxWidth / 140).floor().clamp(2, tiles.length);
              final double w = (cons.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: <Widget>[
                  for (final _Indicator t in tiles)
                    SizedBox(width: w, child: _MarketTile(indicator: t)),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  _Indicator _metal(
      AsyncValue<List<CommodityQuote>> async,
      String code,
      AppLang lang,
      AppLocalizations l,
      String base,
      Map<String, double> rates) {
    final CommodityQuote? q = async.whenOrNull(
        data: (List<CommodityQuote> list) {
      for (final CommodityQuote c in list) {
        if (c.code == code) return c;
      }
      return null;
    });
    final String label = q == null ? code : (lang.isAr ? q.nameAr : q.nameEn);
    final double? usd = q?.priceUsd;
    if (q == null || usd == null) return _Indicator(label: label, value: '—');
    // Per gram in the user's currency, as on the metals page; the world
    // price per ounce only if the currency has no rate.
    final double? perGram = MetalsValuation.marketPerGram(usd, base, rates);
    return _Indicator(
      label: label,
      value: _fmtNum(perGram ?? usd),
      sub: perGram == null ? q.unitLabel : l.metalsPerGram(base),
      changePct: q.change24h,
      spark: q.sparkline,
    );
  }

  _Indicator _crypto(AsyncValue<List<CryptoQuote>> async, String symbol) {
    final CryptoQuote? q = async.whenOrNull(
        data: (List<CryptoQuote> list) {
      for (final CryptoQuote c in list) {
        if (c.symbol == symbol) return c;
      }
      return null;
    });
    return _Indicator(
      label: symbol,
      value: q?.usd == null ? '—' : _fmtNum(q!.usd!),
      sub: 'USD',
      changePct: q?.change24h,
      spark: q?.sparkline,
      cryptoSymbol: symbol,
    );
  }

  /// One [code] in the user's [base] currency ("USD  0.9203 EUR").
  _Indicator _fx(AsyncValue<List<FxPulse>> async, String code, String base) {
    final FxPulse? p = async.whenOrNull(data: (List<FxPulse> list) {
      for (final FxPulse x in list) {
        if (x.code == code) return x;
      }
      return null;
    });
    return _Indicator(
      label: code,
      value: p?.value == null ? '—' : _fmtRate(p!.value!),
      sub: base,
      changePct: p?.changePct,
      spark: p?.spark,
    );
  }

  /// FX rates keep four significant decimals, as FX quotes do.
  static String _fmtRate(double v) {
    final int dp = v >= 100 ? 2 : (v >= 0.01 ? 4 : 6);
    return NumberFormat.decimalPatternDigits(locale: 'en', decimalDigits: dp)
        .format(v);
  }

  static String _fmtNum(double v) {
    final int dp = v >= 1000 ? 0 : (v >= 1 ? 2 : 4);
    return NumberFormat.decimalPatternDigits(locale: 'en', decimalDigits: dp)
        .format(v);
  }
}

class _MarketTile extends StatelessWidget {
  const _MarketTile({required this.indicator});
  final _Indicator indicator;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final double? pct = indicator.changePct;
    final Color changeColor =
        pct == null ? c.textFaint : (pct >= 0 ? c.income : c.expense);

    return Container(
      padding: const EdgeInsets.all(DsSpacing.md),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: DsRadius.brMd,
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (indicator.cryptoSymbol != null) ...<Widget>[
                CryptoIcon(indicator.cryptoSymbol!, size: 18),
                const SizedBox(width: DsSpacing.xs),
              ],
              Expanded(
                child: Text(indicator.label,
                    style: t.labelMedium?.copyWith(color: c.textMuted),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              if (indicator.spark != null && indicator.spark!.length > 1)
                Sparkline(indicator.spark!, width: 46, height: 18),
            ],
          ),
          const SizedBox(height: DsSpacing.xs),
          Text(indicator.value,
              style: t.titleMedium?.copyWith(
                  color: c.textPrimary, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Row(
            children: <Widget>[
              if (indicator.sub != null)
                Text(indicator.sub!,
                    style: t.labelSmall?.copyWith(color: c.textFaint)),
              if (indicator.sub != null && pct != null)
                Text('  ·  ',
                    style: t.labelSmall?.copyWith(color: c.textFaint)),
              if (pct != null)
                Text(ltr('${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(2)}%'),
                    style: t.labelSmall?.copyWith(color: changeColor)),
            ],
          ),
        ],
      ),
    );
  }
}

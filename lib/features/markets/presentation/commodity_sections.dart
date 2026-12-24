import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/features/markets/presentation/market_attribution.dart';
import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/ds_skeleton.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/exchange_rates/application/rates_controller.dart';
import 'package:smartbudget/features/markets/application/markets_controllers.dart';
import 'package:smartbudget/features/markets/domain/business_impact.dart';
import 'package:smartbudget/features/markets/domain/commodity_models.dart';
import 'package:smartbudget/features/markets/domain/market_category.dart';
import 'package:smartbudget/features/markets/domain/metals_calculator.dart';
import 'package:smartbudget/features/markets/presentation/sparkline.dart';
import 'package:smartbudget/features/sync/presentation/page_skeleton.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';

String marketCategoryLabel(AppLocalizations l, MarketCategory c) => switch (c) {
      MarketCategory.exchangeRates => l.tabExchangeRates,
      MarketCategory.crypto => l.tabCrypto,
      MarketCategory.preciousMetals => l.tabPreciousMetals,
      MarketCategory.industrialMetals => l.tabIndustrialMetals,
      MarketCategory.steelIron => l.tabSteelIron,
      MarketCategory.energy => l.tabEnergy,
      MarketCategory.agriculture => l.tabAgriculture,
    };

/// Horizontal, scrollable category tab bar bound to the selected category.
class MarketCategoryTabs extends ConsumerWidget {
  const MarketCategoryTabs({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final MarketCategory selected = ref.watch(selectedMarketCategoryProvider);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          for (final MarketCategory cat in MarketCategory.values)
            if (AppEnv.crypto || cat != MarketCategory.crypto)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: DsSpacing.sm),
              child: Material(
                color: cat == selected ? c.brand : c.surfaceMuted,
                borderRadius: DsRadius.brPill,
                child: InkWell(
                  borderRadius: DsRadius.brPill,
                  onTap: () =>
                      ref.read(selectedMarketCategoryProvider.notifier).state = cat,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: DsSpacing.lg, vertical: DsSpacing.sm),
                    child: Text(
                      marketCategoryLabel(l, cat),
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: cat == selected ? c.onBrand : c.textPrimary),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small coloured badge for a price's data quality.
/// A month's average says so, whatever its quality.
class QualityBadge extends StatelessWidget {
  const QualityBadge({super.key, required this.quality, this.monthly = false});
  final PriceQuality quality;
  final bool monthly;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final (String text, Color color) = monthly
        ? (l.qualityMonthly, c.textMuted)
        : switch (quality) {
      PriceQuality.realtime => (l.qualityRealtime, c.income),
      PriceQuality.nearRealtime => (l.qualityNearRealtime, c.income),
      PriceQuality.delayed => (l.qualityDelayed, c.warning),
      PriceQuality.indicative => (l.qualityIndicative, c.warning),
      PriceQuality.unavailable => (l.qualityUnavailable, c.textFaint),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: DsRadius.brPill,
      ),
      child: Text(text,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: color)),
    );
  }
}

/// USD → the user's currency from the app's one rate map (the rates screen's,
/// the user's own rates included), so a price here matches the metals page
/// and the dashboard; null without a rate.
double? _usdToBase(WidgetRef ref, String base) {
  if (base == 'USD') return 1;
  final double? r = ref.watch(ratesProvider)[base];
  return (r == null || r <= 0) ? null : r;
}

/// Keeps the live metal prices fresh while they are on screen: every minute,
/// only while the app is in front, straight from the free source (no load on
/// the app's own servers).
class LiveMetalsRefresh extends ConsumerStatefulWidget {
  const LiveMetalsRefresh({super.key, required this.child});
  final Widget child;

  static const Duration every = Duration(minutes: 1);

  @override
  ConsumerState<LiveMetalsRefresh> createState() => _LiveMetalsRefreshState();
}

class _LiveMetalsRefreshState extends ConsumerState<LiveMetalsRefresh> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(LiveMetalsRefresh.every, (_) {
      if (!mounted) return;
      final AppLifecycleState? s = WidgetsBinding.instance.lifecycleState;
      if (s != null && s != AppLifecycleState.resumed) return;
      ref.invalidate(commodityQuotesProvider(MarketCategory.preciousMetals));
      ref.invalidate(commodityQuotesProvider(MarketCategory.industrialMetals));
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Precious metals: the gram price in the user's currency first (with its
/// day change and line), then the ounce and kilogram, the karats (gold) or
/// fineness (silver), and the world price in USD.
class PreciousMetalsSection extends ConsumerWidget {
  const PreciousMetalsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String base = ref.watch(baseCurrencyProvider);
    final double? usdToBase = _usdToBase(ref, base);
    final AsyncValue<List<CommodityQuote>> quotes =
        ref.watch(commodityQuotesProvider(MarketCategory.preciousMetals));
    void retry() =>
        ref.invalidate(commodityQuotesProvider(MarketCategory.preciousMetals));

    return quotes.when(
      loading: () => _Loading(onRetry: retry),
      error: (Object e, StackTrace _) => PageLoadError(onRetry: retry),
      data: (List<CommodityQuote> list) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final CommodityQuote q in list) ...<Widget>[
            _MetalCard(quote: q, base: base, usdToBase: usdToBase),
            const SizedBox(height: DsSpacing.md),
          ],
        ],
      ),
    );
  }
}

class _MetalCard extends StatelessWidget {
  const _MetalCard(
      {required this.quote, required this.base, required this.usdToBase});
  final CommodityQuote quote;
  final String base;
  final double? usdToBase;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final bool local = usdToBase != null;
    final String cur = local ? base : 'USD';
    double conv(double usd) => local ? usd * usdToBase! : usd;

    final double? oz = quote.priceUsd;
    final bool gold = quote.code == 'XAU';
    final List<int>? karats = gold ? MetalsCalculator.goldKarats : null;
    final List<int>? fineness =
        quote.code == 'XAG' ? MetalsCalculator.silverFineness : null;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _CardHeader(quote: quote),
          const SizedBox(height: DsSpacing.md),
          if (oz == null)
            Text(l.marketUnavailable,
                style: Theme.of(context).textTheme.bodySmall)
          else ...<Widget>[
            _Headline(
              price: _money(conv(MetalsCalculator.perGram(oz)), cur),
              caption: '${l.perGram} · ${gold ? '24K' : '999'}',
              changePct: quote.change24h,
              spark: quote.sparkline,
            ),
            const SizedBox(height: DsSpacing.md),
            Wrap(
              spacing: DsSpacing.xl,
              runSpacing: DsSpacing.sm,
              children: <Widget>[
                _Stat(label: l.perOunce, value: _money(conv(oz), cur)),
                _Stat(
                    label: l.perKilogram,
                    value: _money(conv(MetalsCalculator.perKilogram(oz)), cur)),
                if (cur != 'USD')
                  _Stat(
                      label: 'USD · ${l.perOunce}',
                      value: _money(oz, 'USD'),
                      faint: true),
              ],
            ),
            if (karats != null) ...<Widget>[
              const SizedBox(height: DsSpacing.md),
              Text(l.karatTable, style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: DsSpacing.xs),
              _PurityChips(
                labels: <String>[for (final int k in karats) '${k}K'],
                prices: <String>[
                  for (final int k in karats)
                    _money(
                        conv(MetalsCalculator.karatPrice(
                            MetalsCalculator.perGram(oz), k)),
                        cur),
                ],
              ),
            ],
            if (fineness != null) ...<Widget>[
              const SizedBox(height: DsSpacing.md),
              Text(l.purityTable, style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: DsSpacing.xs),
              _PurityChips(
                labels: <String>[for (final int f in fineness) '$f'],
                prices: <String>[
                  for (final int f in fineness)
                    _money(
                        conv(MetalsCalculator.finenessPrice(
                            MetalsCalculator.perGram(oz), f)),
                        cur),
                ],
              ),
            ],
          ],
          const SizedBox(height: DsSpacing.sm),
          _SourceLine(source: quote.source, updatedAt: quote.updatedAt),
        ],
      ),
    );
  }
}

/// Purity and its gram price, always in that order and each kept whole, so
/// gold's karats and silver's fineness read the same way in any language.
class _PurityChips extends StatelessWidget {
  const _PurityChips({required this.labels, required this.prices});
  final List<String> labels;
  final List<String> prices;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return Wrap(
      spacing: DsSpacing.sm,
      runSpacing: DsSpacing.sm,
      children: <Widget>[
        for (int i = 0; i < labels.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: DsSpacing.md, vertical: DsSpacing.xs),
            decoration: BoxDecoration(
              color: c.surfaceMuted,
              borderRadius: DsRadius.brSm,
              border: Border.all(color: c.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(_ltr(labels[i]),
                    style: t.labelSmall?.copyWith(color: c.textMuted)),
                const SizedBox(width: DsSpacing.sm),
                Text(prices[i],
                    style: t.labelMedium?.copyWith(
                        color: c.textPrimary, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Generic commodity list for industrial metals, steel, energy, agriculture.
class CommodityCategorySection extends ConsumerWidget {
  const CommodityCategorySection({super.key, required this.category});
  final MarketCategory category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String base = ref.watch(baseCurrencyProvider);
    final double? usdToBase = _usdToBase(ref, base);
    final AsyncValue<List<CommodityQuote>> quotes =
        ref.watch(commodityQuotesProvider(category));
    void retry() => ref.invalidate(commodityQuotesProvider(category));

    return quotes.when(
      loading: () => _Loading(onRetry: retry),
      error: (Object e, StackTrace _) => PageLoadError(onRetry: retry),
      // Live prices first, then the months' averages, each on its own card;
      // the ones still waiting for a data source together on one, so they
      // don't crowd the page.
      data: (List<CommodityQuote> list) {
        final List<CommodityQuote> live = <CommodityQuote>[
          for (final CommodityQuote q in list)
            if (q.priceUsd != null && !q.monthly) q,
          for (final CommodityQuote q in list)
            if (q.priceUsd != null && q.monthly) q,
        ];
        final List<CommodityQuote> waiting = <CommodityQuote>[
          for (final CommodityQuote q in list)
            if (q.priceUsd == null) q,
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final CommodityQuote q in live) ...<Widget>[
              _CommodityCard(quote: q, base: base, usdToBase: usdToBase),
              const SizedBox(height: DsSpacing.md),
            ],
            if (waiting.isNotEmpty) _WaitingCard(quotes: waiting),
          ],
        );
      },
    );
  }
}

/// What the price is (a month's average or a day's price), where it comes
/// from, and how it moved since the period before.
class _PeriodLine extends StatelessWidget {
  const _PeriodLine({required this.quote});
  final CommodityQuote quote;

  /// "2026-09" or "2026-10-24", else null.
  static DateTime? _date(String p) {
    final RegExpMatch? m = RegExp(r'^(\d{4})-(\d{2})(?:-(\d{2}))?').firstMatch(p);
    if (m == null) return null;
    return DateTime(int.parse(m[1]!), int.parse(m[2]!),
        m[3] == null ? 1 : int.parse(m[3]!));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final Locale locale = Localizations.localeOf(context);
    final DateTime? d = _date(quote.period!);
    final String when = d == null
        ? quote.period!
        : quote.monthly
            ? l.marketMonthlyAvg(monthText(locale, d))
            : l.marketDayPrice(dayText(locale, d));
    final double? pct = quote.changePct;
    return Padding(
      padding: const EdgeInsets.only(top: DsSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (pct != null)
            Row(
              children: <Widget>[
                Icon(
                    pct >= 0
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 14,
                    color: pct >= 0 ? c.income : c.expense),
                const SizedBox(width: 2),
                Flexible(
                  child: Text(
                    (quote.monthly ? l.marketVsPrevMonth : l.marketVsPrevDay)(
                        '\u2066${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(1)}%\u2069'),
                    style: t.labelMedium
                        ?.copyWith(color: pct >= 0 ? c.income : c.expense),
                  ),
                ),
              ],
            ),
          Text(when, style: t.labelSmall?.copyWith(color: c.textFaint)),
          MarketAttribution.forSource(quote.source),
        ],
      ),
    );
  }
}

/// Commodities with no data source yet, named on one card.
class _WaitingCard extends StatelessWidget {
  const _WaitingCard({required this.quotes});
  final List<CommodityQuote> quotes;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final AppLang lang = appLangOf(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final Set<String> benchmarks = <String>{
      for (final CommodityQuote q in quotes)
        if (q.benchmark != null) q.benchmark!,
    };
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(l.marketUnavailable,
                    style: t.titleSmall?.copyWith(color: c.textMuted)),
              ),
              const QualityBadge(quality: PriceQuality.unavailable),
            ],
          ),
          const SizedBox(height: DsSpacing.sm),
          Wrap(
            spacing: DsSpacing.sm,
            runSpacing: DsSpacing.sm,
            children: <Widget>[
              for (final CommodityQuote q in quotes)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: DsSpacing.md, vertical: DsSpacing.xs),
                  decoration: BoxDecoration(
                    color: c.surfaceMuted,
                    borderRadius: DsRadius.brPill,
                    border: Border.all(color: c.border),
                  ),
                  child: Text('${lang.isAr ? q.nameAr : q.nameEn} · ${q.code}',
                      style: t.labelMedium),
                ),
            ],
          ),
          if (benchmarks.isNotEmpty) ...<Widget>[
            const SizedBox(height: DsSpacing.sm),
            Text('${l.benchmarkLabel}: ${benchmarks.join(' · ')}',
                style: t.labelSmall?.copyWith(color: c.textFaint)),
          ],
        ],
      ),
    );
  }
}

class _CommodityCard extends StatelessWidget {
  const _CommodityCard(
      {required this.quote, required this.base, required this.usdToBase});
  final CommodityQuote quote;
  final String base;
  final double? usdToBase;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final AppLang lang = appLangOf(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final ImpactNote? impact = BusinessImpact.forCode(quote.code);
    final bool local = usdToBase != null;
    final String cur = local ? base : 'USD';
    double conv(double usd) => local ? usd * usdToBase! : usd;
    final double? price = quote.priceUsd;
    final String unit = unitText(l, quote.unitLabel);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _CardHeader(quote: quote, small: true),
          const SizedBox(height: DsSpacing.sm),
          if (price == null)
            Text(l.marketUnavailable, style: t.bodyMedium)
          else ...<Widget>[
            _Headline(
              price: _money(conv(price), cur),
              caption:
                  cur == 'USD' ? unit : '$unit · ${_money(price, 'USD')}',
              // A month's average shows its change on its own line below.
              changePct: quote.period == null ? quote.change24h : null,
              spark: quote.sparkline,
              small: true,
            ),
            // Priced by the troy ounce (platinum, palladium): the gram too.
            if (quote.unitLabel == 'USD/oz')
              Padding(
                padding: const EdgeInsets.only(top: DsSpacing.xs),
                child: Text(
                  '${l.perGram}: ${_money(conv(MetalsCalculator.perGram(price)), cur)}',
                  style: t.labelMedium,
                ),
              ),
            if (quote.period != null) _PeriodLine(quote: quote),
          ],
          if (quote.benchmark != null || quote.region != null) ...<Widget>[
            const SizedBox(height: DsSpacing.xs),
            Text(
              <String>[
                if (quote.benchmark != null) '${l.benchmarkLabel}: ${quote.benchmark}',
                if (quote.region != null) '${l.regionLabel}: ${quote.region}',
              ].join('  ·  '),
              style: t.labelSmall?.copyWith(color: c.textFaint),
            ),
          ],
          if (price != null && quote.period == null) ...<Widget>[
            const SizedBox(height: DsSpacing.xs),
            _SourceLine(source: quote.source, updatedAt: quote.updatedAt),
          ],
          if (impact != null) ...<Widget>[
            const SizedBox(height: DsSpacing.sm),
            Text(l.businessImpact,
                style: t.labelSmall?.copyWith(color: c.textMuted)),
            const SizedBox(height: DsSpacing.xxs),
            Wrap(
              spacing: DsSpacing.sm,
              runSpacing: DsSpacing.xs,
              children: <Widget>[
                for (final String s in (lang.isAr ? impact.sectorsAr : impact.sectorsEn))
                  Text('• $s', style: t.labelSmall),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// ---- shared bits ----

/// "Gold · XAU" and the quality badge.
class _CardHeader extends StatelessWidget {
  const _CardHeader({required this.quote, this.small = false});
  final CommodityQuote quote;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final AppLang lang = appLangOf(context);
    final TextTheme t = Theme.of(context).textTheme;
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
              '${lang.isAr ? quote.nameAr : quote.nameEn} · ${quote.code}',
              style: small ? t.titleSmall : t.titleMedium),
        ),
        QualityBadge(quality: quote.quality, monthly: quote.monthly),
      ],
    );
  }
}

/// The price that matters, large, in the user's currency; under it what it
/// is for, and the day's change; the week's line beside it.
class _Headline extends StatelessWidget {
  const _Headline({
    required this.price,
    required this.caption,
    this.changePct,
    this.spark,
    this.small = false,
  });
  final String price;
  final String caption;
  final double? changePct;
  final List<double>? spark;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final double? pct = changePct;
    final List<double>? line = spark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(price,
                  style: (small ? t.titleLarge : t.headlineSmall)?.copyWith(
                      color: c.textPrimary, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Wrap(
                spacing: DsSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(caption,
                      style: t.labelSmall?.copyWith(color: c.textFaint)),
                  if (pct != null)
                    Text(
                        '${_ltr('${pct >= 0 ? '+' : ''}${pct.toStringAsFixed(2)}%')} · ${l.change24h}',
                        style: t.labelSmall?.copyWith(
                            color: pct >= 0 ? c.income : c.expense,
                            fontWeight: FontWeight.w600)),
                ],
              ),
            ],
          ),
        ),
        if (line != null && line.length > 1) ...<Widget>[
          const SizedBox(width: DsSpacing.md),
          Sparkline(line, width: 96, height: 36),
        ],
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.faint = false});
  final String label;
  final String value;
  final bool faint;
  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: c.textFaint)),
        const SizedBox(height: 2),
        Text(value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: faint ? c.textMuted : c.textPrimary)),
      ],
    );
  }
}

/// Where the price comes from and how long ago it was updated.
class _SourceLine extends StatelessWidget {
  const _SourceLine({required this.source, required this.updatedAt});
  final String source;
  final DateTime updatedAt;
  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    // Only when it was updated; the provider is named only where its terms
    // require a credit (a small linked line, see MarketAttribution).
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text('${l.marketUpdated}: ${updatedText(l, updatedAt, AppClock.now())}',
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: c.textFaint)),
        MarketAttribution.forSource(source),
      ],
    );
  }
}

/// "just now", "5 min ago", "3 hours ago", then the date and time.
String updatedText(AppLocalizations l, DateTime updatedAt, DateTime now) {
  final Duration age = now.difference(updatedAt);
  if (age.inMinutes < 1) return l.updatedJustNow;
  if (age.inMinutes < 60) return l.updatedMinutesAgo(age.inMinutes);
  if (age.inHours < 24) return l.updatedHoursAgo(age.inHours);
  final DateTime lo = updatedAt.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return _ltr(
      '${lo.year}-${two(lo.month)}-${two(lo.day)} ${two(lo.hour)}:${two(lo.minute)}');
}

/// The unit a price is for, in the user's language ("per tonne").
String unitText(AppLocalizations l, String unitLabel) => switch (unitLabel) {
      'USD/oz' => l.perOunce,
      'USD/g' => l.perGram,
      'USD/kg' => l.perKilogram,
      'USD/t' || 'USD/dmt' => l.perTonne,
      'USD/lb' => l.perPound,
      'USD/bbl' => l.perBarrel,
      'USD/MMBtu' => l.perMMBtu,
      _ => unitLabel,
    };

/// While quotes are fetched: three quote cards as skeletons.
class _Loading extends StatelessWidget {
  const _Loading({required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => PageSkeleton(
        onRetry: onRetry,
        child: const DsSkeletonCards(count: 3, lines: 2),
      );
}

/// A price as the rest of the app writes money ("€ 112.09"), kept whole in
/// right-to-left text.
String _money(double v, String currency) =>
    MoneyFormatter.format(Money.fromDouble(v, currency));

/// Kept left-to-right inside right-to-left text, so "+0.42%" or "24K" never
/// flips.
String _ltr(String s) => '\u2066$s\u2069';

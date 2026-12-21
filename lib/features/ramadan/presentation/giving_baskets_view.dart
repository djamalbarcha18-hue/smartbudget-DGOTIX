import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/amount_dialog.dart';
import 'package:smartbudget/design_system/components/centimes_hint.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/ramadan/application/ramadan_controller.dart';
import 'package:smartbudget/features/ramadan/domain/giving_baskets.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_basket.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_plan.dart';
import 'package:smartbudget/features/ramadan/presentation/basket_share.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_basket_page.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_page.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_text.dart';
import 'package:smartbudget/features/seasons/domain/season.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

/// Baskets to give: one basket's content and price, how many, what to buy
/// for all of them, and how many are ready and handed over.
class GivingBasketsView extends ConsumerWidget {
  const GivingBasketsView(
      {super.key, required this.plan, required this.details});
  final SeasonPlan plan;
  final RamadanDetails details;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final RamadanText r = RamadanText(appLangOf(context));
    final TextTheme t = Theme.of(context).textTheme;
    final DsColors c = context.dsColors;
    final String cur = plan.budget.currencyCode;
    final BasketRegion region =
        details.basket?.region ?? BasketRegion.ofCurrency(cur);
    final GivingBaskets g =
        details.giving ?? GivingBaskets.start(region, details.basket);
    final List<Transaction> txns =
        ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[];
    final int recorded = g.recorded(txns, cur);
    final ({int minor, int priced}) each = g.each;
    final int? fund = g.fundMinor;
    final int? makes = fund == null ? null : g.affordable(fund);
    final TextStyle? muted = t.bodySmall?.copyWith(color: c.textMuted);
    final TextStyle? strong =
        t.titleSmall?.copyWith(fontWeight: FontWeight.w700);
    String money(int m) =>
        ltr(MoneyFormatter.format(Money(m, cur), trimWholeDecimals: true));

    void change(GivingBaskets Function(GivingBaskets) f) =>
        ref.read(ramadanActionsProvider).updateGiving(plan.id, region, f);

    // The item sheet edits a list: here, the content of one basket.
    void changeItems(RamadanBasket Function(RamadanBasket) f) =>
        change((GivingBaskets b) => b.copyWith(
            items: f(RamadanBasket(region: region, items: b.items)).items));

    Future<void> askFund() async {
      final double? v = await showAmountDialog(context,
          title: r.moneyAtHand,
          initial: fund == null ? null : Money(fund, cur).asDouble,
          currency: cur);
      if (v != null) {
        change((GivingBaskets b) =>
            b.copyWith(fundMinor: Money.fromDouble(v, cur).minorUnits));
      }
    }

    Future<void> record() async {
      final int rest = g.totalMinor - recorded;
      final double? v = await showAmountDialog(context,
          title: r.recordGiving,
          initial: rest > 0 ? Money(rest, cur).asDouble : null,
          currency: cur);
      if (v == null) return;
      await ref.read(ramadanActionsProvider).recordGiving(
          plan, region, Money.fromDouble(v, cur).minorUnits, r.givingBaskets);
      AppNotify.success(r.recorded);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _Counter(
                label: r.howMany,
                value: g.count,
                min: 1,
                max: GivingBaskets.maxCount,
                onChanged: (int n) =>
                    change((GivingBaskets b) => b.copyWith(count: n)),
              ),
              Divider(height: DsSpacing.lg, color: c.border),
              _Line(
                label: each.priced == 0 || g.allPriced
                    ? r.oneBasket
                    : '${r.oneBasket} (${r.of('${each.priced}', '${g.items.length}')})',
                value: each.priced == 0 ? '—' : money(each.minor),
              ),
              const SizedBox(height: DsSpacing.xs),
              _Line(
                label: r.allBaskets,
                value: each.priced == 0 ? '—' : money(g.totalMinor),
                strong: true,
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: CentimesHint(Money(g.totalMinor, cur), style: muted),
              ),
              const SizedBox(height: DsSpacing.md),
              // The other way round: from the money to the number.
              Wrap(
                spacing: DsSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  ActionChip(
                    avatar: const Icon(Icons.payments_outlined, size: 16),
                    label: Text(fund == null
                        ? r.moneyAtHand
                        : '${r.moneyAtHand}: ${money(fund)}'),
                    onPressed: askFund,
                  ),
                  if (fund != null)
                    CentimesHint(Money(fund, cur), style: muted),
                  if (fund != null)
                    Text(
                        makes == null ? r.priceFirst : r.makesBaskets(makes),
                        style: t.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                  if (makes != null && makes > 0 && makes != g.count)
                    TextButton(
                      onPressed: () => change(
                          (GivingBaskets b) => b.copyWith(count: makes)),
                      child: Text(r.useThisNumber),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: DsSpacing.gridGap),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(r.inOneBasket, style: strong),
              for (final BasketItem i in g.items)
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => BasketItemSheet.show(
                      context, i, cur, changeItems,
                      states: false, among: g.items),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                  i.quantity == 1
                                      ? r.item(i)
                                      : '${r.item(i)} × ${quantityText(i.quantity)}',
                                  style: t.bodyMedium),
                              Text(
                                  '${r.toBuyInAll}: ${quantityText(i.quantity * g.count)}',
                                  style: muted),
                            ],
                          ),
                        ),
                        Text(
                            i.totalMinor == null
                                ? r.addPrice
                                : money(i.totalMinor!),
                            style: i.totalMinor == null
                                ? t.bodySmall?.copyWith(color: c.brand)
                                : t.bodyMedium),
                        const SizedBox(width: DsSpacing.xs),
                        Icon(Icons.edit_outlined,
                            size: 16, color: c.textFaint),
                      ],
                    ),
                  ),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(r.add),
                  onPressed: () async {
                    final String? name = await askItemName(context);
                    if (name == null) return;
                    change((GivingBaskets b) =>
                        b.copyWith(items: <BasketItem>[
                          ...b.items,
                          BasketItem(
                            key:
                                'own-${AppClock.now().microsecondsSinceEpoch.toRadixString(36)}',
                            group: BasketGroup.food,
                            name: name,
                          ),
                        ]));
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: DsSpacing.gridGap),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _Counter(
                label: r.basketsReady,
                value: g.ready,
                of: g.count,
                max: g.count,
                onChanged: (int n) =>
                    change((GivingBaskets b) => b.copyWith(ready: n)),
              ),
              _Counter(
                label: r.basketsGiven,
                value: g.given,
                of: g.count,
                max: g.ready,
                onChanged: (int n) =>
                    change((GivingBaskets b) => b.copyWith(given: n)),
              ),
            ],
          ),
        ),
        const SizedBox(height: DsSpacing.gridGap),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (recorded > 0) ...<Widget>[
                _Line(label: r.recordedSoFar, value: money(recorded)),
                const SizedBox(height: DsSpacing.md),
              ],
              DsButton(
                label: r.sendShopping,
                icon: Icons.ios_share_rounded,
                expand: true,
                onPressed: () => g.items.isEmpty
                    ? AppNotify.info(r.priceFirst)
                    : BasketShareSheet.show(context, g.shopping(region), cur,
                        title: r.shoppingFor(g.count)),
              ),
              const SizedBox(height: DsSpacing.sm),
              DsButton(
                label: r.recordGiving,
                icon: Icons.volunteer_activism_outlined,
                variant: DsButtonVariant.secondary,
                expand: true,
                onPressed: record,
              ),
              const SizedBox(height: DsSpacing.sm),
              Text(r.givingNote, style: muted),
            ],
          ),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, this.strong = false});
  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: DsSpacing.sm,
      children: <Widget>[
        Text(label, style: t.bodyMedium),
        Text(value,
            style: (strong ? t.titleMedium : t.bodyMedium)
                ?.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

/// A number with − and +; a tap on it types it.
class _Counter extends StatelessWidget {
  const _Counter({
    required this.label,
    required this.value,
    required this.max,
    required this.onChanged,
    this.min = 0,
    this.of,
  });
  final String label;
  final int value;
  final int min;
  final int max;
  final int? of;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final RamadanText r = RamadanText(appLangOf(context));
    final TextTheme t = Theme.of(context).textTheme;
    return Row(
      children: <Widget>[
        Expanded(child: Text(label, style: t.bodyMedium)),
        IconButton(
          tooltip: '-1',
          icon: const Icon(Icons.remove_circle_outline),
          onPressed: value <= min ? null : () => onChanged(value - 1),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: max <= min
              ? null
              : () async {
                  final double? v = await showAmountDialog(context,
                      title: label,
                      initial: value == 0 ? null : value.toDouble());
                  if (v != null) onChanged(v.round().clamp(min, max));
                },
          child: Padding(
            padding: const EdgeInsets.all(DsSpacing.xs),
            child: Text(of == null ? '$value' : r.of('$value', '$of'),
                style: t.titleMedium),
          ),
        ),
        IconButton(
          tooltip: '+1',
          icon: const Icon(Icons.add_circle_outline),
          onPressed: value >= max ? null : () => onChanged(value + 1),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/money/amount_input.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/amount_dialog.dart';
import 'package:smartbudget/design_system/components/centimes_hint.dart';
import 'package:smartbudget/design_system/components/currency_suffix.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/components/latin_digits_formatter.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/ramadan/application/ramadan_controller.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_basket.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_plan.dart';
import 'package:smartbudget/features/ramadan/presentation/basket_share.dart';
import 'package:smartbudget/features/ramadan/presentation/giving_baskets_view.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_page.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_text.dart';
import 'package:smartbudget/features/seasons/application/seasons_controller.dart';
import 'package:smartbudget/features/seasons/domain/season.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The basket for the home and the baskets to give, one place for both.
class RamadanBasketPage extends ConsumerStatefulWidget {
  const RamadanBasketPage({super.key, this.giving = false});

  /// Opens on the baskets to give.
  final bool giving;

  @override
  ConsumerState<RamadanBasketPage> createState() => _RamadanBasketPageState();
}

class _RamadanBasketPageState extends ConsumerState<RamadanBasketPage> {
  late bool _giving = widget.giving;

  @override
  Widget build(BuildContext context) {
    final RamadanText r = RamadanText(appLangOf(context));
    final SeasonPlan? plan = ref.watch(ramadanMomentProvider).plan;
    final RamadanDetails? details = plan?.ramadan;
    final Widget choice = Padding(
      padding: const EdgeInsets.only(bottom: DsSpacing.gridGap),
      child: Wrap(
        spacing: DsSpacing.sm,
        children: <Widget>[
          for (final bool g in const <bool>[false, true])
            ChoiceChip(
              avatar: Icon(
                  g ? Icons.volunteer_activism_outlined : Icons.home_outlined,
                  size: 16),
              showCheckmark: false,
              label: Text(g ? r.toGive : r.forHome),
              selected: _giving == g,
              onSelected: (_) => setState(() => _giving = g),
            ),
        ],
      ),
    );
    if (!_giving || plan == null || details == null) {
      return _HomeBasket(choice: choice);
    }
    final TextTheme t = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(DsSpacing.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  IconButton(
                    tooltip:
                        MaterialLocalizations.of(context).backButtonTooltip,
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go('/ramadan'),
                  ),
                  Expanded(
                    child: Text(r.givingBaskets,
                        style: t.titleLarge
                            ?.copyWith(color: context.dsColors.onPage)),
                  ),
                ],
              ),
              const SizedBox(height: DsSpacing.sm),
              choice,
              GivingBasketsView(plan: plan, details: details),
            ],
          ),
        ),
      ),
    );
  }
}

/// The Ramadan basket: tick what is bought, write prices if wanted, record
/// the purchases once, and send the list to the family.
class _HomeBasket extends ConsumerStatefulWidget {
  const _HomeBasket({required this.choice});

  /// "Home" or "to give".
  final Widget choice;

  @override
  ConsumerState<_HomeBasket> createState() => _HomeBasketState();
}

class _HomeBasketState extends ConsumerState<_HomeBasket> {
  /// Null: opened by itself once nothing is left to buy.
  bool? _boughtOpen;
  bool _haveOpen = false;

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(seasonPlansProvider).hasValue) {
      return const SizedBox.shrink();
    }
    final RamadanText r = RamadanText(appLangOf(context));
    final TextTheme t = Theme.of(context).textTheme;
    final DsColors c = context.dsColors;
    final SeasonPlan? plan = ref.watch(ramadanMomentProvider).plan;
    final RamadanDetails? details = plan?.ramadan;
    if (plan == null || details == null) {
      // The basket belongs to a plan: that is made first.
      return Center(
        child: DsButton(
            label: r.start, onPressed: () => context.go('/ramadan')),
      );
    }
    final String cur = plan.budget.currencyCode;
    final BasketRegion suggested = BasketRegion.ofCurrency(cur);
    final RamadanBasket basket =
        details.basket ?? RamadanBasket.start(suggested);
    final List<Transaction> txns =
        ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[];
    final Set<String> known = <String>{for (final Transaction x in txns) x.id};
    final RamadanReport report = RamadanReport.of(
        plan, details, txns, ref.watch(seasonTodayProvider));
    final List<BasketItem> open = basket.unrecorded(known);
    // What is still to pay for: recorded items are already in the figures.
    final List<BasketItem> ahead = <BasketItem>[...basket.toBuy, ...open];
    final ({int minor, int priced}) total = RamadanBasket.total(ahead);
    // What the bought items cost, as it stands in the user's expenses.
    final Set<String> linked = basket.txnIds;
    final int paid = <Transaction>[
      for (final Transaction x in txns)
        if (linked.contains(x.id) && x.amount.currencyCode == cur) x,
    ].fold(0, (int a, Transaction x) => a + x.amount.minorUnits);
    final List<BasketItem> bought = RamadanBasket.shown(basket.items
        .where((BasketItem i) => i.state == BasketState.bought));
    final List<BasketItem> atHome = RamadanBasket.shown(
        basket.items.where((BasketItem i) => i.state == BasketState.have));
    final int left = report.ended
        ? report.left
        : report.stages[report.current].left;
    String money(int m) => ltr(
        MoneyFormatter.format(Money(m, cur), trimWholeDecimals: true));

    void change(RamadanBasket Function(RamadanBasket) f) => ref
        .read(ramadanActionsProvider)
        .updateBasket(plan.id, suggested, f);

    Future<void> renew(RamadanBasket Function(RamadanBasket) f) async {
      if (open.isNotEmpty &&
          !await _confirm(context, r.record, r.unrecordedAsk)) {
        return;
      }
      change(f);
    }

    /// [among]: the items "Next" goes through from this one.
    Widget row(BasketItem i, List<BasketItem> among) {
      final bool have = i.state == BasketState.have;
      final bool bought = i.state == BasketState.bought;
      final bool recorded = bought && i.txnId != null && known.contains(i.txnId);
      final int? sum = i.totalMinor;
      return Row(
        children: <Widget>[
          Checkbox(
            value: bought,
            onChanged: recorded
                ? null
                : (bool? v) => change((RamadanBasket b) => b.withItem(
                    i.copyWith(
                        state: v ?? false
                            ? BasketState.bought
                            : BasketState.need,
                        clearTxn: true))),
          ),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: recorded
                  ? null
                  : () => BasketItemSheet.show(context, i, cur, change,
                      among: among),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                          i.quantity == 1
                              ? r.item(i)
                              : '${r.item(i)} × ${quantityText(i.quantity)}',
                          style: t.bodyMedium?.copyWith(
                              color: have || bought ? c.textMuted : null)),
                    ),
                    const SizedBox(width: DsSpacing.sm),
                    Text(
                        have
                            ? r.have
                            : sum != null
                                ? money(sum)
                                : recorded
                                    ? r.recordedTag
                                    : '',
                        style: t.bodySmall?.copyWith(color: c.textMuted)),
                    if (recorded && sum != null)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                            start: DsSpacing.xs),
                        child: Icon(Icons.check_circle_outline_rounded,
                            size: 18,
                            color: c.income,
                            semanticLabel: r.recordedTag),
                      ),
                    if (!recorded)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                            start: DsSpacing.xs),
                        child: Icon(Icons.more_horiz_rounded,
                            size: 18, color: c.textFaint),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    Widget figure(String label, int? minor) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(child: Text(label, style: t.bodyMedium)),
                Text(minor == null ? '—' : money(minor),
                    style: t.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: CentimesHint(Money(minor ?? 0, cur),
                  style: t.bodySmall?.copyWith(color: c.textMuted)),
            ),
          ],
        );

    Widget fold(String name, List<BasketItem> items, bool isOpen,
            VoidCallback toggle) =>
        Padding(
          padding: const EdgeInsets.only(top: DsSpacing.gridGap),
          child: GlassCard(
            padding: const EdgeInsetsDirectional.fromSTEB(
                DsSpacing.xs, DsSpacing.xs, DsSpacing.md, DsSpacing.xs),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Semantics(
                  button: true,
                  expanded: isOpen,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: toggle,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                          DsSpacing.md, DsSpacing.md, 0, DsSpacing.md),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(r.folded(name, items.length),
                                style: t.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700)),
                          ),
                          Icon(
                              isOpen
                                  ? Icons.expand_less_rounded
                                  : Icons.expand_more_rounded,
                              color: c.textMuted),
                        ],
                      ),
                    ),
                  ),
                ),
                if (isOpen)
                  for (final BasketItem i in items)
                    row(i, RamadanBasket.shown(open)),
              ],
            ),
          ),
        );
    final bool boughtOpen = _boughtOpen ?? basket.toBuy.isEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(DsSpacing.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  IconButton(
                    tooltip:
                        MaterialLocalizations.of(context).backButtonTooltip,
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go('/ramadan'),
                  ),
                  Expanded(
                    child: Text(r.basketTitle(basket.region),
                        style:
                            t.titleLarge?.copyWith(color: c.onPage)),
                  ),
                  PopupMenuButton<VoidCallback>(
                    icon: Icon(Icons.more_vert_rounded, color: c.onPageMuted),
                    color: c.bgElevated,
                    onSelected: (VoidCallback f) => f(),
                    itemBuilder: (_) => <PopupMenuEntry<VoidCallback>>[
                      for (final BasketRegion g in BasketRegion.values)
                        CheckedPopupMenuItem<VoidCallback>(
                          checked: basket.region == g,
                          value: () =>
                              change((RamadanBasket b) => b.inRegion(g)),
                          child: Text(r.region(g)),
                        ),
                      const PopupMenuDivider(),
                      PopupMenuItem<VoidCallback>(
                        value: () async {
                          if (await _confirm(
                              context, r.newList, r.newListAsk)) {
                            await renew((RamadanBasket b) => b.restarted());
                          }
                        },
                        child: Text(r.newList),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: DsSpacing.sm),
              widget.choice,
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (ahead.isNotEmpty || paid == 0)
                      figure(
                          total.priced == 0
                              ? r.sum
                              : r.sumOf(total.priced, ahead.length),
                          total.priced == 0 ? null : total.minor),
                    if (paid > 0) figure(r.paid, paid),
                    if (total.priced > 0 && total.minor > left)
                      Text(r.overLeft,
                          style:
                              t.bodySmall?.copyWith(color: c.warning)),
                    const SizedBox(height: DsSpacing.md),
                    DsButton(
                      label: r.send,
                      icon: Icons.ios_share_rounded,
                      expand: true,
                      onPressed: () {
                        final RamadanBasket list = basket.toSend;
                        if (list.toBuy.isEmpty) {
                          AppNotify.info(r.nothingToSend);
                          return;
                        }
                        BasketShareSheet.show(context, list, cur,
                            // Nothing left to tick: a picture or a text.
                            list: basket.toBuy.isNotEmpty,
                            title: basket.toBuy.isEmpty
                                ? '${r.basketTitle(basket.region)}: ${r.boughtTag}'
                                : null);
                      },
                    ),
                    const SizedBox(height: DsSpacing.sm),
                    if (open.isNotEmpty)
                      DsButton(
                        label: r.record,
                        icon: Icons.receipt_long_outlined,
                        variant: DsButtonVariant.secondary,
                        expand: true,
                        onPressed: () => _record(context, plan, open, r),
                      )
                    else
                      // Nothing to press: said, not offered as a button.
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                              bought.isEmpty
                                  ? Icons.info_outline_rounded
                                  : Icons.check_circle_outline_rounded,
                              size: 18,
                              color:
                                  bought.isEmpty ? c.textMuted : c.income),
                          const SizedBox(width: DsSpacing.xs),
                          Flexible(
                            child: Text(
                                bought.isEmpty
                                    ? r.nothingToRecord
                                    : r.allRecorded,
                                style: t.bodySmall
                                    ?.copyWith(color: c.textMuted)),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              if (report.current >= 1 &&
                  !report.ended &&
                  basket.items.any((BasketItem i) =>
                      RamadanBasket.fresh.contains(i.key) &&
                      i.state == BasketState.bought)) ...<Widget>[
                const SizedBox(height: DsSpacing.sm),
                TextButton.icon(
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(r.renewFresh),
                  onPressed: () => renew((RamadanBasket b) => b.freshAgain()),
                ),
              ],
              for (final BasketGroup g in BasketGroup.values) ...<Widget>[
                const SizedBox(height: DsSpacing.gridGap),
                GlassCard(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                      DsSpacing.xs, DsSpacing.md, DsSpacing.md, DsSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                            start: DsSpacing.md),
                        child: Text(r.group(g),
                            style: t.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                      ),
                      for (final BasketItem i in basket.toBuy)
                        if (i.group == g)
                          row(i, RamadanBasket.shown(basket.toBuy)),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(r.add),
                          onPressed: () async {
                            final String? name = await askItemName(context);
                            if (name == null) return;
                            change((RamadanBasket b) =>
                                b.withItems(<BasketItem>[
                                  ...b.items,
                                  BasketItem(
                                    key:
                                        'own-${AppClock.now().microsecondsSinceEpoch.toRadixString(36)}',
                                    group: g,
                                    name: name,
                                  ),
                                ]));
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              // Out of the way in the shop: only what is left stays above.
              if (bought.isNotEmpty)
                fold(r.boughtPart, bought, boughtOpen,
                    () => setState(() => _boughtOpen = !boughtOpen)),
              if (atHome.isNotEmpty)
                fold(r.have, atHome, _haveOpen,
                    () => setState(() => _haveOpen = !_haveOpen)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _record(BuildContext context, SeasonPlan plan,
      List<BasketItem> open, RamadanText r) async {
    final String cur = plan.budget.currencyCode;
    final RamadanActions actions = ref.read(ramadanActionsProvider);
    final String description = r.basketTitle(
        plan.ramadan?.basket?.region ?? BasketRegion.ofCurrency(cur));
    final ({int minor, int priced}) total = RamadanBasket.total(open);
    final bool? receipt = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => SimpleDialog(
        title: Text(r.record),
        children: <Widget>[
          if (total.minor > 0)
            SimpleDialogOption(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.sell_outlined),
                title: Text(r.recordPrices),
                subtitle: Text(
                    '${r.sumOf(total.priced, open.length)}: ${ltr(MoneyFormatter.format(Money(total.minor, cur), trimWholeDecimals: true))}'),
              ),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.receipt_long_outlined),
              title: Text(r.recordReceipt),
            ),
          ),
        ],
      ),
    );
    if (receipt == null || !context.mounted) return;
    int? amount;
    if (receipt) {
      final double? v = await showAmountDialog(context,
          title: r.receiptTotal, currency: cur);
      if (v == null) return;
      amount = Money.fromDouble(v, cur).minorUnits;
    }
    final int done = await actions.recordPurchases(plan,
        description: description, receiptMinor: amount);
    if (done > 0) AppNotify.success(r.recorded);
  }
}

Future<bool> _confirm(BuildContext context, String title, String body) async {
  if (!context.mounted) return false;
  final AppLocalizations l = AppLocalizations.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: <Widget>[
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(l.cancel)),
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(MaterialLocalizations.of(ctx).okButtonLabel)),
          ],
        ),
      ) ??
      false;
}

/// One item: how many, the price of one, or "I have it at home".
class BasketItemSheet extends StatefulWidget {
  const BasketItemSheet(
      {super.key,
      required this.item,
      required this.currency,
      required this.change,
      this.states = true,
      this.among = const <BasketItem>[]});
  final BasketItem item;

  /// The list [item] is in: "Next" saves and goes to the one after it, so
  /// prices are typed one after the other without closing the sheet.
  final List<BasketItem> among;
  final String currency;
  final void Function(RamadanBasket Function(RamadanBasket)) change;

  /// Whether it can be marked bought or already at home.
  final bool states;

  static Future<void> show(
    BuildContext context,
    BasketItem item,
    String currency,
    void Function(RamadanBasket Function(RamadanBasket)) change, {
    bool states = true,
    List<BasketItem> among = const <BasketItem>[],
  }) =>
      showModalBottomSheet<void>(
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: context.dsColors.surface,
        builder: (BuildContext ctx) => Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: BasketItemSheet(
              item: item,
              currency: currency,
              change: change,
              states: states,
              among: among),
        ),
      );

  @override
  State<BasketItemSheet> createState() => _BasketItemSheetState();
}

class _BasketItemSheetState extends State<BasketItemSheet> {
  late BasketItem _item = widget.item;
  late final TextEditingController _quantity =
      TextEditingController(text: AmountInput.text(_item.quantity));
  late final TextEditingController _price =
      TextEditingController(text: _amountText(_item.priceMinor));
  final FocusNode _priceFocus = FocusNode();
  late BasketState _state = _item.state;

  /// Where [_item] is in the list, from 0 (-1: on its own).
  int get _at =>
      widget.among.indexWhere((BasketItem i) => i.key == _item.key);
  bool get _hasNext => _at >= 0 && _at < widget.among.length - 1;

  String _amountText(int? minor) => minor == null
      ? ''
      : AmountInput.text(Money(minor, widget.currency).asDouble);

  @override
  void dispose() {
    _quantity.dispose();
    _price.dispose();
    _priceFocus.dispose();
    super.dispose();
  }

  void _write() {
    final double? price = parseAmount(_price.text);
    final BasketItem next = _item.copyWith(
      quantity: parseAmount(_quantity.text) ?? 1,
      priceMinor: price == null
          ? null
          : Money.fromDouble(price, widget.currency).minorUnits,
      clearPrice: price == null,
      state: _state,
      clearTxn: true,
    );
    widget.change((RamadanBasket b) => b.withItem(next));
  }

  void _save() {
    _write();
    Navigator.of(context).pop();
  }

  void _next() {
    _write();
    setState(() {
      _item = widget.among[_at + 1];
      _state = _item.state;
      _quantity.text = AmountInput.text(_item.quantity);
      _price.text = _amountText(_item.priceMinor);
      _price.selection =
          TextSelection(baseOffset: 0, extentOffset: _price.text.length);
    });
    // The keyboard stays up, on the next price.
    _priceFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final RamadanText r = RamadanText(appLangOf(context));
    final TextTheme t = Theme.of(context).textTheme;
    final int? last = _item.lastPriceMinor;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(DsSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                    child: Text(r.item(_item), style: t.titleMedium)),
                if (widget.among.length > 1 && _at >= 0)
                  Text(r.of('${_at + 1}', '${widget.among.length}'),
                      style: t.bodySmall
                          ?.copyWith(color: context.dsColors.textMuted)),
                IconButton(
                  tooltip: l.delete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () {
                    widget.change((RamadanBasket b) =>
                        b.withItems(<BasketItem>[
                          for (final BasketItem i in b.items)
                            if (i.key != _item.key) i,
                        ]));
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
            const SizedBox(height: DsSpacing.sm),
            if (widget.states)
              Wrap(
              spacing: DsSpacing.sm,
              children: <Widget>[
                for (final BasketState s in BasketState.values)
                  ChoiceChip(
                    label: Text(r.state(s)),
                    selected: _state == s,
                    onSelected: (_) => setState(() => _state = s),
                  ),
              ],
            ),
            const SizedBox(height: DsSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: _quantity,
                    inputFormatters: LatinDigitsFormatter.only,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: r.quantity),
                  ),
                ),
                const SizedBox(width: DsSpacing.md),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _price,
                    focusNode: _priceFocus,
                    textInputAction: _hasNext
                        ? TextInputAction.next
                        : TextInputAction.done,
                    onEditingComplete: _hasNext ? _next : _save,
                    inputFormatters: LatinDigitsFormatter.only,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: r.unitPrice,
                      suffixIcon: CurrencySuffix(widget.currency),
                    ),
                  ),
                ),
              ],
            ),
            if (last != null) ...<Widget>[
              const SizedBox(height: DsSpacing.sm),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: ActionChip(
                  avatar: const Icon(Icons.history_rounded, size: 16),
                  label: Text(
                      '${r.lastPrice}: ${ltr(MoneyFormatter.format(Money(last, widget.currency), trimWholeDecimals: true))}'),
                  onPressed: () =>
                      setState(() => _price.text = _amountText(last)),
                ),
              ),
            ],
            const SizedBox(height: DsSpacing.lg),
            if (_hasNext)
              Row(
                children: <Widget>[
                  Expanded(
                    child: DsButton(
                        label: l.save,
                        variant: DsButtonVariant.secondary,
                        onPressed: _save),
                  ),
                  const SizedBox(width: DsSpacing.sm),
                  Expanded(
                      child: DsButton(label: r.next, onPressed: _next)),
                ],
              )
            else
              DsButton(label: l.save, expand: true, onPressed: _save),
          ],
        ),
      ),
    );
  }
}

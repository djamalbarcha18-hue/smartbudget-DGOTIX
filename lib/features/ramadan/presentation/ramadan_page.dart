import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/design_system/components/amount_dialog.dart';
import 'package:smartbudget/design_system/components/budget_progress_bar.dart';
import 'package:smartbudget/design_system/components/centimes_hint.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/components/money_privacy.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/ramadan/application/ramadan_controller.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_basket.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_plan.dart';
import 'package:smartbudget/features/ramadan/domain/season_slot.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_art.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_setup.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_text.dart';
import 'package:smartbudget/features/seasons/application/seasons_controller.dart';
import 'package:smartbudget/features/seasons/domain/season.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The Ramadan budget: one figure for today, the month's stages, the small
/// daily buys and the basket. Without a plan, its one-screen setup.
class RamadanPage extends ConsumerStatefulWidget {
  const RamadanPage({super.key});

  @override
  ConsumerState<RamadanPage> createState() => _RamadanPageState();
}

class _RamadanPageState extends ConsumerState<RamadanPage> {
  bool _editing = false;

  @override
  Widget build(BuildContext context) {
    final RamadanText r = RamadanText(appLangOf(context));
    final AsyncValue<List<SeasonPlan>> stored = ref.watch(seasonPlansProvider);
    if (!stored.hasValue) return const SizedBox.shrink();
    final RamadanMoment moment = ref.watch(ramadanMomentProvider);
    final DateTime today = ref.watch(seasonTodayProvider);
    final SeasonPlan? plan = moment.plan;
    final RamadanDetails? details = plan?.ramadan;
    final bool setup = details == null || _editing;
    final List<Transaction> txns =
        ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[];
    final RamadanReport? report = details == null
        ? null
        : RamadanReport.of(plan!, details, txns, today);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Header(
            moment: moment,
            report: report,
            currency: plan?.budget.currencyCode,
            today: today,
            onEdit: setup ? null : () => setState(() => _editing = true),
          ),
          Padding(
            padding: const EdgeInsets.all(DsSpacing.lg),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: setup
                    ? RamadanSetup(
                        key: ValueKey<String>(
                            '${plan?.id}${moment.start.year}'),
                        moment: moment,
                        onDone: () => setState(() => _editing = false),
                      )
                    : _Body(
                        plan: plan!,
                        details: details,
                        report: report!,
                        txns: txns,
                        text: r,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _format(BuildContext context, int minor, String currency) =>
    (MoneyPrivacy.maybeOf(context)?.masked ?? false)
        ? MoneyPrivacy.mask
        : ltr(MoneyFormatter.format(Money(minor, currency),
            trimWholeDecimals: true));

class _Header extends StatelessWidget {
  const _Header({
    required this.moment,
    required this.report,
    required this.currency,
    required this.today,
    required this.onEdit,
  });
  final RamadanMoment moment;
  final RamadanReport? report;
  final String? currency;
  final DateTime today;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final RamadanText r = RamadanText(appLangOf(context));
    final TextTheme t = Theme.of(context).textTheme;
    final RamadanReport? rep = report;
    final int day = RamadanMath.dayNumber(moment.start, today);
    final int days = RamadanMath.daysOf(moment.start, moment.end);
    final String when = day < 1
        ? r.startsIn(r.month, daysBetween(today, moment.start))
        : day <= days
            ? r.dayOf(day)
            : r.result;

    LanternState lantern(int week) {
      final int stage =
          day > days ? RamadanMath.stages : RamadanMath.stageOfDay(day);
      return week < stage
          ? LanternState.lit
          : week == stage
              ? LanternState.current
              : LanternState.unlit;
    }

    String label = '';
    String figure = '';
    String? under;
    // The big sums only (before Ramadan and the result), not the daily one.
    int? big;
    if (rep != null) {
      String money(int m) => _format(context, m, currency!);
      if (rep.ended) {
        label = rep.left >= 0 ? r.savedTotal : r.overTotal;
        figure = money(rep.left.abs());
        big = rep.left.abs();
        under = r.of(money(rep.spent), money(rep.total));
      } else if (rep.current == 0) {
        final int left = rep.stages.first.left;
        label = left >= 0 ? r.leftToPrepare : r.overTotal;
        figure = money(left.abs());
        big = left.abs();
      } else if (rep.exhausted) {
        label = r.weekUsedUp;
        figure = money(-rep.stages[rep.current].left);
        under = '${r.spentToday}: ${money(rep.spentToday)}';
      } else {
        final int a = rep.available!;
        label = a >= 0 ? r.availableToday : r.overToday;
        figure = money(a.abs());
        under = '${r.spentToday}: ${money(rep.spentToday)}';
      }
    }

    return ZellijPanel(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            DsSpacing.lg, DsSpacing.lg, DsSpacing.lg, DsSpacing.xl),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(r.title,
                          style: t.titleLarge?.copyWith(
                              color: RamadanColors.cream,
                              fontWeight: FontWeight.w700)),
                      Text(when,
                          style: t.bodyMedium
                              ?.copyWith(color: RamadanColors.gold)),
                    ],
                  ),
                ),
                if (onEdit != null)
                  IconButton(
                    tooltip: r.adjust,
                    icon: const Icon(Icons.tune_rounded,
                        color: RamadanColors.cream),
                    onPressed: onEdit,
                  ),
              ],
            ),
            const SizedBox(height: DsSpacing.md),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Row(
                children: <Widget>[
                  for (int w = 1; w <= 4; w++)
                    Expanded(
                      child: Column(
                        children: <Widget>[
                          Lantern(state: lantern(w)),
                          const SizedBox(height: DsSpacing.xs),
                          Text(
                            lantern(w) == LanternState.current
                                ? r.now
                                : w == 4
                                    ? r.eid
                                    : r.stage(w),
                            textAlign: TextAlign.center,
                            style: t.labelSmall
                                ?.copyWith(color: RamadanColors.cream),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (rep != null) ...<Widget>[
              const SizedBox(height: DsSpacing.lg),
              // A plain field behind the figure: the pattern never runs
              // under a number.
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: DsSpacing.xl, vertical: DsSpacing.sm),
                decoration: const BoxDecoration(
                    color: RamadanColors.night, borderRadius: DsRadius.brLg),
                child: Column(
                  children: <Widget>[
                    Text(label,
                        textAlign: TextAlign.center,
                        style: t.bodyMedium
                            ?.copyWith(color: RamadanColors.gold)),
                    FittedBox(
                      child: Text(figure,
                          style: t.headlineMedium?.copyWith(
                              color: RamadanColors.cream,
                              fontWeight: FontWeight.w700)),
                    ),
                    if (big != null)
                      CentimesHint(Money(big, currency!),
                          style: t.bodyMedium
                              ?.copyWith(color: RamadanColors.cream)),
                    if (under != null)
                      Text(under,
                          textAlign: TextAlign.center,
                          style: t.bodySmall
                              ?.copyWith(color: RamadanColors.sky)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.plan,
    required this.details,
    required this.report,
    required this.txns,
    required this.text,
  });
  final SeasonPlan plan;
  final RamadanDetails details;
  final RamadanReport report;
  final List<Transaction> txns;
  final RamadanText text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final RamadanText r = text;
    final TextTheme t = Theme.of(context).textTheme;
    final DsColors c = context.dsColors;
    final String cur = plan.budget.currencyCode;
    String money(int m) => _format(context, m, cur);
    final TextStyle? muted = t.bodySmall?.copyWith(color: c.textMuted);
    final BasketRegion region =
        details.basket?.region ?? BasketRegion.ofCurrency(cur);
    final RamadanBasket basket =
        details.basket ?? RamadanBasket.start(region);

    Widget stageRow(RamadanStage s) {
      if (s.current) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: DsSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // The amounts go under the name when a narrow screen can't hold
              // both.
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: DsSpacing.sm,
                children: <Widget>[
                  Text('${r.stage(s.index)} · ${r.now}',
                      style: t.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  Text(r.of(money(s.spent), money(s.budget < 0 ? 0 : s.budget)),
                      style: muted),
                ],
              ),
              const SizedBox(height: DsSpacing.sm),
              BudgetProgressBar(
                  spent: s.spent, budget: s.budget < 1 ? 1 : s.budget),
              const SizedBox(height: DsSpacing.xs),
              Text(r.topicWith(s.index, eid: report.hasEid), style: muted),
            ],
          ),
        );
      }
      final bool over = s.done && s.left < 0;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: DsSpacing.md),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: DsSpacing.sm,
          children: <Widget>[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (s.done) ...<Widget>[
                  Icon(Icons.check_rounded, size: 18, color: c.textMuted),
                  const SizedBox(width: DsSpacing.xs),
                ],
                Flexible(
                  child: Text(
                      s.done
                          ? r.stage(s.index)
                          : '${r.stage(s.index)} · ${r.topicWith(s.index, eid: report.hasEid)}',
                      style: t.bodyMedium),
                ),
              ],
            ),
            Text(
                s.done
                    ? r.of(money(s.spent), money(s.budget < 0 ? 0 : s.budget))
                    : money(s.share),
                style: over
                    ? muted?.copyWith(color: c.warning)
                    : muted),
          ],
        ),
      );
    }

    // Stages before a plan begun during Ramadan hold nothing: left out.
    final List<RamadanStage> shown = <RamadanStage>[
      for (final RamadanStage s in report.stages)
        if (s.share > 0 || s.spent > 0 || s.current) s,
    ];
    final int wanted = basket.wanted.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // The 30th day, unless the moon was seen the evening before.
        if (report.day == 30 && report.days == 30) ...<Widget>[
          GlassCard(
            child: Row(
              children: <Widget>[
                Expanded(child: Text(r.eidToday, style: t.titleSmall)),
                TextButton(
                  onPressed: () =>
                      ref.read(ramadanActionsProvider).endAfter29(plan),
                  child: Text(r.eidTodayYes),
                ),
              ],
            ),
          ),
          const SizedBox(height: DsSpacing.gridGap),
        ],
        if (report.ended) ...<Widget>[
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(r.goodbye,
                    style: t.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: DsSpacing.xs),
                Text(r.goodbyeNext, style: muted),
              ],
            ),
          ),
          const SizedBox(height: DsSpacing.gridGap),
        ],
        if (report.current >= 1 && !report.ended) ...<Widget>[
          _DailyCard(
              plan: plan,
              details: details,
              report: report,
              txns: txns,
              region: region),
          const SizedBox(height: DsSpacing.gridGap),
        ],
        if (report.current == 4) ...<Widget>[
          _FitrCard(plan: plan, report: report),
          const SizedBox(height: DsSpacing.gridGap),
        ],
        GlassCard(
          onTap: () => context.push('/ramadan/basket'),
          child: Row(
            children: <Widget>[
              Icon(Icons.shopping_basket_outlined, color: c.brand),
              const SizedBox(width: DsSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(r.basketTitle(region),
                        style: t.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    Text(r.basketHint, style: muted),
                    if (details.giving != null)
                      Text(
                          '${r.givingBaskets}: ${r.of('${details.giving!.ready}', '${details.giving!.count}')}',
                          style: muted),
                  ],
                ),
              ),
              Text(r.of('${basket.boughtCount}', '$wanted'), style: muted),
              Icon(Icons.chevron_right_rounded, color: c.textFaint),
            ],
          ),
        ),
        const SizedBox(height: DsSpacing.gridGap),
        GlassCard(
          padding: const EdgeInsets.symmetric(
              horizontal: DsSpacing.lg, vertical: DsSpacing.xs),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < shown.length; i++) ...<Widget>[
                if (i > 0) Divider(height: 1, color: c.border),
                stageRow(shown[i]),
              ],
              // Eid money, kept apart from the weeks.
              if (report.hasEid) ...<Widget>[
                Divider(height: 1, color: c.border),
                Padding(
                  key: const ValueKey<String>('ramadan-eid-line'),
                  padding: const EdgeInsets.symmetric(vertical: DsSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: DsSpacing.sm,
                        children: <Widget>[
                          Text(r.eidLine, style: t.bodyMedium),
                          Text(
                              r.of(money(report.eidSpent),
                                  money(report.eidBudget)),
                              style: report.eidSpent > report.eidBudget
                                  ? muted?.copyWith(color: c.warning)
                                  : muted),
                        ],
                      ),
                      const SizedBox(height: DsSpacing.sm),
                      BudgetProgressBar(
                          spent: report.eidSpent, budget: report.eidBudget),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        // The result: where the season's money went.
        if (report.ended && report.byCategory.isNotEmpty) ...<Widget>[
          const SizedBox(height: DsSpacing.gridGap),
          GlassCard(
            key: const ValueKey<String>('ramadan-by-category'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(r.byCategory,
                    style:
                        t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: DsSpacing.sm),
                for (final MapEntry<String, int> e
                    in report.byCategory.entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                  Catalog.label(e.key,
                                      lang: appLangOf(context)),
                                  style: t.bodyMedium,
                                  overflow: TextOverflow.ellipsis),
                            ),
                            Text(money(e.value), style: muted),
                            const SizedBox(width: DsSpacing.sm),
                            SizedBox(
                              width: 40,
                              child: Text(
                                  ltr('${report.spent == 0 ? 0 : (e.value * 100 / report.spent).round()}%'),
                                  textAlign: TextAlign.end,
                                  style: t.labelSmall),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: report.spent == 0
                                ? 0
                                : e.value / report.spent,
                            minHeight: 5,
                            color: c.brand,
                            backgroundColor: c.border,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: DsSpacing.gridGap),
        GlassCard(
          onTap: () => _CountedSheet.show(context, plan.id),
          child: Row(
            children: <Widget>[
              Icon(Icons.checklist_rounded, color: c.brand),
              const SizedBox(width: DsSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(r.expenses, style: t.titleSmall),
                    // One set of expenses, not a second budget.
                    Text(r.alsoMonthly, style: muted),
                  ],
                ),
              ),
              const SizedBox(width: DsSpacing.sm),
              Text('${report.counted.length}', style: muted),
              Icon(Icons.chevron_right_rounded, color: c.textFaint),
            ],
          ),
        ),
      ],
    );
  }
}

/// The small things bought before iftar: a tap, the usual amount already
/// written, and it is recorded.
class _DailyCard extends ConsumerWidget {
  const _DailyCard({
    required this.plan,
    required this.details,
    required this.report,
    required this.txns,
    required this.region,
  });
  final SeasonPlan plan;
  final RamadanDetails details;
  final RamadanReport report;
  final List<Transaction> txns;
  final BasketRegion region;

  Future<void> _record(
      BuildContext context, WidgetRef ref, String key, String name) async {
    final RamadanText r = RamadanText(appLangOf(context));
    final String cur = plan.budget.currencyCode;
    final int? last = details.dailyPrices[key];
    final double? v = await showAmountDialog(context,
        title: name,
        initial: last == null ? null : Money(last, cur).asDouble,
        currency: cur);
    if (v == null) return;
    final TransactionActions undo = ref.read(transactionActionsProvider);
    final String id = await ref
        .read(ramadanActionsProvider)
        .recordDaily(plan, key, name, Money.fromDouble(v, cur).minorUnits);
    AppNotify.success(r.recorded,
        action: NotifyAction(
            label: r.undo,
            onPressed: () => undo.delete(id)));
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final String? name = await askItemName(context);
    if (name != null) {
      await ref.read(ramadanActionsProvider).addDaily(plan.id, name);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final RamadanText r = RamadanText(appLangOf(context));
    final TextTheme t = Theme.of(context).textTheme;
    final DsColors c = context.dsColors;
    final Map<String, String> items = <String, String>{
      for (final String k in RamadanDaily.keysFor(region)) k: r.name(k),
      ...details.ownDaily,
    };
    final List<MapEntry<String, int>> top = RamadanDaily.totals(
            txns, report.counted, plan.budget.currencyCode)
        .entries
        .toList()
      ..sort((MapEntry<String, int> a, MapEntry<String, int> b) =>
          b.value.compareTo(a.value));

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(r.daily,
              style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          Text(r.dailyHint,
              style: t.bodySmall?.copyWith(color: c.textMuted)),
          const SizedBox(height: DsSpacing.md),
          Wrap(
            spacing: DsSpacing.sm,
            runSpacing: DsSpacing.xs,
            children: <Widget>[
              for (final MapEntry<String, String> e in items.entries)
                InputChip(
                  label: Text(e.value),
                  onPressed: () => _record(context, ref, e.key, e.value),
                  onDeleted: details.ownDaily.containsKey(e.key)
                      ? () => ref
                          .read(ramadanActionsProvider)
                          .removeDaily(plan.id, e.key)
                      : null,
                ),
              ActionChip(
                avatar: const Icon(Icons.add_rounded, size: 16),
                label: Text(r.add),
                onPressed: () => _add(context, ref),
              ),
            ],
          ),
          // Where the small amounts went: the two or three that add up most.
          if (top.isNotEmpty) ...<Widget>[
            const SizedBox(height: DsSpacing.md),
            Text(r.dailyMonth,
                style: t.bodySmall?.copyWith(color: c.textMuted)),
            for (final MapEntry<String, int> e in top.take(3))
              Padding(
                padding: const EdgeInsets.only(top: DsSpacing.xs),
                child: Row(
                  children: <Widget>[
                    Expanded(
                        child: Text(items[e.key] ?? r.name(e.key),
                            style: t.bodyMedium)),
                    Text(
                        _format(
                            context, e.value, plan.budget.currencyCode),
                        style: t.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Zakat al-Fitr, in the last week. The amount per person is the one the
/// user's country announces: typed, never suggested.
class _FitrCard extends ConsumerStatefulWidget {
  const _FitrCard({required this.plan, required this.report});
  final SeasonPlan plan;
  final RamadanReport report;

  @override
  ConsumerState<_FitrCard> createState() => _FitrCardState();
}

class _FitrCardState extends ConsumerState<_FitrCard> {
  int _people = 1;
  int? _each;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final RamadanText r = RamadanText(appLangOf(context));
    final TextTheme t = Theme.of(context).textTheme;
    final DsColors c = context.dsColors;
    final String cur = widget.plan.budget.currencyCode;
    if (widget.report.counted
        .any((String id) => id.endsWith(RamadanDaily.fitrMark))) {
      return GlassCard(
        child: Row(
          children: <Widget>[
            Icon(Icons.check_circle_rounded, color: c.income),
            const SizedBox(width: DsSpacing.md),
            Expanded(child: Text(r.fitrDone, style: t.titleSmall)),
          ],
        ),
      );
    }
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(r.fitr,
              style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          Text(r.fitrHint, style: t.bodySmall?.copyWith(color: c.textMuted)),
          const SizedBox(height: DsSpacing.sm),
          Row(
            children: <Widget>[
              Expanded(child: Text(r.people, style: t.bodyMedium)),
              IconButton(
                tooltip: '-1',
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: _people <= 1
                    ? null
                    : () => setState(() => _people--),
              ),
              Text('$_people', style: t.titleMedium),
              IconButton(
                tooltip: '+1',
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () => setState(() => _people++),
              ),
            ],
          ),
          Row(
            children: <Widget>[
              Expanded(child: Text(r.perPerson, style: t.bodyMedium)),
              TextButton(
                onPressed: () async {
                  final double? v = await showAmountDialog(context,
                      title: r.perPerson,
                      initial:
                          _each == null ? null : Money(_each!, cur).asDouble,
                      currency: cur);
                  if (v != null && mounted) {
                    setState(
                        () => _each = Money.fromDouble(v, cur).minorUnits);
                  }
                },
                child: Text(
                    _each == null ? r.add : _format(context, _each!, cur)),
              ),
            ],
          ),
          if (_each != null) ...<Widget>[
            const SizedBox(height: DsSpacing.sm),
            DsButton(
              label:
                  '${r.fitrRecord} · ${_format(context, _each! * _people, cur)}',
              variant: DsButtonVariant.secondary,
              expand: true,
              onPressed: _busy
                  ? null
                  : () async {
                      setState(() => _busy = true);
                      await ref
                          .read(ramadanActionsProvider)
                          .recordFitr(widget.plan, _each! * _people, r.fitr);
                      if (mounted) setState(() => _busy = false);
                    },
            ),
          ],
        ],
      ),
    );
  }
}

/// A name for an item of the user's own; null when empty or cancelled.
Future<String?> askItemName(BuildContext context) async {
  final AppLocalizations l = AppLocalizations.of(context);
  final RamadanText r = RamadanText(appLangOf(context));
  final TextEditingController name = TextEditingController();
  final bool? ok = await showDialog<bool>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: Text(r.add),
      content: TextField(
        controller: name,
        autofocus: true,
        maxLength: 40,
        decoration: InputDecoration(labelText: r.itemName),
        onSubmitted: (_) => Navigator.of(ctx).pop(true),
      ),
      actions: <Widget>[
        TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l.cancel)),
        TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l.save)),
      ],
    ),
  );
  final String v = name.text.trim();
  return ok == true && v.isNotEmpty ? v : null;
}

/// Which expenses count: those of the season, and the month before it.
class _CountedSheet extends ConsumerWidget {
  const _CountedSheet({required this.planId});
  final String planId;

  static Future<void> show(BuildContext context, String planId) =>
      showModalBottomSheet<void>(
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: context.dsColors.surface,
        builder: (_) => FractionallySizedBox(
            heightFactor: 0.85, child: _CountedSheet(planId: planId)),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLang lang = appLangOf(context);
    final RamadanText r = RamadanText(lang);
    final TextTheme t = Theme.of(context).textTheme;
    final DsColors c = context.dsColors;
    final Locale locale = Localizations.localeOf(context);
    final SeasonPlan? plan =
        (ref.watch(seasonPlansProvider).valueOrNull ?? const <SeasonPlan>[])
            .where((SeasonPlan p) => p.id == planId)
            .firstOrNull;
    final RamadanDetails? details = plan?.ramadan;
    if (plan == null || details == null) return const SizedBox.shrink();
    final List<Transaction> list = <Transaction>[
      for (final Transaction x
          in ref.watch(transactionsProvider).valueOrNull ??
              const <Transaction>[])
        if (x.isExpense &&
            daysBetween(plan.start, x.date) >= -30 &&
            daysBetween(x.date, plan.end) >= 0 &&
            x.inCurrency(plan.budget.currencyCode) != null)
          x,
    ]..sort((Transaction a, Transaction b) => b.date.compareTo(a.date));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
              DsSpacing.lg, DsSpacing.md, DsSpacing.xs, 0),
          child: Row(
            children: <Widget>[
              Expanded(child: Text(r.expenses, style: t.titleMedium)),
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                icon: Icon(Icons.close_rounded, color: c.textMuted),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsSpacing.lg),
          child: Text(r.expensesHint,
              style: t.bodySmall?.copyWith(color: c.textMuted)),
        ),
        Expanded(
          child: list.isEmpty
              ? Center(child: Text(r.noExpenses, style: t.bodyMedium))
              : ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (BuildContext context, int i) {
                    final Transaction x = list[i];
                    final String cat = Catalog.label(x.category, lang: lang);
                    return CheckboxListTile(
                      value: RamadanReport.counts(plan, details, x),
                      title: Text(
                          x.description.isEmpty ? cat : x.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      subtitle: Text('$cat · ${shortDayText(locale, x.date)}'),
                      secondary: Text(_format(
                          context,
                          x
                              .inCurrency(plan.budget.currencyCode)!
                              .amount
                              .minorUnits,
                          plan.budget.currencyCode)),
                      onChanged: (bool? on) => ref
                          .read(ramadanActionsProvider)
                          .setCounted(plan, x, on ?? false),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

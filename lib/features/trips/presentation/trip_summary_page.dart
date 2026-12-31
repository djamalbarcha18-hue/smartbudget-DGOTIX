import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/core/budget/budget_alert.dart';
import 'package:smartbudget/design_system/tokens/ds_budget_alert.dart';
import 'package:smartbudget/design_system/components/budget_progress_bar.dart';
import 'package:smartbudget/design_system/components/ds_back_button.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/ds_states.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/icons/sb_icons.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/transactions/presentation/transaction_editor_sheet.dart';
import 'package:smartbudget/features/trips/application/trips_controller.dart';
import 'package:smartbudget/features/trips/domain/destination.dart';
import 'package:smartbudget/features/trips/domain/trip.dart';
import 'package:smartbudget/features/trips/domain/trip_item.dart';
import 'package:smartbudget/features/trips/domain/trip_report.dart';
import 'package:smartbudget/features/trips/presentation/trip_editor_sheet.dart';
import 'package:smartbudget/features/trips/presentation/trip_share_page.dart';
import 'package:smartbudget/features/trips/presentation/trip_text.dart';
import 'package:smartbudget/features/trips/presentation/trip_widgets.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// What a trip cost: total, categories, budget, daily average — as real
/// values or, with the switch at the top, as percentages only.
class TripSummaryPage extends ConsumerWidget {
  const TripSummaryPage({super.key, required this.tripId});
  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final TextTheme t = Theme.of(context).textTheme;
    final AsyncValue<List<Trip>> all = ref.watch(tripsProvider);
    Trip? trip;
    for (final Trip x in all.valueOrNull ?? const <Trip>[]) {
      if (x.id == tripId) trip = x;
    }
    if (trip == null) {
      return all.isLoading
          ? const DsLoading()
          : DsEmpty(
              icon: Icons.flight_takeoff_outlined,
              title: l.tripsEmptyTitle,
              action: const DsBackButton(fallbackRoute: '/trips'),
            );
    }
    final Trip tr = trip;
    final DestinationCatalog catalog =
        ref.watch(destinationCatalogProvider).valueOrNull ??
            DestinationCatalog.empty;
    final List<Transaction> txns =
        ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[];
    final TripReport r = TripReport.of(tr, txns, AppClock.now(),
        currency: ref.watch(baseCurrencyProvider));
    final bool pct = ref.watch(tripPercentModeProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(DsSpacing.pageGutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const DsBackButton(fallbackRoute: '/trips'),
              const SizedBox(width: DsSpacing.xs),
              Expanded(child: Text(l.tripSummaryTitle, style: t.headlineSmall
            ?.copyWith(color: context.dsColors.onPage))),
            ],
          ),
          const SizedBox(height: DsSpacing.md),
          TripJourney(status: TripMath.status(tr, AppClock.now())),
          const SizedBox(height: DsSpacing.md),
          TripValueToggle(percentOnly: pct),
          const SizedBox(height: DsSpacing.lg),
          ClipRRect(
            borderRadius: DsRadius.brLg,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _Hero(
                    trip: tr,
                    report: r,
                    destination: catalog.byText(tr.destination)),
                if (r.hasExpenses)
                  _TotalPanel(report: r, percentOnly: pct)
                else
                  _NoExpenses(trip: tr),
              ],
            ),
          ),
          if (r.hasExpenses && r.hasBudget) ...<Widget>[
            const SizedBox(height: DsSpacing.lg),
            _BudgetPanel(report: r, percentOnly: pct),
          ],
          if (r.plan.isNotEmpty) ...<Widget>[
            const SizedBox(height: DsSpacing.lg),
            TripPlanPanel(
              report: r,
              percentOnly: pct,
              onEdit: () =>
                  TripEditorSheet.show(context, existing: tr, editSplit: true),
            ),
          ],
          // Shared once the trip is over: the result is complete, and it
          // never tells anyone the user is away right now.
          if (r.hasExpenses &&
              TripMath.status(tr, AppClock.now()) ==
                  TripStatus.ended) ...<Widget>[
            const SizedBox(height: DsSpacing.xl),
            DsButton(
              label: l.tripShareTitle,
              icon: Icons.ios_share_rounded,
              expand: true,
              onPressed: () => TripSharePage.open(context, tripId: tr.id),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Real value" | "Percentage" (shared with the share card).
class TripValueToggle extends ConsumerWidget {
  const TripValueToggle({super.key, required this.percentOnly});
  final bool percentOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    return Tooltip(
      message: l.tripShowAs,
      child: SegmentedButton<bool>(
        showSelectedIcon: false,
        segments: <ButtonSegment<bool>>[
          ButtonSegment<bool>(value: false, label: Text(l.tripShowReal)),
          ButtonSegment<bool>(value: true, label: Text(l.tripShowPercent)),
        ],
        selected: <bool>{percentOnly},
        onSelectionChanged: (Set<bool> v) =>
            ref.read(tripPercentModeProvider.notifier).state = v.first,
      ),
    );
  }
}

/// The destination's picture (or its icon on a colour), its name, and the
/// days and travellers over it.
class _Hero extends StatelessWidget {
  const _Hero(
      {required this.trip, required this.report, required this.destination});
  final Trip trip;
  final TripReport report;
  final Destination? destination;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLang lang = appLangOf(context);
    final String? image = destination?.image;
    const Color ink = Colors.white;
    final TextStyle meta = (t.bodySmall ?? const TextStyle())
        .copyWith(color: ink.withValues(alpha: 0.92));
    return SizedBox(
      height: 190,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          ColoredBox(color: Color.lerp(c.brand, Colors.black, 0.35)!),
          if (image != null)
            Image.asset(image,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink())
          else
            PositionedDirectional(
              end: DsSpacing.xl,
              top: DsSpacing.lg,
              child: Icon(destinationIcon(destination?.icon),
                  size: 110, color: ink.withValues(alpha: 0.16)),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[Color(0x14000000), Color(0x99000000)],
              ),
            ),
          ),
          if (report.hasExpenses)
            PositionedDirectional(
              top: DsSpacing.md,
              start: DsSpacing.md,
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: report.underBudget
                      ? c.income
                      : Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  report.underBudget
                      ? l.tripSavedPct(report.savedPct!)
                      : l.tripNiceTrip,
                  style: t.labelSmall
                      ?.copyWith(color: ink, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          PositionedDirectional(
            start: DsSpacing.lg,
            end: DsSpacing.lg,
            bottom: DsSpacing.md,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  destination?.nameFor(lang) ?? trip.destination,
                  style: t.headlineSmall
                      ?.copyWith(color: ink, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: DsSpacing.xs),
                Wrap(
                  spacing: DsSpacing.md,
                  runSpacing: DsSpacing.xxs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    if (trip.origin != null)
                      _Meta(
                          SbIcons.tripTakeoff,
                          tripRoute(
                              trip.origin!,
                              destination?.nameFor(lang) ?? trip.destination,
                              Directionality.of(context)),
                          meta),
                    _Meta(Icons.calendar_today_outlined,
                        l.tripDaysCount(TripDays.total(trip)), meta),
                    if (trip.travelers > 1)
                      _Meta(Icons.group_outlined,
                          l.tripTravelersCount(trip.travelers), meta),
                    if (trip.level != null)
                      _Meta(Icons.sell_outlined, tripLevelLabel(l, trip.level!),
                          meta),
                    _Meta(tripStatusIcon(TripMath.status(trip, AppClock.now())),
                        trip.name, meta),
                    // With whom: the agency of an organized trip.
                    if (trip.kind == TripKind.organized)
                      _Meta(
                          SbIcons.tripPackage,
                          trip.agency == null
                              ? tripKindLabel(l, trip.kind)
                              : l.tripOrganizedWith(trip.agency!),
                          meta),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta(this.icon, this.text, this.style);
  final IconData icon;
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: style.color),
          const SizedBox(width: DsSpacing.xs),
          Flexible(
            child:
                Text(text, style: style, overflow: TextOverflow.ellipsis),
          ),
        ],
      );
}

/// The total (with per person and per day), then the split by category.
class _TotalPanel extends StatelessWidget {
  const _TotalPanel({required this.report, required this.percentOnly});
  final TripReport report;
  final bool percentOnly;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final TripReport r = report;
    final NumberFormat percent =
        NumberFormat.percentPattern(Localizations.localeOf(context).toString());
    final TextStyle side =
        (t.bodySmall ?? const TextStyle()).copyWith(color: c.textMuted);

    final Widget headline;
    if (!percentOnly) {
      headline = Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l.tripTotalSpent, style: side),
                Text(MoneyFormatter.format(r.spent),
                    style: t.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              if (r.perPerson != null)
                Text(l.tripPerPerson(MoneyFormatter.format(r.perPerson!)),
                    style: side),
              Text(l.tripPerDay(MoneyFormatter.format(r.dailyAverage)),
                  style: side),
            ],
          ),
        ],
      );
    } else if (r.hasBudget) {
      headline = Text(l.tripUsedPct(r.usedPct!),
          style: t.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: r.overBudget ? c.expense : null));
    } else {
      headline = Text(l.tripByCategory,
          style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700));
    }

    return Container(
      color: c.surface,
      padding: const EdgeInsets.all(DsSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          headline,
          const SizedBox(height: DsSpacing.lg),
          TripSegmentBar(categories: r.categories, height: 12),
          const SizedBox(height: DsSpacing.md),
          for (int i = 0; i < r.categories.length; i++)
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                  vertical: DsSpacing.xs + 2),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                        color: tripItemColor(r.categories[i].item),
                        shape: BoxShape.circle),
                  ),
                  const SizedBox(width: DsSpacing.sm),
                  Icon(tripItemIcon(r.categories[i].item),
                      size: 20, color: c.textMuted),
                  const SizedBox(width: DsSpacing.sm),
                  Expanded(
                    child: Text(tripItemLabel(l, r.categories[i].item),
                        style: t.bodyMedium),
                  ),
                  Text(
                    percentOnly
                        ? percent.format(r.categories[i].share)
                        : MoneyFormatter.format(r.categories[i].amount),
                    style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A bar split by category, in the chart colours.
class TripSegmentBar extends StatelessWidget {
  const TripSegmentBar(
      {super.key, required this.categories, this.height = 10, this.gap = 3});
  final List<TripItemShare> categories;
  final double height;
  final double gap;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < categories.length; i++) ...<Widget>[
              if (i > 0) SizedBox(width: gap),
              Expanded(
                flex: (categories[i].share * 1000).round().clamp(1, 1000),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tripItemColor(categories[i].item),
                    borderRadius: BorderRadius.circular(height),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
}

/// Planned against actual, daily average, what was saved, biggest category.
class _BudgetPanel extends StatelessWidget {
  const _BudgetPanel({required this.report, required this.percentOnly});
  final TripReport report;
  final bool percentOnly;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final TripReport r = report;
    String money(Money m) => MoneyFormatter.format(m);
    final double scale = r.spent.minorUnits > r.budget!.minorUnits
        ? r.spent.minorUnits.toDouble()
        : r.budget!.minorUnits.toDouble();
    final TripItemShare? top = r.top;
    final Money diff = r.difference!;

    Widget bar(String label, String value, Widget track) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                    child: Text(label,
                        style: t.bodySmall?.copyWith(color: c.textMuted))),
                Text(value,
                    style: t.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: DsSpacing.xs),
            track,
          ],
        );

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!percentOnly) ...<Widget>[
            Text(l.tripUsedPct(r.usedPct!),
                style: t.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: r.overBudget ? c.expense : null)),
            const SizedBox(height: DsSpacing.md),
          ],
          bar(l.tripPlanned, percentOnly ? '100%' : money(r.budget!),
              // Neutral: the reference, so the actual bar below is the one
              // that speaks (a red brand, as in Pomegranate, hid an overspend).
              TripBar(
                  value: r.budget!.minorUnits / scale,
                  color: c.textFaint.withValues(alpha: 0.7))),
          const SizedBox(height: DsSpacing.sm),
          bar(
              l.tripActual,
              percentOnly ? '${r.usedPct}%' : money(r.spent),
              // Same scale as the planned bar above; colour from the shared
              // budget alert levels.
              BudgetProgressBar(
                  spent: r.spent.minorUnits,
                  budget: r.budget!.minorUnits,
                  fill: r.spent.minorUnits / scale,
                  minHeight: 8)),
          const SizedBox(height: DsSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: TripStat(
                  label: l.tripDailyAverage,
                  value: percentOnly
                      ? l.tripDailyPctOfBudget(r.dailyPctOfBudget!)
                      : money(r.dailyAverage),
                ),
              ),
              Expanded(
                child: TripStat(
                  label: r.overBudget ? l.tripOverBudget : l.tripSavedLabel,
                  value: percentOnly
                      ? '${r.overBudget ? r.overPct : (r.savedPct ?? 0)}%'
                      : money(r.overBudget ? r.spent - r.budget! : diff),
                  color: r.overBudget ? c.expense : c.income,
                ),
              ),
            ],
          ),
          if (top != null) ...<Widget>[
            const SizedBox(height: DsSpacing.md),
            TripStat(
              label: l.tripTopCategory,
              value:
                  '${tripItemLabel(l, top.item)} · ${percentOnly ? l.tripPctOfTotal((top.share * 100).round()) : money(top.amount)}',
            ),
          ],
        ],
      ),
    );
  }
}

class _NoExpenses extends StatelessWidget {
  const _NoExpenses({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    return Container(
      color: c.surface,
      padding: const EdgeInsets.all(DsSpacing.xl),
      child: Column(
        children: <Widget>[
          Text(l.tripNoExpensesYet,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center),
          const SizedBox(height: DsSpacing.md),
          DsButton(
            label: l.tripAddExpense,
            icon: Icons.add_rounded,
            onPressed: () => TransactionEditorSheet.show(context,
                type: TransactionType.expense,
                prefill: TransactionDraft(tripId: trip.id)),
          ),
        ],
      ),
    );
  }
}

/// The budget split by item: what each was given against what it cost, and
/// a tip when one runs over (covered from the item with the most left).
class TripPlanPanel extends StatelessWidget {
  const TripPlanPanel(
      {super.key,
      required this.report,
      required this.percentOnly,
      this.onEdit});
  final TripReport report;
  final bool percentOnly;

  /// Opens the trip with its split ready to change.
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final TextTheme t = Theme.of(context).textTheme;
    final TripReport r = report;
    // Amounts stay hidden in "percentage" mode, the tip with them.
    final TripItemTip? tip = percentOnly ? null : r.tip;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(l.tripSplitTitle,
                    style:
                        t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              ),
              if (onEdit != null)
                TextButton.icon(
                  icon: const Icon(Icons.tune_rounded, size: 16),
                  label: Text(l.tripSplitEdit),
                  onPressed: onEdit,
                ),
            ],
          ),
          if (tip != null) ...<Widget>[
            const SizedBox(height: DsSpacing.sm),
            TripTipBox(tip: tip),
          ],
          for (final TripItemPlan p in r.plan)
            _PlanRow(plan: p, report: r, percentOnly: percentOnly),
        ],
      ),
    );
  }
}

/// One item: its name, what it cost of its share, a bar, and what is left.
///
/// The bar keeps the item's own colour (the same as in the chart and the
/// share card) so six items never turn into six traffic lights; the trip's
/// total bar above carries the budget colours. An item only stands out
/// when it needs attention: from 90% of its share the "left" line turns
/// red, and once over its share the bar takes the shared over-budget look
/// (deeper red, a notch where the share ended, "+X%"), as everywhere else.
class _PlanRow extends StatelessWidget {
  const _PlanRow(
      {required this.plan, required this.report, required this.percentOnly});
  final TripItemPlan plan;
  final TripReport report;
  final bool percentOnly;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final TripItemPlan p = plan;
    final TripReport r = report;
    String money(Money m) => MoneyFormatter.format(m);
    final bool other = p.item == TripItem.other;
    final int planned = p.planned.minorUnits;
    final int spent = p.spent.minorUnits;
    // Spent on an item that had no share at all is over it too.
    final bool unplannedSpend = !other && planned <= 0 && spent > 0;
    final BudgetAlertLevel level =
        other ? BudgetAlertLevel.normal : BudgetAlert.of(spent, planned);
    final bool over = unplannedSpend || level == BudgetAlertLevel.exceeded;
    final bool close = level == BudgetAlertLevel.warning;
    final int? overPct = other ? null : BudgetAlert.overPercent(spent, planned);
    final Color? flag = over ? c.expense : null;
    return Padding(
      padding: const EdgeInsets.only(top: DsSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(tripItemIcon(p.item),
                  size: 18, color: tripItemColor(p.item)),
              const SizedBox(width: DsSpacing.xs),
              Expanded(
                child: Text(tripItemLabel(l, p.item), style: t.bodyMedium),
              ),
              Text(
                p.item == TripItem.other
                    ? percentOnly
                        ? '${(p.spent.minorUnits / r.spent.minorUnits * 100).round()}%'
                        : money(p.spent)
                    : percentOnly
                        ? '${(p.ratio * 100).round()}%'
                        : l.tripItemOfPlanned(money(p.spent), money(p.planned)),
                style: t.bodySmall
                    ?.copyWith(fontWeight: FontWeight.w700, color: flag),
              ),
            ],
          ),
          const SizedBox(height: DsSpacing.xs),
          if (unplannedSpend)
            TripBar(value: 1, color: c.budgetExceeded)
          else if (over)
            BudgetProgressBar(spent: spent, budget: planned, minHeight: 8)
          else
            TripBar(value: other ? 1 : p.ratio, color: tripItemColor(p.item)),
          if (p.item != TripItem.other && !percentOnly)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                p.over
                    // "+X%" on the line below, where there is room: the
                    // name row is already full on narrow phones.
                    ? '${l.tripItemOverBy(money(p.spent - p.planned))}'
                        '${overPct == null ? '' : ' · \u2066+$overPct%\u2069'}'
                    : l.tripItemLeftAmount(money(p.left)),
                // Red from 90% of the share: an early, quiet heads-up.
                style: t.labelSmall?.copyWith(
                    color: over || close ? c.expense : c.textMuted),
              ),
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/design_system/motion/ds_motion.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/ds_states.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/tokens/ds_breakpoints.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/transactions/presentation/transaction_editor_sheet.dart';
import 'package:smartbudget/features/trips/application/trips_controller.dart';
import 'package:smartbudget/features/trips/domain/destination.dart';
import 'package:smartbudget/features/trips/domain/trip.dart';
import 'package:smartbudget/features/trips/presentation/trip_editor_sheet.dart';
import 'package:smartbudget/features/trips/presentation/trip_share_page.dart';
import 'package:smartbudget/features/trips/presentation/trip_text.dart';
import 'package:smartbudget/features/trips/presentation/trip_widgets.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// My trips: current and upcoming, then past.
class TripsPage extends ConsumerWidget {
  const TripsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final List<Trip> trips =
        ref.watch(tripsProvider).valueOrNull ?? const <Trip>[];
    final DateTime now = AppClock.now();
    final List<Trip> current = TripMath.current(trips, now);
    final List<Trip> past = TripMath.past(trips, now);

    final bool wide = !context.isMobile;
    Widget grid(List<Trip> items) => LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) {
            final int cols = wide && box.maxWidth > 760 ? 2 : 1;
            final double w = (box.maxWidth - DsSpacing.lg * (cols - 1)) / cols;
            return Wrap(
              spacing: DsSpacing.lg,
              runSpacing: DsSpacing.lg,
              children: <Widget>[
                for (final Trip x in items)
                  SizedBox(width: w, child: _TripCard(trip: x)),
              ],
            );
          },
        );
    Widget section(String title) => Padding(
          padding: const EdgeInsetsDirectional.only(bottom: DsSpacing.md),
          child: Text(title,
              style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(DsSpacing.pageGutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: DsSpacing.md,
            spacing: DsSpacing.md,
            children: <Widget>[
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(l.navTrips, style: t.headlineSmall),
                  const SizedBox(height: DsSpacing.xs),
                  Text(l.tripsSubtitle,
                      style: t.bodySmall?.copyWith(color: c.textMuted)),
                ],
              ),
              DsButton(
                label: l.tripNew,
                icon: Icons.add_rounded,
                onPressed: () => TripEditorSheet.show(context),
              ),
            ],
          ),
          const SizedBox(height: DsSpacing.xl),
          if (trips.isEmpty) ...<Widget>[
            const TripJourneyIntro(),
            const SizedBox(height: DsSpacing.lg),
          ],
          if (trips.isEmpty)
            DsEmpty(
              icon: Icons.flight_takeoff_outlined,
              title: l.tripsEmptyTitle,
              message: l.tripsEmptyBody,
            ),
          if (current.isNotEmpty) ...<Widget>[
            section(l.tripsCurrent),
            grid(current),
            const SizedBox(height: DsSpacing.xxl),
          ],
          if (past.isNotEmpty) ...<Widget>[
            section(l.tripsPast),
            grid(past),
          ],
        ],
      ),
    );
  }
}

class _TripCard extends ConsumerWidget {
  const _TripCard({required this.trip});
  final Trip trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final DateTime now = AppClock.now();
    final DestinationCatalog catalog =
        ref.watch(destinationCatalogProvider).valueOrNull ??
            DestinationCatalog.empty;
    final List<Transaction> txns =
        ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[];
    final Money? budget = trip.plannedBudget;
    final String currency =
        budget?.currencyCode ?? ref.watch(baseCurrencyProvider);
    final Money spent = TripMath.spent(trip, txns, currency);
    final int count = TripMath.expensesOf(trip, txns).length;
    final bool over = budget != null && spent.minorUnits > budget.minorUnits;
    final Color chipColor = tripStatusColor(c, trip, now);
    final TripStatus status = TripMath.status(trip, now);
    // The one thing to do now, by stage.
    final (String, IconData, VoidCallback)? next = switch (status) {
      TripStatus.upcoming when budget == null => (
          l.tripSetBudget,
          Icons.account_balance_wallet_outlined,
          () => TripEditorSheet.show(context, existing: trip),
        ),
      TripStatus.upcoming => null,
      TripStatus.active => (
          l.tripAddExpense,
          Icons.add_rounded,
          () => TransactionEditorSheet.show(context,
              type: TransactionType.expense,
              prefill: TransactionDraft(tripId: trip.id)),
        ),
      TripStatus.ended when count > 0 => (
          l.tripMakeCard,
          Icons.photo_camera_outlined,
          () => TripSharePage.open(context, tripId: trip.id),
        ),
      TripStatus.ended => (
          l.tripAddExpense,
          Icons.add_rounded,
          () => TransactionEditorSheet.show(context,
              type: TransactionType.expense,
              prefill: TransactionDraft(tripId: trip.id)),
        ),
    };

    return GlassCard(
      onTap: () => context.push('/trips/${trip.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              DestinationAvatar(
                  destination: catalog.byText(trip.destination), size: 44),
              const SizedBox(width: DsSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(trip.name,
                        style: t.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    // Place and dates on their own lines, so a place in
                    // another script never reorders the dates around it.
                    Text(catalog.display(trip.destination, appLangOf(context)),
                        style: t.bodySmall?.copyWith(color: c.textMuted)),
                    Text(
                        trip.level == null
                            ? tripDates(context, trip)
                            : '${tripDates(context, trip)} · ${tripLevelLabel(l, trip.level!)}',
                        style: t.bodySmall?.copyWith(color: c.textFaint)),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: chipColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(tripStatusIcon(TripMath.status(trip, now)),
                        size: 13, color: chipColor),
                    const SizedBox(width: 4),
                    Text(tripStatusLabel(l, trip, now),
                        style: t.labelSmall?.copyWith(
                            color: chipColor, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon:
                    Icon(Icons.more_vert_rounded, size: 18, color: c.textFaint),
                color: c.bgElevated,
                onSelected: (String v) async {
                  if (v == 'summary') {
                    await context.push('/trips/${trip.id}');
                  } else if (v == 'edit') {
                    await TripEditorSheet.show(context, existing: trip);
                  } else if (v == 'delete') {
                    await _confirmDelete(context, ref, l);
                  } else if (v == 'stillTravelling') {
                    await ref.read(tripActionsProvider).undoReturn(trip);
                  }
                },
                itemBuilder: (_) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                      value: 'summary', child: Text(l.tripViewSummary)),
                  PopupMenuItem<String>(value: 'edit', child: Text(l.edit)),
                  if (TripMath.canUndoReturn(trip, now))
                    PopupMenuItem<String>(
                        value: 'stillTravelling',
                        child: Text(l.tripStillTravelling)),
                  PopupMenuItem<String>(value: 'delete', child: Text(l.delete)),
                ],
              ),
            ],
          ),
          const SizedBox(height: DsSpacing.md),
          TripJourney(status: status),
          const SizedBox(height: DsSpacing.lg),
          Row(
            children: <Widget>[
              Expanded(
                child: Text('${l.tripSpent} · ${l.tripExpenseCount(count)}',
                    style: t.bodySmall?.copyWith(color: c.textMuted)),
              ),
              Text(
                budget == null
                    ? MoneyFormatter.format(spent)
                    : '${MoneyFormatter.format(spent)} / ${MoneyFormatter.format(budget)}',
                style: t.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: over ? c.expense : null),
              ),
            ],
          ),
          if (budget != null && budget.minorUnits > 0) ...<Widget>[
            const SizedBox(height: DsSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: DsEased(
                // Fills smoothly to where it stands (once on screen, then from
                // the last value); the bar always ends on the real figure.
                value: (spent.minorUnits / budget.minorUnits).clamp(0.0, 1.0),
                builder: (_, double v) => LinearProgressIndicator(
                  value: v,
                  minHeight: 8,
                  backgroundColor: c.surfaceMuted,
                  valueColor:
                    AlwaysStoppedAnimation<Color>(over ? c.expense : c.income),
                ),
              ),
            ),
          ],
          if (next case (final String label, final IconData icon,
              final VoidCallback go)) ...<Widget>[
            const SizedBox(height: DsSpacing.md),
            DsButton(
              label: label,
              icon: icon,
              variant: DsButtonVariant.secondary,
              expand: true,
              onPressed: go,
            ),
          ],
          // Back home before midnight (or before the planned last day):
          // the trip moves to "after the return" right away.
          if (status == TripStatus.active) ...<Widget>[
            const SizedBox(height: DsSpacing.xs),
            DsButton(
              label: l.tripImBack,
              icon: Icons.flight_land_rounded,
              variant: DsButtonVariant.ghost,
              expand: true,
              onPressed: () => _confirmBack(context, ref, l),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmBack(
      BuildContext context, WidgetRef ref, AppLocalizations l) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l.tripImBackTitle),
        content: Text(l.tripImBackBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l.tripImBack),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(tripActionsProvider).markReturned(trip);
    // Straight to the summary: the moment to see it and share the story.
    if (context.mounted) await context.push('/trips/${trip.id}');
  }

  Future<void> _confirmDelete(
      BuildContext context, WidgetRef ref, AppLocalizations l) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l.tripDeleteTitle),
        content: Text(l.tripDeleteBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(tripActionsProvider).delete(trip);
  }
}

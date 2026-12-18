import 'package:flutter/material.dart';
import 'package:smartbudget/design_system/brand/brand_assets.dart';

import 'package:smartbudget/design_system/motion/ds_motion.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/design_system/icons/sb_icons.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/trips/domain/trip.dart';
import 'package:smartbudget/features/trips/domain/trip_report.dart';
import 'package:smartbudget/features/trips/presentation/trip_text.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// A thin rounded progress bar (value 0..1).
class TripBar extends StatelessWidget {
  const TripBar({super.key, required this.value, required this.color});
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: DsEased(
          // Fills smoothly to where it stands (once on screen, then from
          // the last value); the bar always ends on the real figure.
          value: value.clamp(0.0, 1.0),
          builder: (_, double v) => LinearProgressIndicator(
            value: v,
            minHeight: 8,
            backgroundColor: context.dsColors.surfaceMuted,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      );
}

/// A small label over a figure.
class TripStat extends StatelessWidget {
  const TripStat(
      {super.key, required this.label, required this.value, this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(label, style: t.labelSmall?.copyWith(color: c.textMuted)),
        const SizedBox(height: DsSpacing.xxs),
        Text(value,
            style: t.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700, color: color)),
      ],
    );
  }
}

/// A rounded tinted label ("Planning", "Ongoing", "in 12 days").
class TripChip extends StatelessWidget {
  const TripChip({super.key, required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(text,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: color, fontWeight: FontWeight.w700)),
      );
}

/// "Food is 40 over its share; Activities still has 60 to cover it."
class TripTipBox extends StatelessWidget {
  const TripTipBox({super.key, required this.tip});
  final TripItemTip tip;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    String money(Money m) => MoneyFormatter.format(m);
    return Container(
      padding: const EdgeInsets.all(DsSpacing.sm),
      decoration: BoxDecoration(
        color: c.warning.withValues(alpha: 0.1),
        borderRadius: DsRadius.brMd,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.lightbulb_outline_rounded, size: 16, color: c.warning),
          const SizedBox(width: DsSpacing.xs),
          Expanded(
            child: Text(
              tip.spare == null
                  ? l.tripTipOver(tripItemLabel(l, tip.over), money(tip.overBy))
                  : l.tripTipCover(
                      tripItemLabel(l, tip.over),
                      money(tip.overBy),
                      tripItemLabel(l, tip.spare!),
                      money(tip.spareLeft!)),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

/// The three stages SmartTrip goes with the user through: plan before,
/// log during, summary after. Their order follows the reading direction.
enum TripStep { plan, travel, back }

TripStep tripStepOf(TripStatus s) => switch (s) {
      TripStatus.upcoming => TripStep.plan,
      TripStatus.active => TripStep.travel,
      TripStatus.ended => TripStep.back,
    };

IconData tripStepIcon(TripStep s) => switch (s) {
      TripStep.plan => SbIcons.tripTakeoff,
      TripStep.travel => SbIcons.tripInFlight,
      TripStep.back => SbIcons.tripLanding,
    };

String tripStepLabel(AppLocalizations l, TripStep s) => switch (s) {
      TripStep.plan => l.tripStepPlan,
      TripStep.travel => l.tripStepTravel,
      TripStep.back => l.tripStepBack,
    };

String tripStepBody(AppLocalizations l, TripStep s) => switch (s) {
      TripStep.plan => l.tripStepPlanBody,
      TripStep.travel => l.tripStepTravelBody,
      TripStep.back => l.tripStepBackBody,
    };

/// Where a trip is: plan → on the trip → back home, the current stage lit,
/// the ones before it ticked. Set by the trip's dates.
class TripJourney extends StatelessWidget {
  const TripJourney({super.key, required this.status});
  final TripStatus status;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final TripStep now = tripStepOf(status);
    final List<Widget> row = <Widget>[];
    for (final TripStep s in TripStep.values) {
      final bool done = s.index < now.index;
      final bool current = s == now;
      final Color colour = current
          ? c.brand
          : done
              ? c.income
              : c.textFaint;
      if (s.index > 0) {
        row.add(Container(
          width: 20,
          height: 2,
          margin: const EdgeInsets.only(top: 13),
          color: s.index <= now.index ? c.income : c.surfaceMuted,
        ));
      }
      // Each stage takes a third and its label may wrap (long languages
      // on a narrow phone), never overflowing.
      row.add(Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: current ? c.brand : colour.withValues(alpha: 0.14),
              ),
              child: Icon(done ? Icons.check_rounded : tripStepIcon(s),
                  size: 16, color: current ? Colors.white : colour),
            ),
            const SizedBox(height: 4),
            Text(tripStepLabel(l, s),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.labelSmall?.copyWith(
                    color: current ? c.brand : c.textMuted,
                    fontWeight: current ? FontWeight.w700 : FontWeight.w500)),
          ],
        ),
      ));
    }
    return Semantics(
      label: tripStepLabel(l, now),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: row,
      ),
    );
  }
}

/// What SmartTrip does at each stage, shown before the first trip and when
/// creating one: the user knows from the start the app goes all the way.
class TripJourneyIntro extends StatelessWidget {
  const TripJourneyIntro({super.key, this.compact = false});

  /// One line per stage, without the heading (the new-trip sheet).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(DsSpacing.md),
      decoration: BoxDecoration(
        color: c.brand.withValues(alpha: 0.07),
        borderRadius: DsRadius.brMd,
        border: Border.all(color: c.brand.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!compact) ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(l.tripJourneyTitle,
                      style: t.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
                // DGO the traveller goes with the user through the trip.
                Image.asset(BrandAssets.owlTravel,
                    height: 56, fit: BoxFit.contain),
              ],
            ),
            const SizedBox(height: DsSpacing.sm),
          ],
          for (final TripStep s in TripStep.values)
            Padding(
              padding: EdgeInsets.only(
                  bottom: s == TripStep.back ? 0 : DsSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.brand.withValues(alpha: 0.14),
                    ),
                    child: Icon(tripStepIcon(s), size: 16, color: c.brand),
                  ),
                  const SizedBox(width: DsSpacing.sm),
                  Expanded(
                    child: Text.rich(
                      TextSpan(children: <InlineSpan>[
                        TextSpan(
                            text: '${s.index + 1}. ${tripStepLabel(l, s)}: ',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        TextSpan(
                            text: tripStepBody(l, s),
                            style: TextStyle(color: c.textMuted)),
                      ]),
                      style: t.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

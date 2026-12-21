import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/settings/islamic_features.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/design_system/components/budget_progress_bar.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/components/money_privacy.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/ramadan/application/ramadan_controller.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_plan.dart';
import 'package:smartbudget/features/ramadan/domain/season_slot.dart';
import 'package:smartbudget/features/ramadan/presentation/greeting_card.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_art.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_text.dart';
import 'package:smartbudget/features/seasons/domain/season.dart';
import 'package:smartbudget/features/seasons/presentation/season_editor_sheet.dart';
import 'package:smartbudget/features/seasons/presentation/season_text.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The home page's one seasonal place (see [SeasonSlot]): nothing at all,
/// and no gap, when no season is near.
class SeasonHomeCard extends ConsumerWidget {
  const SeasonHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SeasonSlot? slot = ref.watch(seasonSlotProvider);
    if (slot == null) return const SizedBox.shrink();
    final AppLocalizations l = AppLocalizations.of(context);
    final RamadanText r = RamadanText(appLangOf(context));
    void hide() =>
        ref.read(hiddenSeasonCardsProvider.notifier).hide(slot.key);

    final Widget card = switch (slot) {
      AskIslamicSlot() => _Plain(
          icon: Icons.nightlight_round,
          title: l.islamicFeaturesQuestion,
          body: l.islamicFeaturesHint,
          action: l.islamicFeaturesYes,
          onTap: () => IslamicFeatures.set(true),
          second: l.islamicFeaturesNo,
          onSecond: () => IslamicFeatures.set(false),
        ),
      OtherSeasonSlot(
        :final SeasonKind kind,
        :final SeasonWindow window,
        :final int daysUntil
      ) =>
        _Plain(
          icon: seasonIcon(kind),
          title: r.startsIn(seasonName(l, kind, ''), daysUntil),
          body: r.seasonHint,
          action: r.planIt,
          onTap: () =>
              SeasonEditorSheet.show(context, kind: kind, window: window),
          second: r.notNow,
          onSecond: hide,
        ),
      EidSlot() => _EidCard(onHide: hide),
      RamadanSlot(phase: RamadanPhase.next) => _Plain(
          icon: Icons.flag_outlined,
          title: r.nextTitle,
          body: r.nextBody,
          action: r.nextGo,
          onTap: () => context.go('/goals'),
          second: r.notNow,
          onSecond: hide,
        ),
      RamadanSlot(:final RamadanMoment moment, :final RamadanPhase phase) =>
        _RamadanCard(moment: moment, phase: phase, onHide: hide),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: DsSpacing.gridGap),
      child: card,
    );
  }
}

class _Plain extends StatelessWidget {
  const _Plain({
    required this.icon,
    required this.title,
    required this.body,
    required this.action,
    required this.onTap,
    required this.second,
    required this.onSecond,
  });

  final IconData icon;
  final String title;
  final String body;
  final String action;
  final VoidCallback onTap;
  final String second;
  final VoidCallback onSecond;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return GlassCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: c.brand),
          const SizedBox(width: DsSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: t.titleSmall),
                const SizedBox(height: DsSpacing.xxs),
                Text(body, style: t.bodySmall?.copyWith(color: c.textMuted)),
                const SizedBox(height: DsSpacing.xs),
                Wrap(
                  spacing: DsSpacing.sm,
                  children: <Widget>[
                    TextButton(onPressed: onTap, child: Text(action)),
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: c.textMuted),
                      onPressed: onSecond,
                      child: Text(second),
                    ),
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

/// The three days of Eid.
class _EidCard extends StatelessWidget {
  const _EidCard({required this.onHide});
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final RamadanText r = RamadanText(appLangOf(context));
    final TextTheme t = Theme.of(context).textTheme;
    return ClipRRect(
      borderRadius: DsRadius.brLg,
      child: ZellijPanel(
        tile: 36,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
              DsSpacing.lg, DsSpacing.md, DsSpacing.xs, DsSpacing.md),
          child: Row(
            children: <Widget>[
              const Lantern(state: LanternState.lit, height: 64),
              const SizedBox(width: DsSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(r.eidGreeting,
                        style: t.titleMedium?.copyWith(
                            color: RamadanColors.cream,
                            fontWeight: FontWeight.w700)),
                    Text(r.eidCardBody,
                        style:
                            t.bodySmall?.copyWith(color: RamadanColors.sky)),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                          foregroundColor: RamadanColors.gold,
                          padding: EdgeInsets.zero),
                      icon: const Icon(Icons.ios_share_rounded, size: 18),
                      label: Text(r.sendGreeting),
                      onPressed: () =>
                          GreetingSheet.show(context, Greeting.eid),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: r.notNow,
                icon: const Icon(Icons.close_rounded,
                    size: 18, color: RamadanColors.sky),
                onPressed: onHide,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RamadanCard extends ConsumerWidget {
  const _RamadanCard(
      {required this.moment, required this.phase, required this.onHide});
  final RamadanMoment moment;
  final RamadanPhase phase;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final RamadanText r = RamadanText(appLangOf(context));
    final TextTheme t = Theme.of(context).textTheme;
    final DsColors c = context.dsColors;
    final DateTime today = ref.watch(seasonTodayProvider);
    final SeasonPlan? plan = moment.plan;
    final RamadanDetails? details = plan?.ramadan;
    final RamadanReport? report = plan == null || details == null
        ? null
        : RamadanReport.of(
            plan,
            details,
            ref.watch(transactionsProvider).valueOrNull ??
                const <Transaction>[],
            today);
    final bool masked = MoneyPrivacy.maybeOf(context)?.masked ?? false;
    String money(int minor) => masked
        ? MoneyPrivacy.mask
        : ltr(MoneyFormatter.format(
            Money(minor, plan!.budget.currencyCode),
            trimWholeDecimals: true));

    final String title = switch (phase) {
      RamadanPhase.before =>
        r.startsIn(r.month, daysBetween(today, moment.start)),
      RamadanPhase.during =>
        r.dayOf(RamadanMath.dayNumber(moment.start, today)),
      _ => r.result,
    };
    final bool basketTime = RamadanMoment.basketTime(moment.start, today);
    String line = basketTime ? r.prepareBasket : r.prepare;
    RamadanStage? stage;
    if (report != null) {
      if (report.ended) {
        line = report.left >= 0
            ? '${r.savedTotal}: ${money(report.left)}'
            : '${r.overTotal} ${money(-report.left)}';
      } else {
        stage = report.stages[report.current];
        line = report.current == 0
            ? '${r.leftToPrepare}: ${money(stage.left < 0 ? 0 : stage.left)}'
            : report.exhausted
                ? r.weekUsedUp
                : report.available! < 0
                    ? '${r.overToday} ${money(-report.available!)}'
                    : '${r.availableToday}: ${money(report.available!)}';
      }
    }

    return Semantics(
      button: true,
      child: GlassCard(
        padding: EdgeInsets.zero,
        onTap: () => context.go('/ramadan'),
        child: ClipRRect(
          borderRadius: DsRadius.brLg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Night blue and zellij in a thin band; the figures sit on
              // the plain card under it.
              ZellijPanel(
                tile: 36,
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                      DsSpacing.lg, DsSpacing.sm, DsSpacing.xs, DsSpacing.sm),
                  child: Row(
                    children: <Widget>[
                      const Lantern(state: LanternState.lit, height: 38),
                      const SizedBox(width: DsSpacing.md),
                      Expanded(
                        child: Text(title,
                            style: t.titleSmall?.copyWith(
                                color: RamadanColors.cream,
                                fontWeight: FontWeight.w700)),
                      ),
                      if (report == null || report.ended)
                        IconButton(
                          tooltip: r.notNow,
                          icon: const Icon(Icons.close_rounded,
                              size: 18, color: RamadanColors.sky),
                          onPressed: onHide,
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(DsSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(line,
                              style: t.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(width: DsSpacing.sm),
                        Text(report == null ? r.start : r.open,
                            style: t.labelLarge?.copyWith(color: c.brand)),
                      ],
                    ),
                    if (stage != null) ...<Widget>[
                      const SizedBox(height: DsSpacing.sm),
                      BudgetProgressBar(
                          spent: stage.spent,
                          budget: stage.budget < 1 ? 1 : stage.budget),
                    ],
                    if (basketTime && report != null)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                              padding: EdgeInsets.zero),
                          icon: const Icon(Icons.shopping_basket_outlined,
                              size: 18),
                          label: Text(r.prepareBasket),
                          onPressed: () => context.push('/ramadan/basket'),
                        ),
                      ),
                    if (RamadanMoment.greets(moment.start, today))
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                              padding: EdgeInsets.zero),
                          icon: const Icon(Icons.ios_share_rounded, size: 18),
                          label:
                              Text('${r.ramadanGreeting} · ${r.sendGreeting}'),
                          onPressed: () =>
                              GreetingSheet.show(context, Greeting.ramadan),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

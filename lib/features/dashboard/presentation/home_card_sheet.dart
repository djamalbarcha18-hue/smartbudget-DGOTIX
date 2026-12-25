import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/billing/application/feature_gate_provider.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';
import 'package:smartbudget/features/dashboard/application/dashboard_controller.dart';
import 'package:smartbudget/features/dashboard/application/home_card_prefs.dart';
import 'package:smartbudget/features/dashboard/presentation/home_card_palette.dart';
import 'package:smartbudget/features/dashboard/presentation/home_month_card.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Customise the home card: its style (premium, ring, tiles), the premium
/// card's colour, and the rows under it (order, shown or not), with the card
/// itself as a live preview. Kept on the device.
class HomeCardSheet extends ConsumerStatefulWidget {
  const HomeCardSheet({super.key, required this.scope, required this.summary});
  final DashboardScope scope;
  final FinanceSummary summary;

  static Future<void> show(
          BuildContext context, DashboardScope scope, FinanceSummary summary) =>
      showModalBottomSheet<void>(
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => HomeCardSheet(scope: scope, summary: summary),
      );

  @override
  ConsumerState<HomeCardSheet> createState() => _HomeCardSheetState();
}

class _HomeCardSheetState extends ConsumerState<HomeCardSheet> {
  late HomeCardPrefs _draft = ref.read(homeCardPrefsProvider);

  /// The small-figure slot a tap on a figure fills.
  int _slot = 0;

  /// The figures and rows: folded until asked for, so the sheet opens on what
  /// most people change (style and colour).
  bool _more = false;

  /// Anyone can try the card on their own figures; keeping it is PRO. A free
  /// draft is remembered, ready for when the account has PRO.
  void _save() {
    ref.read(homeCardPrefsProvider.notifier).set(_draft);
    if (!PlanLimits.allow(context, Feature.luxuryHome)) return;
    Navigator.of(context).pop();
  }

  /// Puts [f] in the chosen slot; if it is in another slot already, the two
  /// swap, so a figure is never on the card twice.
  void _place(HomeFigure f) {
    final int slot = _slot.clamp(0, _draft.slots - 1);
    final List<HomeFigure> figs = <HomeFigure>[..._draft.figures];
    final int at = figs.indexOf(f);
    final HomeFigure old = figs[slot];
    figs[slot] = f;
    if (at >= 0 && at != slot) figs[at] = old;
    setState(() {
      _draft = _draft.copyWith(figures: figs);
      _slot = (slot + 1) % _draft.slots;
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;

    String styleName(HomeCardStyle s) => switch (s) {
          HomeCardStyle.premium => l.homeStylePremium,
          HomeCardStyle.ring => l.homeStyleRing,
          HomeCardStyle.tiles => l.homeStyleTiles,
        };
    IconData styleIcon(HomeCardStyle s) => switch (s) {
          HomeCardStyle.premium => Icons.credit_card_rounded,
          HomeCardStyle.ring => Icons.donut_large_rounded,
          HomeCardStyle.tiles => Icons.grid_view_rounded,
        };
    String colorName(HomeCardColor x) => switch (x) {
          HomeCardColor.theme => l.homeColorTheme,
          HomeCardColor.midnight => l.homeColorMidnight,
          HomeCardColor.forest => l.homeColorForest,
          HomeCardColor.emerald => l.homeColorEmerald,
          HomeCardColor.amethyst => l.homeColorAmethyst,
          HomeCardColor.gold => l.homeColorGold,
          HomeCardColor.burgundy => l.homeColorBurgundy,
        };
    String rowName(HomeRow r) => switch (r) {
          HomeRow.goals => l.sectionGoals,
          HomeRow.due => l.upcomingTitle,
        };
    IconData rowIcon(HomeRow r) => switch (r) {
          HomeRow.goals => Icons.flag_outlined,
          HomeRow.due => Icons.event_repeat_outlined,
        };
    String headName(HomeHead h) => switch (h) {
          HomeHead.safeToday => l.budgetDailyTitle,
          HomeHead.balance => l.dashBalance,
          HomeHead.net => l.dashNetMonth,
          HomeHead.budgetLeft => l.dashBudgetLeft,
        };
    String headDesc(HomeHead h) => switch (h) {
          HomeHead.safeToday => l.homeHeadSafeDesc,
          HomeHead.balance => l.homeHeadBalanceDesc,
          HomeHead.net => l.homeHeadNetDesc,
          HomeHead.budgetLeft => l.homeHeadBudgetLeftDesc,
        };
    String figName(HomeFigure f) => switch (f) {
          HomeFigure.income => l.kpiTotalIncome,
          HomeFigure.expense => l.kpiTotalExpenses,
          HomeFigure.net => l.dashDifference,
          HomeFigure.savingsRate => l.kpiSavingsRate,
          HomeFigure.spentToday => l.homeFigSpentToday,
          HomeFigure.dailyAverage => l.homeFigDailyAverage,
          HomeFigure.topCategory => l.homeFigTopCategory,
          HomeFigure.goals => l.sectionGoals,
          HomeFigure.balance => l.dashBalance,
          HomeFigure.budgetLeft => l.dashBudgetLeft,
        };
    String figDesc(HomeFigure f) => switch (f) {
          HomeFigure.income => l.homeFigIncomeDesc,
          HomeFigure.expense => l.homeFigExpenseDesc,
          HomeFigure.net => l.homeFigNetDesc,
          HomeFigure.savingsRate => l.homeFigSavingsDesc,
          HomeFigure.spentToday => l.homeFigSpentTodayDesc,
          HomeFigure.dailyAverage => l.homeFigDailyAverageDesc,
          HomeFigure.topCategory => l.homeFigTopCategoryDesc,
          HomeFigure.goals => l.homeFigGoalsDesc,
          HomeFigure.balance => l.homeFigBalanceDesc,
          HomeFigure.budgetLeft => l.homeFigBudgetLeftDesc,
        };
    Widget section(String title) => Padding(
          padding: const EdgeInsets.only(top: DsSpacing.lg, bottom: 8),
          child: Text(title,
              style: t.labelLarge?.copyWith(
                  color: c.textMuted, fontWeight: FontWeight.w700)),
        );

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.88,
        child: Column(
          children: <Widget>[
            Text(l.homeCustomize,
                style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: DsSpacing.md),
            Expanded(
              child: ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: DsSpacing.lg),
                children: <Widget>[
                  // The card as it will look.
                  IgnorePointer(
                    child: HomeMonthCard(
                        scope: widget.scope,
                        summary: widget.summary,
                        preview: _draft),
                  ),
                  section(l.homeStyle),
                  Row(
                    children: <Widget>[
                      for (final HomeCardStyle s in HomeCardStyle.values)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: _Choice(
                              icon: styleIcon(s),
                              label: styleName(s),
                              selected: _draft.style == s,
                              onTap: () => setState(
                                  () => _draft = _draft.copyWith(style: s)),
                            ),
                          ),
                        ),
                    ],
                  ),
                  // Every style takes the colour.
                  ...<Widget>[
                    section(l.homeColor),
                    // All in one row, whatever the phone's width.
                    Row(
                      children: <Widget>[
                        for (final HomeCardColor x in HomeCardColor.values)
                          Expanded(
                              child: Center(
                                  child: Tooltip(
                            message: colorName(x),
                            child: Semantics(
                              button: true,
                              selected: _draft.color == x,
                              label: colorName(x),
                              child: InkResponse(
                                onTap: () => setState(() =>
                                    _draft = _draft.copyWith(color: x)),
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: () {
                                      final HomeCardPalette p =
                                          HomeCardPalette.of(x, c.brand);
                                      return LinearGradient(
                                        begin: Alignment.topRight,
                                        end: Alignment.bottomLeft,
                                        colors: <Color>[
                                          Color.lerp(
                                              p.top, p.glow, p.sheen * 2.2)!,
                                          p.mid,
                                        ],
                                      );
                                    }(),
                                    border: Border.all(
                                        color: _draft.color == x
                                            ? c.brand
                                            : c.border,
                                        width: _draft.color == x ? 3 : 1),
                                  ),
                                  child: _draft.color == x
                                      ? const Icon(Icons.check_rounded,
                                          size: 18, color: Colors.white)
                                      : null,
                                ),
                              ),
                            ),
                          ))),
                      ],
                    ),
                  ],
                  const SizedBox(height: DsSpacing.md),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _more = !_more),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: <Widget>[
                          Icon(Icons.tune_rounded, size: 20, color: c.brand),
                          const SizedBox(width: DsSpacing.sm),
                          Expanded(
                            child: Text(l.homeMoreOptions,
                                style: t.titleSmall?.copyWith(
                                    color: c.brand,
                                    fontWeight: FontWeight.w700)),
                          ),
                          Icon(
                              _more
                                  ? Icons.expand_less_rounded
                                  : Icons.expand_more_rounded,
                              color: c.brand),
                        ],
                      ),
                    ),
                  ),
                  if (_more) ...<Widget>[
                  // The big figure: one of four, the recommended one marked.
                  section(l.homeHead),
                  for (final HomeHead h in HomeHead.values)
                    _Option(
                      title: headName(h),
                      subtitle: headDesc(h),
                      badge: h == HomeHead.safeToday ? l.homeRecommended : null,
                      selected: _draft.head == h,
                      onTap: () => setState(() {
                        _draft = _draft.copyWith(head: h);
                      }),
                    ),
                  // The small figures: the slots, then the essentials and the
                  // extras to fill them.
                  section(l.homeFigures),
                  Text(l.homeFiguresHint,
                      style: t.bodySmall?.copyWith(color: c.textMuted)),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      for (int i = 0; i < _draft.slots; i++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(end: 6),
                            child: _SlotBox(
                              number: i + 1,
                              label: figName(_draft.figures[i]),
                              selected: _slot.clamp(0, _draft.slots - 1) == i,
                              onTap: () => setState(() => _slot = i),
                            ),
                          ),
                        ),
                    ],
                  ),
                  for (final bool essential in const <bool>[true, false]) ...<Widget>[
                    Padding(
                      padding: const EdgeInsets.only(top: DsSpacing.md, bottom: 4),
                      child: Text(
                          essential ? l.homeEssential : l.homeExtra,
                          style: t.labelMedium?.copyWith(
                              color: c.textFaint,
                              fontWeight: FontWeight.w700)),
                    ),
                    for (final HomeFigure f in HomeFigure.values)
                      if (f.essential == essential)
                        Builder(builder: (BuildContext context) {
                          final int pos = _draft.figures
                              .take(_draft.slots)
                              .toList()
                              .indexOf(f);
                          final String? blocked = f.sameAs(_draft.head)
                              ? l.homeIsHead
                              : (f.row != null &&
                                      !_draft.hiddenRows.contains(f.row))
                                  ? l.homeInRows
                                  : null;
                          return _Option(
                            title: figName(f),
                            subtitle: blocked ?? figDesc(f),
                            number: pos >= 0 ? pos + 1 : null,
                            selected: pos >= 0,
                            enabled: blocked == null,
                            onTap: () => _place(f),
                          );
                        }),
                  ],
                  section(l.homeRows),
                  ReorderableListView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: false,
                    onReorderItem: (int from, int to) => setState(() {
                      final List<HomeRow> rows = <HomeRow>[..._draft.rows];
                      final HomeRow r = rows.removeAt(from);
                      rows.insert(to, r);
                      _draft = _draft.copyWith(rows: rows);
                    }),
                    children: <Widget>[
                      for (int i = 0; i < _draft.rows.length; i++)
                        ListTile(
                          key: ValueKey<HomeRow>(_draft.rows[i]),
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(rowIcon(_draft.rows[i]),
                              color: c.textMuted),
                          title: Text(rowName(_draft.rows[i])),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Switch(
                                value: !_draft.hiddenRows
                                    .contains(_draft.rows[i]),
                                onChanged: (bool on) => setState(() {
                                  final Set<HomeRow> h = <HomeRow>{
                                    ..._draft.hiddenRows
                                  };
                                  on
                                      ? h.remove(_draft.rows[i])
                                      : h.add(_draft.rows[i]);
                                  _draft = _draft.copyWith(hiddenRows: h);
                                }),
                              ),
                              ReorderableDragStartListener(
                                index: i,
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Icon(Icons.drag_handle_rounded,
                                      color: c.textFaint),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  ],
                  const SizedBox(height: DsSpacing.lg),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  DsSpacing.lg, DsSpacing.sm, DsSpacing.lg, DsSpacing.md),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(
                          () => _draft = HomeCardPrefs.defaults),
                      child: Text(l.homeReset),
                    ),
                  ),
                  const SizedBox(width: DsSpacing.sm),
                  Expanded(
                    child: FilledButton(
                      onPressed: _save,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Flexible(
                              child: Text(l.save,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis)),
                          // Said before the tap: keeping it is PRO.
                          if (!ref
                              .watch(featureGateProvider(Feature.luxuryHome))
                              .allowed) ...<Widget>[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text('PRO',
                                  style: t.labelSmall?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice(
      {required this.icon,
      required this.label,
      required this.selected,
      required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Material(
      color: selected ? c.brand.withValues(alpha: 0.10) : c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
            color: selected ? c.brand : c.border, width: selected ? 1.5 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Column(
            children: <Widget>[
              Icon(icon, color: selected ? c.brand : c.textMuted),
              const SizedBox(height: 6),
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: selected ? c.brand : c.textPrimary,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}


/// One choice: a title, one line saying what it is, and its state.
class _Option extends StatelessWidget {
  const _Option({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.badge,
    this.number,
    this.enabled = true,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;
  final int? number;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(title,
                              style: t.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: c.textPrimary)),
                        ),
                        if (badge != null) ...<Widget>[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 1),
                            decoration: BoxDecoration(
                              color: c.brand.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(badge!,
                                style: t.labelSmall?.copyWith(
                                    color: c.brand,
                                    fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ],
                    ),
                    Text(subtitle,
                        style: t.bodySmall?.copyWith(color: c.textMuted)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? c.brand : Colors.transparent,
                  border: Border.all(
                      color: selected ? c.brand : c.border, width: 1.5),
                ),
                child: selected
                    ? (number != null
                        ? Text('$number',
                            style: t.labelSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800))
                        : const Icon(Icons.check_rounded,
                            size: 15, color: Colors.white))
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One small-figure slot: its number and the figure in it.
class _SlotBox extends StatelessWidget {
  const _SlotBox(
      {required this.number,
      required this.label,
      required this.selected,
      required this.onTap});
  final int number;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return Material(
      color: selected ? c.brand.withValues(alpha: 0.10) : c.surfaceMuted,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
            color: selected ? c.brand : Colors.transparent, width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          child: Column(
            children: <Widget>[
              Text('$number',
                  style: t.labelSmall?.copyWith(
                      color: selected ? c.brand : c.textFaint,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: t.labelSmall?.copyWith(
                      color: c.textPrimary, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

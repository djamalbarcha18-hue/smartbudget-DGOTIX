import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/dashboard/application/dashboard_controller.dart';
import 'package:smartbudget/features/dashboard/application/home_card_prefs.dart';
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
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => HomeCardSheet(scope: scope, summary: summary),
      );

  @override
  ConsumerState<HomeCardSheet> createState() => _HomeCardSheetState();
}

class _HomeCardSheetState extends ConsumerState<HomeCardSheet> {
  late HomeCardPrefs _draft = ref.read(homeCardPrefsProvider);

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
          HomeCardColor.emerald => l.homeColorEmerald,
          HomeCardColor.amethyst => l.homeColorAmethyst,
          HomeCardColor.gold => l.homeColorGold,
          HomeCardColor.burgundy => l.homeColorBurgundy,
        };
    String rowName(HomeRow r) => switch (r) {
          HomeRow.health => l.sectionFinancialHealth,
          HomeRow.goals => l.sectionGoals,
          HomeRow.due => l.upcomingTitle,
        };
    IconData rowIcon(HomeRow r) => switch (r) {
          HomeRow.health => Icons.monitor_heart_outlined,
          HomeRow.goals => Icons.flag_outlined,
          HomeRow.due => Icons.event_repeat_outlined,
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
                  if (_draft.style == HomeCardStyle.premium) ...<Widget>[
                    section(l.homeColor),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: <Widget>[
                        for (final HomeCardColor x in HomeCardColor.values)
                          Tooltip(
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
                                    color: x.base ??
                                        Color.lerp(
                                            c.brand, Colors.black, 0.62),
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
                          ),
                      ],
                    ),
                  ],
                  section(l.homeRows),
                  ReorderableListView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: false,
                    onReorder: (int from, int to) => setState(() {
                      final List<HomeRow> rows = <HomeRow>[..._draft.rows];
                      final HomeRow r = rows.removeAt(from);
                      rows.insert(to > from ? to - 1 : to, r);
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
                      onPressed: () {
                        ref.read(homeCardPrefsProvider.notifier).set(_draft);
                        Navigator.of(context).pop();
                      },
                      child: Text(l.save),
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

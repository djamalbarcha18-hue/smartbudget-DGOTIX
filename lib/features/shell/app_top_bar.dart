import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/design_system/brand/dgotix_brand_lockup.dart';
import 'package:smartbudget/core/l10n/month_names.dart';
import 'package:smartbudget/core/money/currency.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/currency_flag.dart';
import 'package:smartbudget/design_system/components/ds_badge.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/glass_panel.dart';
import 'package:smartbudget/design_system/tokens/ds_breakpoints.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/analytics/application/alerts_controller.dart';
import 'package:smartbudget/features/app_lock/application/app_lock_controller.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/analytics/presentation/alert_presentation.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/auth/domain/auth_user.dart';
import 'package:smartbudget/features/billing/application/feature_gate_provider.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/notifications/application/notifications_controller.dart';
import 'package:smartbudget/features/notifications/domain/notification_feed.dart';
import 'package:smartbudget/features/search/app_search.dart';
import 'package:smartbudget/features/shell/brand_controls.dart';
import 'package:smartbudget/features/shell/menu_hint.dart';
import 'package:smartbudget/features/shell/user_avatar.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';

/// Top application bar: menu (mobile) + search + actions (language, theme,
/// notifications, profile). Purely presentational in P1 — no fabricated data.
/// The share of the logo's width that is the "DG" mark (the rest is "OTIX").
const double _markShare = 0.37;

/// The menu button of a phone: the logo's "DG" mark, in its colours, drawn
/// straight on the top bar, with a small chevron under it ("this opens
/// something"). For the first launches it also pulses a few times and says
/// what it is, until the menu has been opened once (see [MenuHint]); a tap
/// makes the mark bounce. Nothing moves when the system asks for less motion.
class _LogoMenuButton extends StatefulWidget {
  const _LogoMenuButton({required this.onPressed});
  final VoidCallback? onPressed;

  @override
  State<_LogoMenuButton> createState() => _LogoMenuButtonState();
}

class _LogoMenuButtonState extends State<_LogoMenuButton>
    with TickerProviderStateMixin {
  final GlobalKey<TooltipState> _tip = GlobalKey<TooltipState>();
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600));
  late final AnimationController _bounce = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 320));
  bool _hint = false;
  Timer? _tipTimer;

  @override
  void initState() {
    super.initState();
    _startHint();
  }

  Future<void> _startHint() async {
    final bool on = await MenuHint.active();
    if (!on || !mounted) return;
    setState(() => _hint = true);
    if (MediaQuery.disableAnimationsOf(context)) return;
    // Three gentle pulses, not a loop: it is a nudge, not a nag.
    _pulse.repeat(count: 3);
    _tipTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted && _hint) _tip.currentState?.ensureTooltipVisible();
    });
  }

  void _tap() {
    if (_hint) {
      setState(() => _hint = false);
      _pulse.stop();
      MenuHint.markTapped().ignore();
    }
    if (!MediaQuery.disableAnimationsOf(context)) _bounce.forward(from: 0);
    widget.onPressed?.call();
  }

  @override
  void dispose() {
    _tipTimer?.cancel();
    _pulse.dispose();
    _bounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    // Tall enough to fill most of the bar's height, like the logo block at the
    // top of the side menu on a computer.
    const double h = 30;
    final Widget mark = ClipRect(
      child: Align(
        // The logo reads left to right in every language: "DG" is its left end
        // even in an Arabic layout.
        alignment: Alignment.centerLeft,
        widthFactor: _markShare,
        child: SvgPicture.asset(
          // Painted in the theme's own accent, like the icons beside it, so
          // the mark belongs to the bar in every theme (dark, Black Gold, the
          // light Pro themes and any added later).
          BrandAssets.dgotixColored,
          colorFilter: ColorFilter.mode(c.brand, BlendMode.srcIn),
          height: h,
          width: DgotixBrandLockup.logoWidthFor(h),
          fit: BoxFit.contain,
          alignment: Alignment.centerLeft,
        ),
      ),
    );

    final Widget face = AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_pulse, _bounce]),
      builder: (BuildContext context, Widget? child) {
        // A soft ring spreading from the mark while the hint runs.
        final double p = _pulse.isAnimating ? _pulse.value : 0;
        // The bounce: a quick dip, then a small overshoot.
        final double b = _bounce.isAnimating
            ? 1 - 0.18 * math.sin(_bounce.value * math.pi) +
                0.10 * math.sin(_bounce.value * math.pi * 2) * _bounce.value
            : 1;
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: <Widget>[
            if (p > 0)
              Container(
                width: 40 + 22 * p,
                height: 40 + 22 * p,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: c.brand.withValues(alpha: 0.5 * (1 - p)),
                      width: 2),
                ),
              ),
            Transform.scale(scale: b, child: child),
          ],
        );
      },
      // The mark alone, centred in the bar on the same line as the period and
      // currency chips. The first-days pulse and bubble say it is a button.
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: <Widget>[
          Semantics(label: AppConfig.parentBrand, image: true, child: mark),
        ],
      ),
    );

    return Tooltip(
      key: _tip,
      message: _hint
          ? l.menuHint
          : MaterialLocalizations.of(context).openAppDrawerTooltip,
      showDuration: const Duration(seconds: 6),
      child: Semantics(
        button: true,
        label: MaterialLocalizations.of(context).openAppDrawerTooltip,
        child: IconButton(
          onPressed: _tap,
          // The whole height of the bar is the touch area, and the mark is
          // centred in it; no box of its own, so nothing sticks out of the
          // bar's rounded corner.
          padding: const EdgeInsets.symmetric(horizontal: 8),
          constraints: const BoxConstraints(minWidth: 52, minHeight: 56),
          icon: ExcludeSemantics(child: face),
        ),
      ),
    );
  }
}

class AppTopBar extends StatelessWidget {
  const AppTopBar({super.key, this.onOpenMenu});

  /// On small screens, opens the navigation drawer.
  final VoidCallback? onOpenMenu;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final bool isMobile = context.isMobile;

    return GlassPanel(
      borderRadius: DsRadius.brLg,
      padding: EdgeInsets.symmetric(
          horizontal: isMobile ? DsSpacing.xs : DsSpacing.md),
      child: SizedBox(
      height: 60,
      child: isMobile ? _mobile(context, c) : Row(
        children: <Widget>[
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: const _SearchField(),
              ),
            ),
          ),
          const SizedBox(width: DsSpacing.sm),
          const _MonthChip(),
          const SizedBox(width: DsSpacing.xs),
          const _YearChip(),
          const SizedBox(width: DsSpacing.xs),
          const _CurrencyChip(),
          const SizedBox(width: DsSpacing.xs),
          if (!isMobile) const LanguageToggleButton(),
          const _LockNowButton(),
          const ThemeToggleButton(),
          const _NotificationsBell(),
          const SizedBox(width: DsSpacing.xs),
          const _ProfileChip(),
        ],
      ),
      ),
    );
  }

  /// Phone layout: menu, a compact period chip, the currency, search and the
  /// always-needed actions. Light/dark is in the side menu.
  Widget _mobile(BuildContext context, DsColors c) {
    return Row(
      children: <Widget>[
        // The logo's "DG" mark IS the menu button, in the logo's own colours:
        // the brand stays in view on every page of a phone (the side menu that
        // holds the logo is hidden there) without a second control beside the
        // menu, so the period and currency chips keep their room.
        _LogoMenuButton(onPressed: onOpenMenu),
        // The period and currency chips side by side, never slid away or
        // cut: on a very narrow phone they shrink together instead.
        const Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  // Month over year in one small chip.
                  _PeriodChip(),
                  SizedBox(width: DsSpacing.xs),
                  _CurrencyChip(),
                ],
              ),
            ),
          ),
        ),
        // As compact as the bell beside them, so the chips keep their room.
        IconButtonTheme(
          data: IconButtonThemeData(
            style: IconButton.styleFrom(visualDensity: VisualDensity.compact),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              IconButton(
                onPressed: () => AppSearchDialog.show(context),
                tooltip: AppLocalizations.of(context).searchHint,
                icon: Icon(Icons.search_rounded, color: c.brand),
              ),
              // Light/dark lives in the side menu on a phone, to free the bar.
              const _LockNowButton(),
            ],
          ),
        ),
        const _NotificationsBell(),
        const _ProfileChip(),
      ],
    );
  }
}

/// The search shortcut as written on [platform]: "⌘ K" on a Mac,
/// "Ctrl K" on Windows and Linux, none on phones and tablets.
@visibleForTesting
String? searchShortcutLabel(TargetPlatform platform) => switch (platform) {
      TargetPlatform.macOS => '⌘ K',
      TargetPlatform.windows || TargetPlatform.linux => 'Ctrl K',
      _ => null,
    };

class _SearchField extends StatelessWidget {
  const _SearchField();

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    return Material(
      color: c.surfaceMuted,
      borderRadius: DsRadius.brMd,
      child: InkWell(
        onTap: () => AppSearchDialog.show(context),
        borderRadius: DsRadius.brMd,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: DsSpacing.md),
          decoration: BoxDecoration(
            borderRadius: DsRadius.brMd,
            border: Border.all(color: c.border),
          ),
          child: Row(
            children: <Widget>[
              Icon(Icons.search_rounded, size: 18, color: c.brand),
              const SizedBox(width: DsSpacing.sm),
              Expanded(
                child: Text(
                  l.searchHint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              // The keyboard shortcut, as this computer writes it; a
              // touch screen (a tablet) has no keyboard to use it with.
              if (searchShortcutLabel(defaultTargetPlatform) case final String k)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: c.bgElevated,
                    borderRadius: DsRadius.brSm,
                    border: Border.all(color: c.border),
                  ),
                  child: Text(k,
                      textDirection: TextDirection.ltr,
                      style: Theme.of(context).textTheme.labelSmall),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact pill used as the trigger for the top-bar selector menus.
class _ChipBox extends StatelessWidget {
  const _ChipBox({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: DsSpacing.sm, vertical: 6),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: DsRadius.brMd,
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: c.brand),
          const SizedBox(width: DsSpacing.xs),
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          Icon(Icons.arrow_drop_down_rounded, size: 18, color: c.textMuted),
        ],
      ),
    );
  }
}

/// Global month selector — shared with Monthly Budget via [selectedMonthProvider].
class _MonthChip extends ConsumerWidget {
  const _MonthChip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DsColors c = context.dsColors;
    final AppLang lang = appLangOf(context);
    final List<String> names = MonthNames.full(lang: lang);
    final int month = ref.watch(selectedMonthProvider);
    final int value = (month >= 1 && month <= 12) ? month : AppClock.now().month;

    return PopupMenuButton<int>(
      tooltip: names[value - 1],
      offset: const Offset(0, 48),
      color: c.bgElevated,
      onSelected: (int v) =>
          ref.read(selectedMonthProvider.notifier).state = v,
      itemBuilder: (BuildContext context) => <PopupMenuEntry<int>>[
        for (int m = 1; m <= 12; m++)
          PopupMenuItem<int>(value: m, child: Text(names[m - 1])),
      ],
      child: _ChipBox(icon: Icons.event_note_outlined, label: names[value - 1]),
    );
  }
}

/// Global year selector — shared with Dashboard / Reports / Monthly Budget via
/// [selectedYearProvider]. Lists the years with data and the next nine.
class _YearChip extends ConsumerWidget {
  const _YearChip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DsColors c = context.dsColors;
    final int year = ref.watch(selectedYearProvider);
    final List<int> years = ref.watch(selectableYearsProvider);
    final int value = year;

    return PopupMenuButton<int>(
      tooltip: '$value',
      offset: const Offset(0, 48),
      color: c.bgElevated,
      onSelected: (int v) =>
          ref.read(selectedYearProvider.notifier).state = v,
      itemBuilder: (BuildContext context) => <PopupMenuEntry<int>>[
        for (final int y in years)
          PopupMenuItem<int>(value: y, child: Text('$y')),
      ],
      child: _ChipBox(icon: Icons.calendar_today_outlined, label: '$value'),
    );
  }
}

/// Phone: the month and year in one chip ("Oct 2026"); a tap opens one
/// picker for both, so the bar fits without sliding sideways.
class _PeriodChip extends ConsumerWidget {
  const _PeriodChip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLang lang = appLangOf(context);
    final int month = ref.watch(selectedMonthProvider);
    final int year = ref.watch(selectedYearProvider);
    final int m = (month >= 1 && month <= 12) ? month : AppClock.now().month;
    return InkWell(
      borderRadius: DsRadius.brMd,
      onTap: () => showModalBottomSheet<void>(
        context: context,
        backgroundColor: context.dsColors.bgElevated,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (BuildContext ctx) => const _PeriodPicker(),
      ),
      // Small: the month, and the year under it in a smaller type; no icon
      // and no arrow, so the currency beside it keeps its room.
      child: _PeriodBox(
        month: MonthNames.full(lang: lang)[m - 1],
        year: year,
      ),
    );
  }
}

/// The phone's period chip: the month above the year, both short lines.
class _PeriodBox extends StatelessWidget {
  const _PeriodBox({required this.month, required this.year});
  final String month;
  final int year;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: DsRadius.brMd,
        border: Border.all(color: c.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(month,
              maxLines: 1,
              style: t.labelLarge?.copyWith(height: 1.15)),
          Text('$year',
              maxLines: 1,
              textDirection: TextDirection.ltr,
              style: t.labelSmall?.copyWith(color: c.textMuted, height: 1.1)),
        ],
      ),
    );
  }
}

/// The year (with arrows) above the twelve months; picking a month sets
/// both and closes.
class _PeriodPicker extends ConsumerStatefulWidget {
  const _PeriodPicker();

  @override
  ConsumerState<_PeriodPicker> createState() => _PeriodPickerState();
}

class _PeriodPickerState extends ConsumerState<_PeriodPicker> {
  // The same years as the year chip.
  late final List<int> _years = ref.read(selectableYearsProvider);
  late int _year = ref.read(selectedYearProvider);

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final List<String> names = MonthNames.full(lang: appLangOf(context));
    final int month = ref.watch(selectedMonthProvider);
    final bool shown = _year == ref.watch(selectedYearProvider);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(DsSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                IconButton(
                  tooltip: MaterialLocalizations.of(context).previousPageTooltip,
                  onPressed:
                      _year > _years.first ? () => setState(() => _year--) : null,
                  // Backwards: left in left-to-right languages, right in
                  // Arabic (drawn as chosen, never flipped again).
                  icon: Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.chevron_right_rounded
                          : Icons.chevron_left_rounded,
                      textDirection: TextDirection.ltr),
                ),
                SizedBox(
                  width: 96,
                  child: Text('$_year',
                      textAlign: TextAlign.center, style: t.titleLarge),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).nextPageTooltip,
                  onPressed: _year < _years.last
                      ? () => setState(() => _year++)
                      : null,
                  icon: Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                      textDirection: TextDirection.ltr),
                ),
              ],
            ),
            const SizedBox(height: DsSpacing.md),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              mainAxisSpacing: DsSpacing.sm,
              crossAxisSpacing: DsSpacing.sm,
              childAspectRatio: 2.6,
              children: <Widget>[
                for (int m = 1; m <= 12; m++)
                  _MonthCell(
                    label: names[m - 1],
                    selected: shown && m == month,
                    onTap: () {
                      ref.read(selectedYearProvider.notifier).state = _year;
                      ref.read(selectedMonthProvider.notifier).state = m;
                      Navigator.of(context).pop();
                    },
                    colors: c,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthCell extends StatelessWidget {
  const _MonthCell({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.colors,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final DsColors colors;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? colors.brand : colors.surfaceMuted,
      borderRadius: DsRadius.brMd,
      child: InkWell(
        borderRadius: DsRadius.brMd,
        onTap: onTap,
        child: Center(
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: selected ? colors.onBrand : null,
                fontWeight: selected ? FontWeight.w700 : null),
          ),
        ),
      ),
    );
  }
}

/// Shows the template (base) currency — flag + code. Display only: changing
/// it hides records kept in the old currency from totals, so the switch lives
/// in Settings (with a confirmation); tapping here opens Settings.
class _CurrencyChip extends ConsumerWidget {
  const _CurrencyChip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final String code = ref.watch(baseCurrencyProvider);
    final Currency cur = Currencies.byCode(code);

    return Tooltip(
      message: l.baseCurrencyChipTip(cur.code),
      child: InkWell(
        borderRadius: DsRadius.brMd,
        onTap: () => context.go('/settings'),
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: DsSpacing.sm, vertical: 6),
          decoration: BoxDecoration(
            color: c.surfaceMuted,
            borderRadius: DsRadius.brMd,
            border: Border.all(color: c.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CurrencyFlag(cur, width: 18),
              const SizedBox(width: DsSpacing.xs),
              Text(cur.code, style: Theme.of(context).textTheme.labelLarge),
            ],
          ),
        ),
      ),
    );
  }
}

/// Locks the app right away (shown only when a PIN is set).
class _LockNowButton extends ConsumerWidget {
  const _LockNowButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool enabled =
        ref.watch(appLockProvider.select((AppLockState s) => s.config.enabled));
    if (!enabled) return const SizedBox.shrink();
    return IconButton(
      tooltip: AppLocalizations.of(context).lockNow,
      icon: Icon(Icons.lock_outline_rounded, color: context.dsColors.brand),
      onPressed: () => ref.read(appLockProvider.notifier).lock(),
    );
  }
}

/// Notifications bell: the count of NEW notifications, opening a
/// smoothly-animated panel (fade + scale from the bell corner). Opening the
/// panel marks what it shows as seen; new ones arrive as the data, the date or
/// the month changes. Data-backed via [notificationsProvider].
class _NotificationsBell extends ConsumerStatefulWidget {
  const _NotificationsBell();

  @override
  ConsumerState<_NotificationsBell> createState() => _NotificationsBellState();
}

class _NotificationsBellState extends ConsumerState<_NotificationsBell>
    with SingleTickerProviderStateMixin {
  final LayerLink _link = LayerLink();
  late final AnimationController _anim = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 190));
  OverlayEntry? _entry;

  /// What was unread when the panel opened, so those rows stay marked "new"
  /// while the user reads them.
  Set<String> _newIds = const <String>{};

  @override
  void dispose() {
    _entry?.remove();
    _entry = null;
    _anim.dispose();
    super.dispose();
  }

  void _toggle() => _entry == null ? _open() : _close();

  void _markAllSeen() {
    ref.read(seenNotificationsProvider.notifier).markSeen(
        ref.read(notificationsProvider).map((FeedItem f) => f.id));
  }

  void _open() {
    _newIds = ref.read(unreadNotificationsProvider);
    _markAllSeen();
    _entry = OverlayEntry(builder: (_) => _overlay());
    Overlay.of(context).insert(_entry!);
    _anim.forward();
    setState(() {});
  }

  Future<void> _close() async {
    if (_entry == null) return;
    try {
      await _anim.reverse();
    } catch (_) {
      // Controller may be disposed mid-animation; ignore.
    }
    _entry?.remove();
    _entry = null;
    if (mounted) {
      // Anything that arrived while the panel was open has been seen too.
      _markAllSeen();
      setState(() {});
    }
  }

  Future<void> _openDetail(AppAlert alert) async {
    await _close();
    if (mounted) await _AlertDetailDialog.show(context, alert, _goToAlert);
  }

  /// One-press navigation straight from a panel row: close the panel, then go.
  Future<void> _goDirect(AppAlert alert) async {
    await _close();
    if (mounted) _goToAlert(alert);
  }

  Future<void> _goPlans() async {
    await _close();
    if (mounted) context.go('/plans');
  }

  void _goToAlert(AppAlert alert) {
    // Set a highlight target the destination page picks up, then navigate.
    ref.read(alertFocusProvider.notifier).state =
        AlertFocus(route: alert.route, key: alert.focusKey);
    context.go(alert.route);
    Future<void>.delayed(const Duration(seconds: 4), () {
      if (mounted) ref.read(alertFocusProvider.notifier).state = null;
    });
  }

  Widget _overlay() {
    // Anchor to the side the bell sits on, so the panel opens INTO the screen
    // (in RTL the bell is near the left edge, in LTR near the right).
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final CurvedAnimation curved =
        CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic);
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _close,
            child: const SizedBox.shrink(),
          ),
        ),
        CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          targetAnchor: rtl ? Alignment.bottomLeft : Alignment.bottomRight,
          followerAnchor: rtl ? Alignment.topLeft : Alignment.topRight,
          offset: const Offset(0, 8),
          child: FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
              alignment: rtl ? Alignment.topLeft : Alignment.topRight,
              child: _NotificationsPanel(
                  newIds: _newIds,
                  onOpen: _openDetail,
                  onGo: _goDirect,
                  onPlans: _goPlans),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final int count = ref.watch(unreadNotificationsProvider).length;

    return CompositedTransformTarget(
      link: _link,
      child: Tooltip(
        message: l.alertsSection,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggle,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Icon(Icons.notifications_none_rounded, color: c.brand),
                if (count > 0)
                  PositionedDirectional(
                    end: -4,
                    top: -4,
                    child: _CountBadge(count: count, color: c.expense),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The animated notifications panel content (kept live via a Consumer).
class _NotificationsPanel extends ConsumerWidget {
  const _NotificationsPanel({
    required this.newIds,
    required this.onOpen,
    required this.onGo,
    required this.onPlans,
  });
  final Set<String> newIds;
  final VoidCallback onPlans;
  final void Function(AppAlert alert) onOpen;
  final void Function(AppAlert alert) onGo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final TextTheme t = Theme.of(context).textTheme;
    final List<FeedItem> items = ref.watch(notificationsProvider);
    // New ones first, then the rest (each group keeps its urgency order).
    final List<FeedItem> shown = <FeedItem>[
      ...items.where((FeedItem f) => newIds.contains(f.id)),
      ...items.where((FeedItem f) => !newIds.contains(f.id)),
    ].take(8).toList();
    final bool smartLocked =
        !ref.watch(featureGateProvider(Feature.smartAlerts)).allowed;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: math.min(340.0, MediaQuery.sizeOf(context).width - 24),
        constraints: const BoxConstraints(maxHeight: 440),
        decoration: BoxDecoration(
          color: c.bgElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.border),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.18),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  DsSpacing.lg, DsSpacing.md, DsSpacing.md, DsSpacing.md),
              child: Row(
                children: <Widget>[
                  Icon(Icons.notifications_active_outlined,
                      size: 18, color: c.brand),
                  const SizedBox(width: DsSpacing.sm),
                  Expanded(child: Text(l.alertsSection, style: t.titleSmall)),
                  if (shown.isNotEmpty)
                    _CountBadge(count: items.length, color: c.expense),
                ],
              ),
            ),
            Divider(height: 1, color: c.border),
            if (shown.isEmpty)
              Padding(
                padding: const EdgeInsets.all(DsSpacing.xl),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.check_circle_outline_rounded,
                        size: 18, color: c.income),
                    const SizedBox(width: DsSpacing.sm),
                    Expanded(
                      child: Text(l.alertsAllClear,
                          style: t.bodySmall?.copyWith(color: c.textMuted)),
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(DsSpacing.sm),
                  itemCount: shown.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 2),
                  itemBuilder: (BuildContext ctx, int i) => _PanelAlertRow(
                    alert: shown[i].alert,
                    isNew: newIds.contains(shown[i].id),
                    onTap: () => onOpen(shown[i].alert),
                    onGo: () => onGo(shown[i].alert),
                  ),
                ),
              ),
            if (smartLocked) ...<Widget>[
              Divider(height: 1, color: c.border),
              InkWell(
                onTap: onPlans,
                child: Padding(
                  padding: const EdgeInsets.all(DsSpacing.md),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(Icons.auto_awesome_outlined,
                          size: 18, color: c.brand),
                      const SizedBox(width: DsSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(l.smartAlertsTitle,
                                style: t.labelLarge
                                    ?.copyWith(color: c.textPrimary)),
                            const SizedBox(height: 2),
                            Text(l.smartAlertsLocked,
                                style: t.bodySmall
                                    ?.copyWith(color: c.textMuted)),
                            const SizedBox(height: 4),
                            Text(l.smartAlertsSeePlans,
                                style: t.labelMedium?.copyWith(
                                    color: c.brand,
                                    fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PanelAlertRow extends StatelessWidget {
  const _PanelAlertRow({
    required this.alert,
    required this.isNew,
    required this.onTap,
    required this.onGo,
  });
  final AppAlert alert;

  /// Unread when the panel opened: tinted, with a "New" tag.
  final bool isNew;

  /// Tapping the row body opens the large detail view.
  final VoidCallback onTap;

  /// Pressing the trailing action navigates straight to the alert's page.
  final VoidCallback onGo;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AlertView v = describeAlert(context, alert);
    return Ink(
      decoration: BoxDecoration(
        color: isNew ? c.brand.withValues(alpha: 0.07) : null,
        borderRadius: DsRadius.brMd,
      ),
      child: InkWell(
      onTap: onTap,
      borderRadius: DsRadius.brMd,
      child: Padding(
        padding: const EdgeInsets.all(DsSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(top: 5),
              decoration: BoxDecoration(color: v.color, shape: BoxShape.circle),
            ),
            const SizedBox(width: DsSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(v.title,
                            style: t.labelLarge?.copyWith(
                                color: c.textPrimary,
                                fontWeight:
                                    isNew ? FontWeight.w700 : null)),
                      ),
                      if (isNew) ...<Widget>[
                        const SizedBox(width: 6),
                        DsBadge(
                            label: AppLocalizations.of(context)
                                .notificationsNew,
                            tone: DsBadgeTone.brand),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(v.description,
                      style: t.bodySmall?.copyWith(color: c.textMuted),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            const SizedBox(width: DsSpacing.xs),
            // One-press navigation to the alert's own page.
            Tooltip(
              message: v.actionLabel,
              child: InkWell(
                onTap: onGo,
                borderRadius: BorderRadius.circular(999),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(Icons.arrow_forward_rounded,
                      size: 16, color: c.brand),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

/// A large, centered detail view for a single alert, shown when a notification
/// is tapped.
class _AlertDetailDialog extends StatelessWidget {
  const _AlertDetailDialog({required this.alert, required this.onGo});
  final AppAlert alert;
  final void Function(AppAlert alert) onGo;

  static Future<void> show(
    BuildContext context,
    AppAlert alert,
    void Function(AppAlert alert) onGo,
  ) =>
      showDialog<void>(
        context: context,
        builder: (_) => _AlertDetailDialog(alert: alert, onGo: onGo),
      );

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AlertView v = describeAlert(context, alert);

    return Dialog(
      backgroundColor: c.bgElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: c.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(DsSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: v.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: v.color.withValues(alpha: 0.30)),
                    ),
                    child: Icon(v.icon, color: v.color, size: 24),
                  ),
                  const SizedBox(width: DsSpacing.md),
                  Expanded(child: Text(v.title, style: t.titleLarge)),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: c.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: DsSpacing.lg),
              Text(
                v.description,
                style: t.bodyLarge?.copyWith(color: c.textPrimary, height: 1.55),
              ),
              const SizedBox(height: DsSpacing.xl),
              DsButton(
                label: v.actionLabel,
                icon: Icons.arrow_forward_rounded,
                expand: true,
                onPressed: () {
                  Navigator.of(context).pop();
                  onGo(alert);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count, required this.color});
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
      padding: EdgeInsets.symmetric(horizontal: count > 9 ? 4 : 0),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        count > 9 ? '9+' : '$count',
        style: const TextStyle(
            color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _ProfileChip extends ConsumerWidget {
  const _ProfileChip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final AuthUser? user = ref.watch(authControllerProvider).user;
    final String? name = user?.name;

    return PopupMenuButton<String>(
      tooltip: name ?? '',
      offset: const Offset(0, 48),
      color: c.bgElevated,
      onSelected: (String value) {
        if (value == 'signout') {
          ref.read(authControllerProvider.notifier).signOut();
        }
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        if (name != null)
          PopupMenuItem<String>(
            enabled: false,
            child: Text(name, style: Theme.of(context).textTheme.titleSmall),
          ),
        PopupMenuItem<String>(
          value: 'signout',
          child: Row(
            children: <Widget>[
              Icon(Icons.logout_rounded, size: 18, color: c.textMuted),
              const SizedBox(width: DsSpacing.sm),
              Text(l.authSignOut),
            ],
          ),
        ),
      ],
      child: UserAvatar(name: name, imageUrl: user?.avatarUrl),
    );
  }
}

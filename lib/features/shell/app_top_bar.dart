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
import 'package:smartbudget/design_system/components/glass_panel.dart';
import 'package:smartbudget/design_system/components/press_scale.dart';
import 'package:smartbudget/design_system/motion/ds_active.dart';
import 'package:smartbudget/design_system/motion/ds_motion.dart';
import 'package:smartbudget/design_system/theme/light_card_theme.dart';
import 'package:smartbudget/design_system/tokens/ds_breakpoints.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/app_lock/application/app_lock_controller.dart';
import 'package:smartbudget/features/notifications/presentation/notification_center.dart';
import 'package:smartbudget/features/search/app_search.dart';
import 'package:smartbudget/features/shell/account_menu.dart';
import 'package:smartbudget/features/shell/brand_controls.dart';
import 'package:smartbudget/features/shell/menu_hint.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/features/smart_guide/domain/smart_guide.dart';
import 'package:smartbudget/features/smart_guide/presentation/smart_guide_target.dart';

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
          // Always the logo's own blue: the brand mark keeps its original
          // color in every theme (themes color the icons, not the logo).
          BrandAssets.dgotixColored,
          colorFilter:
              const ColorFilter.mode(BrandAssets.logoBlue, BlendMode.srcIn),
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
          padding: const EdgeInsets.symmetric(horizontal: _phoneInset),
          constraints: const BoxConstraints(minWidth: 44, minHeight: 56),
          icon: ExcludeSemantics(child: face),
        ),
      ),
    );
  }
}

class AppTopBar extends StatelessWidget {
  const AppTopBar({super.key, this.onOpenMenu, this.compact = false});

  /// On small screens, opens the navigation drawer.
  final VoidCallback? onOpenMenu;

  /// Phones only: while the page scrolls down the bar slims to a quieter,
  /// smaller version of itself (same items, same order), and grows back as
  /// soon as the page scrolls up. Never hidden: the bar stays at hand.
  final bool compact;

  /// Full and slim heights of the phone bar, and how small its items get.
  static const double _fullHeight = 60;
  static const double _slimHeight = 48;
  static const double _slimScale = 0.84;

  // Emerald Night draws the bar white, like its cards (see LightCardTheme).
  @override
  Widget build(BuildContext context) =>
      LightCardTheme(child: Builder(builder: _bar));

  Widget _bar(BuildContext context) {
    final DsColors c = context.dsColors;
    final bool isMobile = context.isMobile;

    if (isMobile) {
      final bool slim = compact;
      final Duration d =
          DsMotion.reduced(context) ? Duration.zero : DsMotion.panel;
      return GlassPanel(
        borderRadius: DsRadius.brLg,
        padding: const EdgeInsets.symmetric(horizontal: DsSpacing.xs),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: slim ? 1 : 0),
          duration: d,
          curve: DsMotion.ease,
          // The row is laid out at full size and drawn smaller, so every
          // item keeps its place and the gaps stay equal while it slims.
          child: _mobile(context, c),
          builder: (BuildContext context, double t, Widget? row) {
            final double h =
                _fullHeight + (_slimHeight - _fullHeight) * t;
            final double s = 1 + (_slimScale - 1) * t;
            return SizedBox(
              height: h,
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) {
                  return ClipRect(
                    child: OverflowBox(
                      minWidth: box.maxWidth / s,
                      maxWidth: box.maxWidth / s,
                      minHeight: h / s,
                      maxHeight: h / s,
                      child: Transform.scale(scale: s, child: row),
                    ),
                  );
                },
              ),
            );
          },
        ),
      );
    }

    return GlassPanel(
      borderRadius: DsRadius.brLg,
      padding: EdgeInsets.symmetric(
          horizontal: isMobile ? DsSpacing.xs : DsSpacing.md),
      child: SizedBox(
      height: _fullHeight,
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
          const SmartGuideTarget(
            anchor: GuideAnchor.currencyChip,
            child: _CurrencyChip(),
          ),
          const SizedBox(width: DsSpacing.xs),
          if (!isMobile) const LanguageToggleButton(),
          const _LockNowButton(),
          const ThemeToggleButton(),
          const NotificationsBell(inset: _phoneInset),
          const SizedBox(width: DsSpacing.xs),
          const SmartGuideTarget(
            anchor: GuideAnchor.accountMenu,
            child: AccountMenuButton(),
          ),
        ],
      ),
      ),
    );
  }

  /// Phone layout: menu, period, currency, search, (lock), notifications and
  /// profile, spread with equal gaps across the bar. Every item carries the
  /// same small inset around what is drawn ([_phoneInset]), so the gaps you
  /// see between them are equal too. Light/dark lives in the side menu.
  Widget _mobile(BuildContext context, DsColors c) {
    return Consumer(
      builder: (BuildContext context, WidgetRef ref, Widget? _) {
        final bool lock = ref.watch(
            appLockProvider.select((AppLockState s) => s.config.enabled));
        const EdgeInsets inset =
            EdgeInsets.symmetric(horizontal: _phoneInset);
        return IconButtonTheme(
          // Icon buttons hold their glyph with the same inset as the chips.
          data: IconButtonThemeData(
            style: IconButton.styleFrom(
              padding: const EdgeInsets.all(_phoneInset),
              minimumSize: const Size(24 + 2 * _phoneInset, 40),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              // The logo's "DG" mark IS the menu button: the brand stays in
              // view on every page of a phone.
              SmartGuideTarget(
                anchor: GuideAnchor.navMenu,
                child: _LogoMenuButton(onPressed: onOpenMenu),
              ),
              // Same size as ever; only on a very narrow phone does it
              // shrink, so the currency beside it is never cut.
              const Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(padding: inset, child: _PeriodChip()),
                ),
              ),
              const SmartGuideTarget(
                anchor: GuideAnchor.currencyChip,
                child: Padding(padding: inset, child: _CurrencyChip()),
              ),
              const _SearchButton(),
              // Only when a PIN is set; otherwise no empty slot in the row.
              if (lock) const _LockNowButton(),
              const NotificationsBell(inset: _phoneInset),
              const SmartGuideTarget(
                anchor: GuideAnchor.accountMenu,
                child: Padding(padding: inset, child: AccountMenuButton()),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Holds whether a top-bar menu is open, so its button can keep the soft
/// glow until the menu closes.
class _MenuGlow extends StatefulWidget {
  const _MenuGlow({required this.builder});
  final Widget Function(bool open, ValueChanged<bool> set) builder;

  @override
  State<_MenuGlow> createState() => _MenuGlowState();
}

class _MenuGlowState extends State<_MenuGlow> {
  bool _open = false;

  void _set(bool open) {
    if (mounted && _open != open) setState(() => _open = open);
  }

  @override
  Widget build(BuildContext context) => widget.builder(_open, _set);
}

/// The phone's search button. The search grows out of it, and the button
/// keeps the soft glow while the search is open.
class _SearchButton extends StatefulWidget {
  const _SearchButton();

  @override
  State<_SearchButton> createState() => _SearchButtonState();
}

class _SearchButtonState extends State<_SearchButton> {
  bool _open = false;

  Future<void> _search(BuildContext from) async {
    setState(() => _open = true);
    await AppSearchDialog.show(context, from: from);
    if (mounted) setState(() => _open = false);
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
      child: DsActiveRing(
        active: _open,
        child: Builder(
          builder: (BuildContext b) => IconButton(
            onPressed: () => _search(b),
            tooltip: AppLocalizations.of(context).searchHint,
            icon: Icon(Icons.search_rounded, color: context.dsColors.brand),
          ),
        ),
      ),
    );
  }
}

/// The room around each item of the phone's top bar, inside its own box.
const double _phoneInset = 6;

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
        onTap: () => AppSearchDialog.show(context, from: context),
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
///
/// Drawn with [Ink] (same look as a plain box) so the tap ripple of the
/// [InkWell] around it shows on top of the fill instead of hidden under it;
/// the caller puts a see-through [Material] above that [InkWell].
class _ChipBox extends StatelessWidget {
  const _ChipBox({required this.icon, required this.label, this.order});
  final IconData icon;
  final String label;

  /// When set, a change of the label slides in from the side it moves
  /// towards (later = forward); see [_SlidingLabel].
  final int? order;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextStyle? style = Theme.of(context).textTheme.labelLarge;
    return Ink(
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
          if (order case final int o)
            _SlidingLabel(text: label, order: o, style: style)
          else
            Text(label, style: style),
          Icon(Icons.arrow_drop_down_rounded, size: 18, color: c.textMuted),
        ],
      ),
    );
  }
}

/// A label that slides to its new value: a later period comes in from the
/// end of the reading direction (from the right in English, from the left in
/// Arabic), an earlier one from the start; the old value fades out. Only the
/// text moves; a language change just swaps the words.
class _SlidingLabel extends StatefulWidget {
  const _SlidingLabel({required this.text, required this.order, this.style});
  final String text;
  final int order;
  final TextStyle? style;

  @override
  State<_SlidingLabel> createState() => _SlidingLabelState();
}

class _SlidingLabelState extends State<_SlidingLabel> {
  bool _forward = true;

  @override
  void didUpdateWidget(_SlidingLabel old) {
    super.didUpdateWidget(old);
    if (old.order != widget.order) _forward = widget.order > old.order;
  }

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final double dx = (_forward ? 0.6 : -0.6) * (rtl ? -1 : 1);
    final Key current = ValueKey<int>(widget.order);
    return ClipRect(
      child: AnimatedSwitcher(
        duration: still ? Duration.zero : const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (Widget child, Animation<double> a) {
          if (child.key != current) {
            return FadeTransition(opacity: a, child: child);
          }
          return FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween<Offset>(begin: Offset(dx, 0), end: Offset.zero)
                  .animate(a),
              child: child,
            ),
          );
        },
        child: Text(widget.text, key: current, maxLines: 1, style: widget.style),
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

    // The chip keeps the soft glow while its menu is open.
    return _MenuGlow(
      builder: (bool open, ValueChanged<bool> set) => Material(
      type: MaterialType.transparency,
      child: PopupMenuButton<int>(
      onOpened: () => set(true),
      onCanceled: () => set(false),
      tooltip: names[value - 1],
      borderRadius: DsRadius.brMd,
      offset: const Offset(0, 48),
      color: c.bgElevated,
      onSelected: (int v) {
        set(false);
        ref.read(selectedMonthProvider.notifier).state = v;
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<int>>[
        for (int m = 1; m <= 12; m++)
          PopupMenuItem<int>(value: m, child: Text(names[m - 1])),
      ],
      child: DsActiveRing(
        active: open,
        radius: DsRadius.brMd,
        child: _ChipBox(
          icon: Icons.event_note_outlined,
          label: names[value - 1],
          order: value),
        ),
      ),
      ),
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

    // The chip keeps the soft glow while its menu is open.
    return _MenuGlow(
      builder: (bool open, ValueChanged<bool> set) => Material(
      type: MaterialType.transparency,
      child: PopupMenuButton<int>(
      onOpened: () => set(true),
      onCanceled: () => set(false),
      tooltip: '$value',
      borderRadius: DsRadius.brMd,
      offset: const Offset(0, 48),
      color: c.bgElevated,
      onSelected: (int v) {
        set(false);
        ref.read(selectedYearProvider.notifier).state = v;
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<int>>[
        for (final int y in years)
          PopupMenuItem<int>(value: y, child: Text('$y')),
      ],
      child: DsActiveRing(
        active: open,
        radius: DsRadius.brMd,
        child: _ChipBox(
          icon: Icons.calendar_today_outlined, label: '$value', order: value),
        ),
      ),
      ),
    );
  }
}

/// Phone: the month and year in one chip ("Oct 2026"); a tap opens one
/// picker for both, so the bar fits without sliding sideways.
class _PeriodChip extends ConsumerStatefulWidget {
  const _PeriodChip();

  @override
  ConsumerState<_PeriodChip> createState() => _PeriodChipState();
}

class _PeriodChipState extends ConsumerState<_PeriodChip> {
  /// The period picker is open: the chip keeps the soft glow until it closes.
  bool _open = false;

  Future<void> _pick() async {
    setState(() => _open = true);
    await showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      backgroundColor: context.dsColors.bgElevated,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (BuildContext ctx) => const _PeriodPicker(),
    );
    if (mounted) setState(() => _open = false);
  }

  @override
  Widget build(BuildContext context) {
    final AppLang lang = appLangOf(context);
    final int month = ref.watch(selectedMonthProvider);
    final int year = ref.watch(selectedYearProvider);
    final int m = (month >= 1 && month <= 12) ? month : AppClock.now().month;
    return PressScale(
      child: DsActiveRing(
        active: _open,
        radius: DsRadius.brMd,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: DsRadius.brMd,
            onTap: _pick,
            child: _ChipBox(
              icon: Icons.event_note_outlined,
              label: '${MonthNames.full(lang: lang)[m - 1]} $year',
              order: year * 12 + m,
            ),
          ),
        ),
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
                  child: Center(
                    child: _SlidingLabel(
                        text: '$_year', order: _year, style: t.titleLarge),
                  ),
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
    // The chosen month takes the brand blue smoothly, and the cell gives
    // a small press as it is tapped.
    final Duration d = DsMotion.of(context, DsMotion.quick);
    return PressScale(
      scale: 0.95,
      child: AnimatedContainer(
        duration: d,
        curve: DsMotion.ease,
        decoration: BoxDecoration(
          color: selected ? colors.brand : colors.surfaceMuted,
          borderRadius: DsRadius.brMd,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: DsRadius.brMd,
            onTap: onTap,
            child: Center(
              child: AnimatedDefaultTextStyle(
                duration: d,
                curve: DsMotion.ease,
                style: (Theme.of(context).textTheme.labelLarge ??
                        const TextStyle())
                    .copyWith(
                        color: selected ? colors.onBrand : colors.textPrimary,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500),
                child: Text(label),
              ),
            ),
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

    final bool still = MediaQuery.disableAnimationsOf(context);

    return Tooltip(
      message: l.baseCurrencyChipTip(cur.code),
      child: PressScale(
        child: Material(
        type: MaterialType.transparency,
        child: InkWell(
        borderRadius: DsRadius.brMd,
        onTap: () => context.go('/settings'),
        // Ink (not a plain box) so the tap ripple shows over the fill.
        child: Ink(
          padding: const EdgeInsets.symmetric(
              horizontal: DsSpacing.sm, vertical: 6),
          decoration: BoxDecoration(
            color: c.surfaceMuted,
            borderRadius: DsRadius.brMd,
            border: Border.all(color: c.border),
          ),
          // A new currency (set in Settings) fades and grows in gently.
          child: AnimatedSwitcher(
            duration:
                still ? Duration.zero : const Duration(milliseconds: 240),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (Widget child, Animation<double> a) =>
                FadeTransition(
              opacity: a,
              child: ScaleTransition(
                  scale: Tween<double>(begin: 0.85, end: 1).animate(a),
                  child: child),
            ),
            child: Row(
              key: ValueKey<String>(cur.code),
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                CurrencyFlag(cur, width: 18),
                const SizedBox(width: DsSpacing.xs),
                Text(cur.code, style: Theme.of(context).textTheme.labelLarge),
              ],
            ),
          ),
        ),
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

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
          padding: const EdgeInsets.symmetric(horizontal: _phoneInset),
          constraints: const BoxConstraints(minWidth: 44, minHeight: 56),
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
          const NotificationsBell(inset: _phoneInset),
          const SizedBox(width: DsSpacing.xs),
          const AccountMenuButton(),
        ],
      ),
      ),
    );
  }

  /// Phone layout: see [_PhoneBar].
  Widget _mobile(BuildContext context, DsColors c) =>
      _PhoneBar(onOpenMenu: onOpenMenu);
}

/// Phone layout: menu, period, currency, search, (lock), notifications and
/// profile, spread with equal gaps across the bar. Every item carries the
/// same small inset around what is drawn ([_phoneInset]), so the gaps you
/// see between them are equal too. Light/dark lives in the side menu.
///
/// A glass lens ([_Lens]) sits over the item whose panel is open (period,
/// search, notifications, account; a brief touch for the currency) and slides
/// from one item to the next, stretching a little on the way. It is drawn
/// over the bar and never takes a tap. The DG mark is left out on purpose.
class _PhoneBar extends ConsumerStatefulWidget {
  const _PhoneBar({required this.onOpenMenu});
  final VoidCallback? onOpenMenu;

  @override
  ConsumerState<_PhoneBar> createState() => _PhoneBarState();
}

class _PhoneBarState extends ConsumerState<_PhoneBar>
    with TickerProviderStateMixin {
  // The items the lens can sit on.
  static const int _period = 0, _currency = 1, _search = 2, _bell = 3,
      _account = 4;

  final GlobalKey _host = GlobalKey();
  final List<GlobalKey> _slots =
      List<GlobalKey>.generate(5, (_) => GlobalKey());

  /// From the last spot to the new one.
  late final AnimationController _move = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 440));

  /// The lens appearing (the glass "fills" and magnifies) and leaving.
  late final AnimationController _show = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      reverseDuration: const Duration(milliseconds: 260));

  Rect? _from;
  Rect? _to;
  int? _active;

  @override
  void dispose() {
    _move.dispose();
    _show.dispose();
    super.dispose();
  }

  /// The lens over item [i], in the bar's own coordinates.
  Rect? _spotOf(int i) {
    final RenderObject? host = _host.currentContext?.findRenderObject();
    final RenderObject? box = _slots[i].currentContext?.findRenderObject();
    if (host is! RenderBox || box is! RenderBox) return null;
    if (!host.attached || !box.attached) return null;
    final Rect r = MatrixUtils.transformRect(
        box.getTransformTo(host), Offset.zero & box.size);
    const double h = 44;
    return Rect.fromCenter(
        center: r.center, width: math.max(h, r.width + 8), height: h);
  }

  /// Where the lens is now: the edge in front leads, the one behind follows,
  /// so it stretches a little mid-way, like a drop sliding.
  Rect? get _now {
    final Rect? from = _from, to = _to;
    if (from == null || to == null) return to;
    final double t = _move.value;
    if (t >= 1) return to;
    final double lead = Curves.easeOutCubic.transform(t);
    final double lag = Curves.easeInOutCubic.transform(t);
    final bool right = to.center.dx >= from.center.dx;
    final double left =
        lerpDouble(from.left, to.left, right ? lag : lead);
    final double rightEdge =
        lerpDouble(from.right, to.right, right ? lead : lag);
    final double squash = 1 - 0.08 * 4 * t * (1 - t);
    final double h = lerpDouble(from.height, to.height, t) * squash;
    final double cy = lerpDouble(from.center.dy, to.center.dy, lead);
    return Rect.fromLTRB(left, cy - h / 2, rightEdge, cy + h / 2);
  }

  static double lerpDouble(double a, double b, double t) => a + (b - a) * t;

  /// Item [i]'s panel opened ([open]) or closed.
  void _lens(int i, bool open) {
    if (!mounted) return;
    final bool still = MediaQuery.disableAnimationsOf(context);
    if (open) {
      final Rect? target = _spotOf(i);
      if (target == null) return;
      // From wherever it is (or last was); the very first time, in place.
      _from = _now ?? target;
      _to = target;
      _active = i;
      if (still) {
        _move.value = 1;
        _show.value = 1;
      } else {
        _move.forward(from: 0);
        _show.forward();
      }
    } else if (_active == i) {
      _active = null;
      if (still) {
        _show.value = 0;
      } else {
        _show.reverse();
      }
    }
  }

  Widget _slot(int i, Widget child) => KeyedSubtree(key: _slots[i], child: child);

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final bool lock = ref.watch(
        appLockProvider.select((AppLockState s) => s.config.enabled));
    const EdgeInsets inset = EdgeInsets.symmetric(horizontal: _phoneInset);
    final Widget row = IconButtonTheme(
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
          _LogoMenuButton(onPressed: widget.onOpenMenu),
          // Same size as ever; only on a very narrow phone does it
          // shrink, so the currency beside it is never cut.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: _slot(
                _period,
                Padding(
                  padding: inset,
                  child: _PeriodChip(
                      onOpenChanged: (bool o) => _lens(_period, o)),
                ),
              ),
            ),
          ),
          _slot(
            _currency,
            Padding(
              padding: inset,
              child: _CurrencyChip(onTapped: () {
                _lens(_currency, true);
                Future<void>.delayed(const Duration(milliseconds: 520),
                    () => _lens(_currency, false));
              }),
            ),
          ),
          _slot(
            _search,
            PressScale(
              child: IconButton(
                onPressed: () async {
                  _lens(_search, true);
                  await AppSearchDialog.show(context);
                  _lens(_search, false);
                },
                tooltip: AppLocalizations.of(context).searchHint,
                icon: Icon(Icons.search_rounded, color: c.brand),
              ),
            ),
          ),
          // Only when a PIN is set; otherwise no empty slot in the row.
          if (lock) const _LockNowButton(),
          _slot(
            _bell,
            NotificationsBell(
              inset: _phoneInset,
              onOpenChanged: (bool o) => _lens(_bell, o),
            ),
          ),
          _slot(
            _account,
            Padding(
              padding: inset,
              child: AccountMenuButton(
                  onOpenChanged: (bool o) => _lens(_account, o)),
            ),
          ),
        ],
      ),
    );

    return Stack(
      key: _host,
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: <Widget>[
        row,
        AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[_move, _show]),
          builder: (BuildContext context, Widget? _) {
            final double s = _show.value;
            final Rect? r = _now;
            // Gone (and nothing drawn or filtered) while no panel is open.
            if (s == 0 || r == null) return const SizedBox.shrink();
            return Positioned.fromRect(
              rect: r,
              child: IgnorePointer(child: _Lens(size: r.size, show: s)),
            );
          },
        ),
      ],
    );
  }
}

/// The glass lens: it magnifies what is under it a little, with a thin rim
/// and a faint sheen from the theme's own colours (no glow). [show] (0–1)
/// fades it in and out by easing the magnification and the rim together.
class _Lens extends StatelessWidget {
  const _Lens({required this.size, required this.show});
  final Size size;
  final double show;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return RawMagnifier(
      size: size,
      magnificationScale: 1 + 0.14 * show,
      decoration: const MagnifierDecoration(shape: StadiumBorder()),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: StadiumBorder(
            side: BorderSide(
                color: c.textPrimary.withValues(alpha: 0.24 * show)),
          ),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              c.textPrimary.withValues(alpha: 0.08 * show),
              c.brand.withValues(alpha: 0.05 * show),
            ],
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

    return Material(
      type: MaterialType.transparency,
      child: PopupMenuButton<int>(
      tooltip: names[value - 1],
      borderRadius: DsRadius.brMd,
      offset: const Offset(0, 48),
      color: c.bgElevated,
      onSelected: (int v) =>
          ref.read(selectedMonthProvider.notifier).state = v,
      itemBuilder: (BuildContext context) => <PopupMenuEntry<int>>[
        for (int m = 1; m <= 12; m++)
          PopupMenuItem<int>(value: m, child: Text(names[m - 1])),
      ],
      child: _ChipBox(
          icon: Icons.event_note_outlined,
          label: names[value - 1],
          order: value),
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

    return Material(
      type: MaterialType.transparency,
      child: PopupMenuButton<int>(
      tooltip: '$value',
      borderRadius: DsRadius.brMd,
      offset: const Offset(0, 48),
      color: c.bgElevated,
      onSelected: (int v) =>
          ref.read(selectedYearProvider.notifier).state = v,
      itemBuilder: (BuildContext context) => <PopupMenuEntry<int>>[
        for (final int y in years)
          PopupMenuItem<int>(value: y, child: Text('$y')),
      ],
      child: _ChipBox(
          icon: Icons.calendar_today_outlined, label: '$value', order: value),
      ),
    );
  }
}

/// Phone: the month and year in one chip ("Oct 2026"); a tap opens one
/// picker for both, so the bar fits without sliding sideways.
class _PeriodChip extends ConsumerWidget {
  const _PeriodChip({this.onOpenChanged});

  /// Told when its picker opens (true) and closes (false).
  final ValueChanged<bool>? onOpenChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLang lang = appLangOf(context);
    final int month = ref.watch(selectedMonthProvider);
    final int year = ref.watch(selectedYearProvider);
    final int m = (month >= 1 && month <= 12) ? month : AppClock.now().month;
    return PressScale(
      child: Material(
      type: MaterialType.transparency,
      child: InkWell(
      borderRadius: DsRadius.brMd,
      onTap: () async {
        onOpenChanged?.call(true);
        await showModalBottomSheet<void>(
          context: context,
          backgroundColor: context.dsColors.bgElevated,
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
          builder: (BuildContext ctx) => const _PeriodPicker(),
        );
        onOpenChanged?.call(false);
      },
      child: _ChipBox(
        icon: Icons.event_note_outlined,
        label: '${MonthNames.full(lang: lang)[m - 1]} $year',
        order: year * 12 + m,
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
  const _CurrencyChip({this.onTapped});

  /// Told when it is tapped (just before Settings opens).
  final VoidCallback? onTapped;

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
        onTap: () {
          onTapped?.call();
          context.go('/settings');
        },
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

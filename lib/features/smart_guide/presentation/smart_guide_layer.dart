import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/money/currency_defaults.dart';
import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/motion/ds_motion.dart';
import 'package:smartbudget/design_system/tokens/ds_breakpoints.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/app_lock/application/app_lock_controller.dart';
import 'package:smartbudget/features/shell/back_steps.dart';
import 'package:smartbudget/features/smart_guide/application/smart_guide_controller.dart';
import 'package:smartbudget/features/smart_guide/domain/smart_guide.dart';
import 'package:smartbudget/features/smart_guide/presentation/smart_guide_target.dart';
import 'package:smartbudget/features/sync/application/data_loading.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The SmartGuide tour, drawn over the app's pages (in the shell, above the
/// menu and the top bar): the screen dimmed, the part a step explains lit
/// up, and a short card with Back, Next and Skip. It moves between pages by
/// itself and scrolls what it shows into view.
///
/// While no tour runs it draws nothing. It starts on its own once, for a new
/// user, on the dashboard, after the data has loaded and with nothing open
/// over the page; Settings can replay it.
class SmartGuideLayer extends ConsumerStatefulWidget {
  const SmartGuideLayer({super.key, required this.route});

  /// The page open now (its path).
  final String route;

  /// Wait before starting on its own, so the dashboard has settled.
  static const Duration autoStartDelay = Duration(milliseconds: 1200);

  /// The live tour: steps move on by themselves, a tap pulses on the lit
  /// button, the entry demo plays and confetti ends it. Off in tests (and
  /// whenever the system asks for less motion): the cards wait for Next.
  static bool live = true;

  @override
  ConsumerState<SmartGuideLayer> createState() => _SmartGuideLayerState();
}

class _SmartGuideLayerState extends ConsumerState<SmartGuideLayer>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  /// The lit hole moving from one target to the next.
  late final AnimationController _move = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 420));

  /// The whole layer fading in and out.
  late final AnimationController _show = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 260));

  /// The "finger" tapping on a small lit button, over and over.
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400));

  final GlobalKey _areaKey = GlobalKey(debugLabel: 'smart-guide-area');

  Rect? _from;
  Rect? _to;

  /// The step the card shows (it changes once the next step's place is known).
  int? _shownIndex;

  /// The card is shown (false while the next step's place is looked for).
  bool _ready = false;

  /// Bumped on every step change: an older lookup still running stops.
  int _token = 0;

  /// The page the tour asked for and is waiting to see open.
  String? _requested;

  Timer? _autoStart;
  bool _tracking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // A replay asked for before this layer was built (from Settings).
    final int? i = ref.read(smartGuideProvider).index;
    if (i != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onStep(ref.read(smartGuideProvider).index);
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoStart?.cancel();
    if (BackSteps.interceptor == _onBack) BackSteps.interceptor = null;
    _move.dispose();
    _show.dispose();
    _pulse.dispose();
    super.dispose();
  }

  // ── Following the page and the screen ──────────────────────────────────

  @override
  void didUpdateWidget(SmartGuideLayer old) {
    super.didUpdateWidget(old);
    if (old.route == widget.route) return;
    final int? i = ref.read(smartGuideProvider).index;
    if (i == null) return;
    if (_requested != null) {
      if (widget.route == _requested) {
        _requested = null;
        _resolve(_token, i);
      }
      return;
    }
    // The page changed under the tour by something else (the browser's back
    // button): the user went their own way, so the tour steps aside.
    final String? want = kSmartGuideSteps[i].route;
    if (want != null && want != widget.route) {
      ref.read(smartGuideProvider.notifier).skip();
    }
  }

  @override
  void didChangeMetrics() {
    // Rotated, resized or the window changed: measure again.
    if (_shownIndex == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _remeasure());
  }

  /// Re-measures after every frame that is drawn anyway (no frame is asked
  /// for), so the light follows a target that moves when data arrives.
  void _track() {
    if (_tracking) return;
    _tracking = true;
    void tick(Duration _) {
      if (!mounted || !ref.read(smartGuideProvider).active) {
        _tracking = false;
        return;
      }
      _remeasure();
      WidgetsBinding.instance.addPostFrameCallback(tick);
    }

    WidgetsBinding.instance.addPostFrameCallback(tick);
  }

  void _remeasure() {
    final int? i = _shownIndex;
    if (!mounted || !_ready || i == null) return;
    final GuideStep step = kSmartGuideSteps[i];
    if (step.centered || _requested != null) return;
    final Rect? r = _measure(step);
    final Rect? to = _to;
    if (r == null || to == null) return;
    final bool same = (r.left - to.left).abs() < 1 &&
        (r.top - to.top).abs() < 1 &&
        (r.width - to.width).abs() < 1 &&
        (r.height - to.height).abs() < 1;
    if (same) return;
    setState(() {
      if (!_move.isAnimating) _from = r;
      _to = r;
    });
  }

  // ── Steps ──────────────────────────────────────────────────────────────

  static bool _isLive(BuildContext context) =>
      SmartGuideLayer.live && !MediaQuery.disableAnimationsOf(context);

  bool _onBack() {
    final SmartGuideController ctl = ref.read(smartGuideProvider.notifier);
    final int? i = ref.read(smartGuideProvider).index;
    if (i == null) return false;
    if (i == 0) {
      ctl.skip();
    } else {
      ctl.back();
    }
    return true;
  }

  void _onStep(int? index) {
    final int token = ++_token;
    if (index == null) {
      _requested = null;
      _pulse.stop();
      if (BackSteps.interceptor == _onBack) BackSteps.interceptor = null;
      _show.reverse().whenComplete(() {
        if (mounted && !ref.read(smartGuideProvider).active) {
          setState(() {
            _shownIndex = null;
            _ready = false;
            _from = null;
            _to = null;
          });
        }
      });
      return;
    }
    BackSteps.interceptor = _onBack;
    if (_isLive(context) && !_pulse.isAnimating) _pulse.repeat();
    _show.duration = DsMotion.of(context, const Duration(milliseconds: 260));
    _show.forward();
    _track();
    setState(() => _ready = false);
    final String? route = kSmartGuideSteps[index].route;
    if (route != null && route != widget.route) {
      _requested = route;
      GoRouter.of(context).go(route);
      return; // continued in didUpdateWidget once the page is open
    }
    _requested = null;
    _resolve(token, index);
  }

  Future<void> _resolve(int token, int index) async {
    final GuideStep step = kSmartGuideSteps[index];
    if (step.centered) {
      _place(null, index);
      return;
    }
    // The page may need a few frames to build (or to replace its
    // skeleton): look for the target for up to about a second.
    BuildContext? target;
    for (int n = 0; n < 24 && target == null; n++) {
      await SchedulerBinding.instance.endOfFrame;
      if (!mounted || token != _token) return;
      target = SmartGuideAnchors.find(step.anchors);
    }
    if (target == null || !target.mounted) {
      _place(null, index); // not on this screen: the card alone
      return;
    }
    final RenderBox box = target.findRenderObject()! as RenderBox;
    final Size area = _areaSize ?? MediaQuery.sizeOf(context);
    final bool tall = box.size.height > area.height * 0.45;
    await Scrollable.ensureVisible(
      target,
      alignment: tall ? 0.0 : 0.3,
      duration: DsMotion.of(context, const Duration(milliseconds: 320)),
      curve: DsMotion.ease,
    );
    if (!mounted || token != _token) return;
    await SchedulerBinding.instance.endOfFrame;
    if (!mounted || token != _token) return;
    _place(_measure(step), index);
  }

  void _place(Rect? hole, int index) {
    setState(() {
      _from = _holeAt(_move.isAnimating ? _move.value : 1);
      _to = hole;
      _shownIndex = index;
      _ready = true;
    });
    _move.duration = DsMotion.of(context, const Duration(milliseconds: 420));
    _move.forward(from: 0);
  }

  Size? get _areaSize {
    final RenderObject? ro = _areaKey.currentContext?.findRenderObject();
    return ro is RenderBox && ro.hasSize ? ro.size : null;
  }

  Rect? _measure(GuideStep step) {
    final BuildContext? t = SmartGuideAnchors.find(step.anchors);
    final RenderObject? area = _areaKey.currentContext?.findRenderObject();
    if (t == null || area is! RenderBox || !area.hasSize) return null;
    final RenderObject? ro = t.findRenderObject();
    if (ro is! RenderBox || !ro.attached) return null;
    final Offset a = area.globalToLocal(ro.localToGlobal(Offset.zero));
    final Offset b = area.globalToLocal(
        ro.localToGlobal(ro.size.bottomRight(Offset.zero)));
    return spotlightHole(Rect.fromPoints(a, b), area.size);
  }

  /// The hole [t] of the way from [_from] to [_to] (a missing end is a point
  /// in the middle of the other).
  Rect? _holeAt(double t) {
    final Rect? a = _from;
    final Rect? b = _to;
    if (a == null && b == null) return null;
    final Rect from = a ?? Rect.fromCenter(center: b!.center, width: 0, height: 0);
    final Rect to = b ?? Rect.fromCenter(center: a!.center, width: 0, height: 0);
    final Rect r = Rect.lerp(from, to, Curves.easeInOutCubic.transform(t))!;
    return r.isEmpty ? null : r;
  }

  // ── Starting on its own ────────────────────────────────────────────────

  void _considerAutoStart(SmartGuideState s) {
    if (!s.loaded || s.done || s.active) {
      _autoStart?.cancel();
      _autoStart = null;
      return;
    }
    final AsyncValue<List<Transaction>> tx = ref.watch(transactionsProvider);
    final bool pending = ref.watch(firstCloudCopyPendingProvider);
    final bool locked =
        ref.watch(appLockProvider.select((AppLockState a) => a.locked));
    final int? count = tx.valueOrNull?.length;
    if (count != null && count >= kGuideEstablishedTransactions) {
      // Not a new user: no tour, ever (Settings can still show it).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(smartGuideProvider.notifier).markNotNew();
      });
      return;
    }
    final bool ready = shouldAutoStartGuide(
      state: s,
      transactionCount: count,
      dataPending: pending || tx.isLoading,
      locked: locked,
      onDashboard: widget.route == '/dashboard',
      nothingOver: true,
    );
    if (!ready) {
      _autoStart?.cancel();
      _autoStart = null;
      return;
    }
    _autoStart ??= Timer(SmartGuideLayer.autoStartDelay, () {
      _autoStart = null;
      if (!mounted) return;
      final SmartGuideState now = ref.read(smartGuideProvider);
      final AsyncValue<List<Transaction>> t = ref.read(transactionsProvider);
      final bool ok = shouldAutoStartGuide(
        state: now,
        transactionCount: t.valueOrNull?.length,
        dataPending: ref.read(firstCloudCopyPendingProvider) || t.isLoading,
        locked: ref.read(appLockProvider).locked,
        onDashboard: widget.route == '/dashboard',
        // A dialog or sheet over the app (a critical screen): not now.
        nothingOver: ModalRoute.isCurrentOf(context) ?? true,
      );
      if (ok) ref.read(smartGuideProvider.notifier).start();
    });
  }

  // ── Drawing ────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    ref.listen<int?>(smartGuideProvider.select((SmartGuideState s) => s.index),
        (int? prev, int? next) {
      if (prev != next) _onStep(next);
    });
    final SmartGuideState s = ref.watch(smartGuideProvider);
    _considerAutoStart(s);

    if (!s.active && _shownIndex == null) return const SizedBox.shrink();

    final DsColors c = context.dsColors;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    final int? shown = _shownIndex;

    return FadeTransition(
      opacity: _show,
      child: Stack(
        key: _areaKey,
        children: <Widget>[
          // The dim with its lit hole; it takes every touch, so the page
          // under the tour stays as it is shown.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              child: CustomPaint(
                painter: _SpotlightPainter(
                  repaint: Listenable.merge(<Listenable>[_move, _pulse]),
                  hole: () => _holeAt(_move.value),
                  pulse: () => _pulse.isAnimating && !_move.isAnimating
                      ? _pulse.value
                      : null,
                  dim: (dark ? Colors.black : const Color(0xFF0B1220))
                      .withValues(alpha: dark ? 0.72 : 0.62),
                  ring: c.brand,
                ),
              ),
            ),
          ),
          if (shown != null)
            Positioned.fill(
              child: CustomSingleChildLayout(
                delegate: _CardPlacement(
                  hole: _to,
                  insetTop: safe.top,
                  insetBottom: safe.bottom,
                ),
                child: AnimatedOpacity(
                  opacity: _ready ? 1 : 0,
                  duration: DsMotion.of(
                      context, const Duration(milliseconds: 200)),
                  child: AnimatedSlide(
                    offset: _ready ? Offset.zero : const Offset(0, 0.04),
                    duration: DsMotion.of(
                        context, const Duration(milliseconds: 260)),
                    curve: DsMotion.ease,
                    child: IgnorePointer(
                      ignoring: !_ready,
                      child: _GuideCard(
                          key: ValueKey<int>(shown),
                          index: shown,
                          live: _isLive(context)),
                    ),
                  ),
                ),
              ),
            ),
          // DGO's celebration: a short burst of confetti over the last card.
          if (shown == kSmartGuideSteps.length - 1 &&
              _ready &&
              _isLive(context))
            const Positioned.fill(child: IgnorePointer(child: _Confetti())),
        ],
      ),
    );
  }
}

/// Puts the card next to the lit hole (see [placeGuideCard]).
class _CardPlacement extends SingleChildLayoutDelegate {
  _CardPlacement({this.hole, this.insetTop = 0, this.insetBottom = 0});

  final Rect? hole;
  final double insetTop;
  final double insetBottom;

  static const double _margin = 16;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final double w = math.max(0, math.min(380, constraints.maxWidth - 2 * _margin));
    final double h = math.max(
        0, constraints.maxHeight - 2 * _margin - insetTop - insetBottom);
    return BoxConstraints(minWidth: w, maxWidth: w, maxHeight: h);
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) => placeGuideCard(
        area: size,
        card: childSize,
        hole: hole,
        margin: _margin,
        insetTop: insetTop,
        insetBottom: insetBottom,
      );

  @override
  bool shouldRelayout(_CardPlacement old) =>
      old.hole != hole ||
      old.insetTop != insetTop ||
      old.insetBottom != insetBottom;
}

/// The dimmed screen with a rounded window over the target and a soft
/// ring of the brand colour around it.
class _SpotlightPainter extends CustomPainter {
  _SpotlightPainter({
    required Listenable repaint,
    required this.hole,
    required this.pulse,
    required this.dim,
    required this.ring,
  }) : super(repaint: repaint);

  final Rect? Function() hole;

  /// Where the repeating tap is (0..1), or null for none.
  final double? Function() pulse;
  final Color dim;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect all = Offset.zero & size;
    final Rect? h = hole();
    if (h == null) {
      canvas.drawRect(all, Paint()..color = dim);
      return;
    }
    final double r = math.min(16, math.min(h.width, h.height) / 2);
    final RRect window = RRect.fromRectAndRadius(h, Radius.circular(r));
    final Path path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(all)
      ..addRRect(window);
    canvas.drawPath(path, Paint()..color = dim);
    canvas.drawRRect(
      window,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = ring.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawRRect(
      window,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = ring.withValues(alpha: 0.9),
    );
    // A finger tapping on a button-sized target: a dot pressing in, then a
    // ring spreading out from it.
    final double? p = pulse();
    if (p != null && h.width < 180 && h.height < 180) {
      final Offset at = h.center;
      final double press = p < 0.25 ? p / 0.25 : 1 - ((p - 0.25) / 0.75);
      canvas.drawCircle(
          at,
          10 + 4 * press,
          Paint()..color = Colors.white.withValues(alpha: 0.55 * press));
      final double grow = p;
      canvas.drawCircle(
        at,
        12 + 34 * grow,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = Colors.white.withValues(alpha: 0.7 * (1 - grow)),
      );
    }
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) =>
      old.dim != dim || old.ring != ring || old.hole != hole;
}

/// The explanation, said by DGO: his pose for the step, the words in a
/// bubble, a demo of entering a transaction on the "+" step, and the
/// buttons. In the live tour the card moves on by itself (the bar fills
/// with the time left); a tap on pause holds it.
class _GuideCard extends ConsumerStatefulWidget {
  const _GuideCard({super.key, required this.index, required this.live});

  final int index;
  final bool live;

  @override
  ConsumerState<_GuideCard> createState() => _GuideCardState();
}

class _GuideCardState extends ConsumerState<_GuideCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _time = AnimationController(vsync: this);
  bool _paused = false;

  GuideStep get _step => kSmartGuideSteps[widget.index];

  @override
  void initState() {
    super.initState();
    _time.addStatusListener((AnimationStatus st) {
      if (st == AnimationStatus.completed && mounted) {
        ref.read(smartGuideProvider.notifier).next();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.live || _time.isAnimating || _time.value > 0) return;
    final AppLocalizations l = AppLocalizations.of(context);
    final (_, String body) =
        guideStepText(l, _step.id, wide: !context.isMobile);
    final Duration d = guideStepDuration(_step.id, body.length);
    if (d == Duration.zero) return;
    _time.duration = d;
    _time.forward();
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  void _togglePause() {
    setState(() => _paused = !_paused);
    if (_paused) {
      _time.stop();
    } else if (_time.duration != null) {
      _time.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final SmartGuideController ctl = ref.read(smartGuideProvider.notifier);
    final int index = widget.index;
    final GuideStep step = _step;
    final int total = kSmartGuideSteps.length;
    final bool first = index == 0;
    final bool last = index == total - 1;
    final bool timed = widget.live && _time.duration != null;
    final (String title, String body) = guideStepText(l, step.id,
        wide: !context.isMobile);
    // DGO is bigger on the cards in the middle of the screen.
    final double jo = step.centered ? 88 : 60;

    return Semantics(
      container: true,
      liveRegion: true,
      explicitChildNodes: true,
      child: Container(
        key: const ValueKey<String>('smart-guide-card'),
        decoration: BoxDecoration(
          color: c.bgElevated,
          borderRadius: DsRadius.brXl,
          border: Border.all(color: c.border),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              DsSpacing.lg, DsSpacing.md, DsSpacing.lg, DsSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: DsSpacing.sm, vertical: 3),
                    decoration: BoxDecoration(
                      color: c.brand.withValues(alpha: 0.14),
                      borderRadius: DsRadius.brPill,
                    ),
                    child: Text(
                      // Digits read left to right in every language.
                      '\u2066${index + 1}/$total\u2069',
                      key: const ValueKey<String>('smart-guide-progress'),
                      style: t.labelMedium?.copyWith(
                          color: c.brand, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (timed)
                    IconButton(
                      key: const ValueKey<String>('smart-guide-pause'),
                      tooltip: _paused ? l.sgTourPlay : l.sgTourPause,
                      visualDensity: VisualDensity.compact,
                      color: c.textMuted,
                      icon: Icon(_paused
                          ? Icons.play_arrow_rounded
                          : Icons.pause_rounded),
                      onPressed: _togglePause,
                    ),
                  const Spacer(),
                  if (!last)
                    TextButton(
                      key: const ValueKey<String>('smart-guide-skip'),
                      onPressed: ctl.skip,
                      style: TextButton.styleFrom(
                        foregroundColor: c.textMuted,
                        visualDensity: VisualDensity.compact,
                      ),
                      child: Text(l.sgTourSkip),
                    ),
                ],
              ),
              const SizedBox(height: DsSpacing.sm),
              // DGO and what he says.
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  _Jo(pose: guideStepPose(step.id), size: jo, live: widget.live),
                  const SizedBox(width: DsSpacing.sm),
                  Expanded(
                    child: _Bubble(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(title,
                              style: t.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          const SizedBox(height: DsSpacing.xs),
                          Text(body,
                              style: t.bodyMedium?.copyWith(
                                  color: c.textMuted, height: 1.45)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (step.id == GuideStepId.add) ...<Widget>[
                const SizedBox(height: DsSpacing.md),
                _EntryDemo(live: widget.live),
              ],
              const SizedBox(height: DsSpacing.md),
              AnimatedBuilder(
                animation: _time,
                builder: (BuildContext context, Widget? _) => _Progress(
                    value: (index + (timed ? _time.value : 1)) / total),
              ),
              const SizedBox(height: DsSpacing.md),
              // Side by side when they fit; on a narrow screen with long
              // words, one under the other (the main button last).
              OverflowBar(
                alignment: (!first && !last)
                    ? MainAxisAlignment.spaceBetween
                    : MainAxisAlignment.end,
                overflowAlignment: OverflowBarAlignment.end,
                spacing: DsSpacing.sm,
                overflowSpacing: DsSpacing.sm,
                children: <Widget>[
                  if (!first && !last)
                    DsButton(
                      key: const ValueKey<String>('smart-guide-back'),
                      label: l.sgTourBack,
                      variant: DsButtonVariant.ghost,
                      onPressed: ctl.back,
                    ),
                  DsButton(
                    key: const ValueKey<String>('smart-guide-next'),
                    label: first
                        ? l.sgTourBegin
                        : last
                            ? l.sgTourFinish
                            : l.sgTourNext,
                    icon: last
                        ? Icons.rocket_launch_outlined
                        : Icons.arrow_forward,
                    onPressed: last
                        ? () {
                            final GoRouter router = GoRouter.of(context);
                            final bool home = GoRouterState.of(context)
                                    .uri
                                    .path ==
                                '/dashboard';
                            ctl.finish();
                            // Back to the dashboard, where the first entry
                            // is one tap away.
                            if (!home) router.go('/dashboard');
                          }
                        : ctl.next,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// DGO in a pose, popping in with a small bounce in the live tour.
class _Jo extends StatelessWidget {
  const _Jo({required this.pose, required this.size, required this.live});

  final String pose;
  final double size;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final Widget img = Image.asset(
      BrandAssets.owlPose(pose),
      width: size,
      height: size,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      errorBuilder: (BuildContext _, Object __, StackTrace? ___) =>
          SizedBox(width: size, height: size),
    );
    if (!live) return img;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.elasticOut,
      builder: (BuildContext _, double v, Widget? child) =>
          Transform.scale(scale: 0.6 + 0.4 * v, child: child),
      child: img,
    );
  }
}

/// DGO's speech bubble.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Container(
      padding: const EdgeInsets.all(DsSpacing.md),
      decoration: BoxDecoration(
        color: c.brand.withValues(alpha: 0.07),
        border: Border.all(color: c.brand.withValues(alpha: 0.22)),
        // The corner by DGO stays sharp: the bubble comes from him.
        borderRadius: const BorderRadiusDirectional.only(
          topStart: Radius.circular(16),
          topEnd: Radius.circular(16),
          bottomEnd: Radius.circular(16),
          bottomStart: Radius.circular(4),
        ),
      ),
      child: child,
    );
  }
}

/// A small copy of the quick entry sheet that plays itself: a transaction
/// is typed as it is said ("Coffee 200"), the app reads the amount, the
/// category and the day, and "Add expense" fills. Nothing is saved. Without
/// motion it shows the end straight away.
class _EntryDemo extends ConsumerStatefulWidget {
  const _EntryDemo({required this.live});
  final bool live;

  @override
  ConsumerState<_EntryDemo> createState() => _EntryDemoState();
}

class _EntryDemoState extends ConsumerState<_EntryDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 6200));

  @override
  void initState() {
    super.initState();
    if (widget.live) {
      _a.forward();
    } else {
      _a.value = 1;
    }
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  static double _span(double v, double from, double to) =>
      ((v - from) / (to - from)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    // The example speaks the tour's language with that language's own
    // currency (the riyal in Arabic, the euro in French, ...), the same for
    // every reader of that language.
    final String base = CurrencyDefaults.suggest(
        AppLang.fromCode(Localizations.localeOf(context).languageCode));
    final String said = l.sgDemoText;
    // The words before the amount: what the money went on.
    final String what = said.replaceAll(RegExp(r'[\s\d]+$'), '');
    final String amount =
        MoneyFormatter.format(Money.fromDouble(200, base), trimWholeDecimals: true);

    return AnimatedBuilder(
      animation: _a,
      builder: (BuildContext context, Widget? _) {
        final double v = _a.value;
        final int shown = (said.length * _span(v, 0.06, 0.40)).round();
        final double read = _span(v, 0.44, 0.54);
        final double press = _span(v, 0.62, 0.72);
        final double happy = _span(v, 0.78, 0.88);
        final bool caret = v < 0.44 && (v * 12).floor().isEven;
        Widget reveal(double f, Widget child) => ClipRect(
              child: Align(
                alignment: AlignmentDirectional.topStart,
                heightFactor: f,
                child: Opacity(opacity: f, child: child),
              ),
            );
        // Laid out as the real sheet: the two buttons for the full form on
        // top, then the field, what the app read, and Save.
        return Container(
          key: const ValueKey<String>('smart-guide-demo'),
          padding: const EdgeInsets.all(DsSpacing.md),
          decoration: BoxDecoration(
            color: c.surfaceMuted.withValues(alpha: 0.6),
            borderRadius: DsRadius.brLg,
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(Icons.bolt_rounded, size: 18, color: c.brand),
                  const SizedBox(width: 4),
                  Text(l.quickTitle,
                      style: t.labelLarge?.copyWith(
                          color: c.textPrimary, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: DsSpacing.sm),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _DemoButton(
                      label: l.addExpense,
                      icon: Icons.north_east_rounded,
                      color: c.expense,
                      fill: 0,
                    ),
                  ),
                  const SizedBox(width: DsSpacing.sm),
                  Expanded(
                    child: _DemoButton(
                      label: l.addIncome,
                      icon: Icons.south_west_rounded,
                      color: c.income,
                      fill: 0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: DsSpacing.sm),
              // The field, typed into.
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: DsSpacing.md, vertical: DsSpacing.sm),
                decoration: BoxDecoration(
                  color: c.bgElevated,
                  borderRadius: DsRadius.brMd,
                  border: Border.all(
                      color: v < 0.44 ? c.brand : c.border, width: 1.4),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(Icons.edit_note_rounded,
                        size: 20, color: c.textMuted),
                    const SizedBox(width: DsSpacing.sm),
                    Expanded(
                      child: Text(
                        '${said.substring(0, shown)}${caret ? '|' : ''}',
                        style: t.bodyLarge
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              // What the app read from it, as the real sheet shows it.
              reveal(
                read,
                Padding(
                  padding: const EdgeInsets.only(top: DsSpacing.sm),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: DsSpacing.md, vertical: DsSpacing.sm),
                    decoration: BoxDecoration(
                      color: c.bgElevated,
                      borderRadius: DsRadius.brMd,
                      border: Border.all(color: c.border),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(Icons.north_east_rounded,
                            size: 18, color: c.expense),
                        const SizedBox(width: DsSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(l.stkEnvFood, style: t.titleSmall),
                              Text('$what · ${l.quickToday}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.bodySmall
                                      ?.copyWith(color: c.textMuted)),
                            ],
                          ),
                        ),
                        Text(amount,
                            style: t.titleSmall?.copyWith(
                                color: c.expense,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              ),
              // Save, pressed.
              reveal(
                read,
                Padding(
                  padding: const EdgeInsets.only(top: DsSpacing.sm),
                  child: Transform.scale(
                    scale: 1 - 0.05 * math.sin(press * math.pi),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: DsSpacing.sm + 2),
                      decoration: BoxDecoration(
                        color: Color.lerp(c.brand, Colors.black, 0.18 * math.sin(press * math.pi)),
                        borderRadius: DsRadius.brMd,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(Icons.check_rounded, size: 18, color: c.onBrand),
                          const SizedBox(width: 4),
                          Text(l.save,
                              style: t.labelLarge?.copyWith(
                                  color: c.onBrand,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // DGO, pleased: that is all it takes.
              reveal(
                happy,
                Padding(
                  padding: const EdgeInsets.only(top: DsSpacing.sm),
                  child: Row(
                    children: <Widget>[
                      Icon(Icons.check_circle_rounded,
                          size: 18, color: c.income),
                      const SizedBox(width: DsSpacing.xs),
                      Expanded(
                        child: Text(l.sgDemoDone,
                            style: t.labelLarge?.copyWith(
                                color: c.income,
                                fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A demo button: neutral with a coloured arrow, filling with its colour
/// as it is "pressed" (as the real ones do).
class _DemoButton extends StatelessWidget {
  const _DemoButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.fill,
  });

  final String label;
  final IconData icon;
  final Color color;
  final double fill;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final Color fg = Color.lerp(c.textPrimary, Colors.white, fill)!;
    return Transform.scale(
      scale: 1 - 0.04 * math.sin(fill * math.pi),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: DsSpacing.sm, vertical: DsSpacing.sm),
        decoration: BoxDecoration(
          color: Color.lerp(c.bgElevated, color, fill),
          borderRadius: DsRadius.brMd,
          border: Border.all(color: Color.lerp(c.border, color, fill)!),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, size: 18, color: Color.lerp(color, Colors.white, fill)),
            const SizedBox(width: 4),
            Flexible(
              child: Text(label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: t.labelLarge
                      ?.copyWith(color: fg, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

/// A short burst of confetti in the brand's colours, falling once.
class _Confetti extends StatefulWidget {
  const _Confetti();

  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200))
    ..forward();
  final List<_Bit> _bits = List<_Bit>.generate(70, (int i) {
    final math.Random r = math.Random(i * 7919);
    return _Bit(
      x: r.nextDouble(),
      drift: (r.nextDouble() - 0.5) * 0.3,
      delay: r.nextDouble() * 0.35,
      speed: 0.7 + r.nextDouble() * 0.6,
      spin: (r.nextDouble() - 0.5) * 14,
      size: 5 + r.nextDouble() * 6,
      color: i % 4,
    );
  });

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final List<Color> colors = <Color>[
      c.brand,
      c.income,
      const Color(0xFFF5B83D),
      const Color(0xFFEF6A8A),
    ];
    return CustomPaint(
      painter: _ConfettiPainter(_a, _bits, colors),
    );
  }
}

class _Bit {
  const _Bit({
    required this.x,
    required this.drift,
    required this.delay,
    required this.speed,
    required this.spin,
    required this.size,
    required this.color,
  });
  final double x, drift, delay, speed, spin, size;
  final int color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.a, this.bits, this.colors) : super(repaint: a);
  final Animation<double> a;
  final List<_Bit> bits;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    for (final _Bit b in bits) {
      final double t = ((a.value - b.delay) / (1 - b.delay)).clamp(0.0, 1.0);
      if (t <= 0 || t >= 1) continue;
      final double y = -20 + (size.height * 0.75) * t * b.speed;
      final double x = size.width * (b.x + b.drift * t) +
          math.sin(t * 9 + b.x * 6) * 10;
      final double fade = t > 0.75 ? (1 - t) / 0.25 : 1;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(b.spin * t);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset.zero, width: b.size, height: b.size * 0.55),
            const Radius.circular(1.5)),
        Paint()..color = colors[b.color].withValues(alpha: fade),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}

/// A thin bar of how far the tour has come (fills from the reading start).
class _Progress extends StatelessWidget {
  const _Progress({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return ClipRRect(
      borderRadius: DsRadius.brPill,
      child: SizedBox(
        height: 4,
        child: Stack(
          children: <Widget>[
            Positioned.fill(child: ColoredBox(color: c.surfaceMuted)),
            AnimatedFractionallySizedBox(
              duration: DsMotion.of(context, const Duration(milliseconds: 320)),
              curve: DsMotion.ease,
              alignment: AlignmentDirectional.centerStart,
              widthFactor: value.clamp(0.0, 1.0),
              heightFactor: 1,
              child: ColoredBox(color: c.brand),
            ),
          ],
        ),
      ),
    );
  }
}

/// The title and the explanation of a step, in the app's language. [wide]:
/// a computer or tablet, where the menu is the side bar, not the logo.
(String, String) guideStepText(AppLocalizations l, GuideStepId id,
        {bool wide = false}) =>
    switch (id) {
      GuideStepId.welcome => (l.sgTourWelcomeTitle, l.sgTourWelcomeBody),
      GuideStepId.dashboard => (l.sgTourDashboardTitle, l.sgTourHomeBody),
      GuideStepId.navigation => (
          l.sgTourNavTitle,
          wide ? l.sgTourNavBodyWide : l.sgTourNavBodyPhone
        ),
      GuideStepId.currency =>
        (l.sgTourCurrencyFirstTitle, l.sgTourCurrencyFirstBody),
      GuideStepId.tabs => (l.sgTourTabsTitle, l.sgTourTabsBody),
      GuideStepId.add => (l.sgTourAddTitle, l.sgTourAddBody),
      GuideStepId.shortcuts => (l.sgTourShortcutsTitle, l.sgTourShortcutsBody),
      GuideStepId.share => (l.sgTourShareTitle, l.sgTourShareBody),
      GuideStepId.done => (l.sgTourDoneTitle, l.sgTourDoneBody),
    };

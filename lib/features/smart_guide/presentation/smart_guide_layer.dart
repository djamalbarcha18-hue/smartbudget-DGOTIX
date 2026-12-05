import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/design_system/brand/dgotix_owl.dart';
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
                  repaint: _move,
                  hole: () => _holeAt(_move.value),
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
                      child: _GuideCard(index: shown),
                    ),
                  ),
                ),
              ),
            ),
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
    required this.dim,
    required this.ring,
  }) : super(repaint: repaint);

  final Rect? Function() hole;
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
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) =>
      old.dim != dim || old.ring != ring || old.hole != hole;
}

/// The explanation: where the step is in the tour, a title, a sentence or
/// two, and the buttons.
class _GuideCard extends ConsumerWidget {
  const _GuideCard({required this.index});

  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final SmartGuideController ctl = ref.read(smartGuideProvider.notifier);
    final GuideStep step = kSmartGuideSteps[index];
    final int total = kSmartGuideSteps.length;
    final bool first = index == 0;
    final bool last = index == total - 1;
    final (String title, String body) = guideStepText(l, step.id,
        wide: !context.isMobile);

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
              if (step.centered) ...<Widget>[
                const SizedBox(height: DsSpacing.sm),
                const Center(child: DgotixOwl(size: 64, smiling: true)),
              ],
              const SizedBox(height: DsSpacing.sm),
              Text(title,
                  style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: DsSpacing.xs + 2),
              Text(body,
                  style: t.bodyMedium?.copyWith(color: c.textMuted, height: 1.45)),
              const SizedBox(height: DsSpacing.md),
              _Progress(value: (index + 1) / total),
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
      GuideStepId.dashboard => (l.sgTourDashboardTitle, l.sgTourDashboardBody),
      GuideStepId.navigation => (
          l.sgTourNavTitle,
          wide ? l.sgTourNavBodyWide : l.sgTourNavBodyPhone
        ),
      GuideStepId.income => (l.sgTourIncomeTitle, l.sgTourIncomeBody),
      GuideStepId.expense => (l.sgTourExpenseTitle, l.sgTourExpenseBody),
      GuideStepId.budget => (l.sgTourBudgetTitle, l.sgTourBudgetBody),
      GuideStepId.goals => (l.sgTourGoalsTitle, l.sgTourGoalsBody),
      GuideStepId.reports => (l.sgTourReportsTitle, l.sgTourReportsBody),
      GuideStepId.currency => (l.sgTourCurrencyTitle, l.sgTourCurrencyBody),
      GuideStepId.done => (l.sgTourDoneTitle, l.sgTourDoneBody),
    };

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'package:smartbudget/design_system/notifications/app_notification_card.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';

/// Shows the notifications sent through [AppNotify], over every page,
/// sheet and dialog. Placed once, in `MaterialApp.builder`.
///
/// - At the top, below the status bar / notch (SafeArea), so the keyboard,
///   bottom sheets, the page's save buttons and the system navigation bar
///   stay free; small and centred (at most 480 wide on large screens).
/// - Slides down and fades in gently; leaves the same way. With "reduce
///   motion" on it only fades.
/// - Goes away by itself (3 s by default), with ✕, or by swiping it up.
///   Holding a finger on it pauses the timer.
class AppNotificationHost extends StatefulWidget {
  const AppNotificationHost({super.key, required this.child});

  final Widget child;

  @override
  State<AppNotificationHost> createState() => _AppNotificationHostState();
}

class _AppNotificationHostState extends State<AppNotificationHost>
    with SingleTickerProviderStateMixin {
  /// Enter / leave.
  late final AnimationController _show = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
    reverseDuration: const Duration(milliseconds: 220),
  );

  /// Closes the notification when its time is up (paused while touched).
  Timer? _timer;
  final Stopwatch _elapsed = Stopwatch();
  Duration _lifetime = Duration.zero;

  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _show,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  AppNotification? _shown;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    AppNotify.current.addListener(_onChange);
  }

  @override
  void dispose() {
    AppNotify.current.removeListener(_onChange);
    _timer?.cancel();
    _curve.dispose();
    _show.dispose();
    super.dispose();
  }

  bool get _reduced => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  void _onChange() {
    if (!mounted) return;
    // Asked for while a frame is being built: handled right after it.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _onChange());
      return;
    }
    final AppNotification? next = AppNotify.current.value;
    final AppNotification? shown = _shown;
    if (next?.id == shown?.id) return;
    if (_leaving) return; // the leave picks up the latest when done
    if (shown == null) {
      if (next != null) _present(next);
      return;
    }
    if (next != null && next.sameContentAs(shown)) {
      // Same message again: keep the card, restart its time.
      setState(() => _shown = next);
      _startLife(next);
      return;
    }
    _leave();
  }

  void _present(AppNotification n) {
    setState(() => _shown = n);
    _show.duration = Duration(milliseconds: _reduced ? 150 : 340);
    _show.forward(from: 0);
    _startLife(n);
  }

  void _startLife(AppNotification n) {
    Duration d = n.duration;
    // With a screen reader on, give time to hear it and reach the buttons.
    if (MediaQuery.maybeAccessibleNavigationOf(context) ?? false) d *= 2;
    _lifetime = d;
    _elapsed
      ..reset()
      ..start();
    _arm(d, n.id);
  }

  void _arm(Duration d, int id) {
    _timer?.cancel();
    _timer = Timer(d, () => AppNotify.dismiss(id));
  }

  void _stopLife() {
    _timer?.cancel();
    _timer = null;
    _elapsed.stop();
  }

  void _leave() {
    _leaving = true;
    _stopLife();
    _show.reverse().whenCompleteOrCancel(() {
      if (!mounted) return;
      _leaving = false;
      final AppNotification? latest = AppNotify.current.value;
      setState(() => _shown = null);
      if (latest != null) _present(latest);
    });
  }

  void _close() => AppNotify.dismiss(_shown?.id);

  /// Swiped away: already off screen, so no leave animation.
  void _swiped() {
    final int? id = _shown?.id;
    _stopLife();
    _show.value = 0;
    setState(() => _shown = null);
    AppNotify.dismiss(id);
    final AppNotification? latest = AppNotify.current.value;
    if (latest != null && latest.id != id) _present(latest);
  }

  void _pause() => _stopLife();

  void _resume() {
    final AppNotification? n = _shown;
    if (n == null || _leaving || _timer != null) return;
    Duration left = _lifetime - _elapsed.elapsed;
    // At least a moment more after letting go.
    const Duration atLeast = Duration(milliseconds: 1500);
    if (left < atLeast) left = atLeast;
    _elapsed.start();
    _arm(left, n.id);
  }

  @override
  Widget build(BuildContext context) {
    final AppNotification? n = _shown;
    return Stack(
      children: <Widget>[
        widget.child,
        if (n != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    DsSpacing.md, DsSpacing.sm, DsSpacing.md, 0),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: _animated(n),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _animated(AppNotification n) {
    final Animation<double> curve = _curve;
    Widget card = Listener(
      onPointerDown: (_) => _pause(),
      onPointerUp: (_) => _resume(),
      onPointerCancel: (_) => _resume(),
      child: Dismissible(
        key: ValueKey<int>(n.id),
        direction: DismissDirection.up,
        onDismissed: (_) => _swiped(),
        child: AppNotificationCard(
          notification: n,
          onClose: _close,
        ),
      ),
    );
    card = FadeTransition(opacity: curve, child: card);
    if (!_reduced) {
      card = SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, -0.35),
          end: Offset.zero,
        ).animate(curve),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.97, end: 1).animate(curve),
          child: card,
        ),
      );
    }
    return card;
  }
}

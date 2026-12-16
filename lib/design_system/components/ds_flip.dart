import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A card that turns over like a playing card, showing [back] behind
/// [front]. For moments that happen once (a reward revealed, a goal
/// reached), not for screens used every day.
///
/// The size is the front's; the back fills it. With [animateIn] and
/// [showBack] both set, it starts on the front and turns over just after
/// it appears. Without motion (the platform asks for less) it simply shows
/// the side asked for.
class DsFlip extends StatefulWidget {
  const DsFlip({
    super.key,
    required this.front,
    required this.back,
    required this.showBack,
    this.animateIn = false,
    this.duration = const Duration(milliseconds: 700),
    this.onFlipped,
  });

  final Widget front;
  final Widget back;
  final bool showBack;
  final bool animateIn;
  final Duration duration;

  /// Called once a turn to the back has finished.
  final VoidCallback? onFlipped;

  @override
  State<DsFlip> createState() => _DsFlipState();
}

class _DsFlipState extends State<DsFlip> with SingleTickerProviderStateMixin {
  // With animateIn, the first part of the run is a pause, so the turn is
  // seen once the card is there (no timer).
  static const Duration _beat = Duration(milliseconds: 350);
  late final AnimationController _a = AnimationController(
      vsync: this,
      duration: widget.animateIn ? widget.duration + _beat : widget.duration);
  late final double _wait = widget.animateIn
      ? _beat.inMilliseconds / (widget.duration + _beat).inMilliseconds
      : 0;

  @override
  void initState() {
    super.initState();
    _a.addStatusListener((AnimationStatus s) {
      if (s == AnimationStatus.completed) widget.onFlipped?.call();
    });
    if (widget.showBack && !widget.animateIn) _a.value = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.showBack && widget.animateIn && _a.value == 0 && !_a.isAnimating) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _a.value = 1;
        WidgetsBinding.instance
            .addPostFrameCallback((_) => widget.onFlipped?.call());
      } else {
        _a.forward();
      }
    }
  }

  @override
  void didUpdateWidget(DsFlip old) {
    super.didUpdateWidget(old);
    if (old.showBack == widget.showBack) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _a.value = widget.showBack ? 1 : 0;
    } else if (widget.showBack) {
      _a.forward();
    } else {
      _a.reverse();
    }
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _a,
      builder: (BuildContext context, Widget? _) {
        final double v = Curves.easeInOutCubic
            .transform(Interval(_wait, 1).transform(_a.value));
        final double angle = v * math.pi;
        final bool front = angle < math.pi / 2;
        // A little lift in the middle of the turn.
        final double lift = 1 + 0.06 * math.sin(angle);
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(angle)
            ..multiply(Matrix4.diagonal3Values(lift, lift, 1)),
          child: Stack(
            children: <Widget>[
              Visibility(
                visible: front,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: widget.front,
              ),
              if (!front)
                Positioned.fill(
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.rotationY(math.pi),
                    child: widget.back,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Remembers which once-only reveals have been shown on this device, so a
/// card turns over the first time only.
class SeenReveals {
  SeenReveals._();

  static const String _key = 'sb_seen_reveals_v1';

  /// Whether [id] has been revealed before; null when it can't be told.
  static Future<bool?> seen(String id) async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      return (p.getStringList(_key) ?? const <String>[]).contains(id);
    } catch (_) {
      return null;
    }
  }

  static Future<void> mark(String id) async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      final List<String> all = p.getStringList(_key) ?? <String>[];
      if (all.contains(id)) return;
      // Keep the list short: only the latest ones matter.
      all.add(id);
      await p.setStringList(
          _key, all.length > 200 ? all.sublist(all.length - 200) : all);
    } catch (_) {}
  }
}

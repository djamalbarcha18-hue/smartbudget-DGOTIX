import 'package:flutter/widgets.dart';

/// Calm motion: short, eased, once. Figures move from where they were to
/// where they are (from nothing the first time they show) and then stay;
/// nothing loops. With "reduce motion" on in the device's settings they
/// simply appear.
///
/// The one place for timing in the app: every animation picks one of these
/// durations and [ease], so a button, a menu and a page all move with the
/// same feel.
abstract final class DsMotion {
  /// A finger on a button or an icon (press feedback).
  static const Duration press = Duration(milliseconds: 170);

  /// A value changing (a figure, a tab); also an item becoming the active
  /// one (the glow and tint moving to it).
  static const Duration quick = Duration(milliseconds: 220);

  /// A card, a menu or a panel opening or closing.
  static const Duration panel = Duration(milliseconds: 260);

  /// One page giving way to another.
  static const Duration page = Duration(milliseconds: 300);

  /// A money figure counting from its old value to its new one.
  static const Duration count = Duration(milliseconds: 650);

  /// A ring or a bar drawing itself.
  static const Duration draw = Duration(milliseconds: 650);

  /// A chart moving to new data (another month, a filter).
  static const Duration chart = Duration(milliseconds: 750);

  static const Curve ease = Curves.easeOutCubic;

  /// Leaving: things already on screen go quickly, without overshoot.
  static const Curve exit = Curves.easeInCubic;

  /// True when the user asked the device for less motion.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [d], or nothing when motion is reduced.
  static Duration of(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;
}

/// Runs a start once, the first time the widget is on screen: a chart
/// further down a page draws itself when the user scrolls to it, not
/// unseen while the page loads.
mixin DsFirstSight<T extends StatefulWidget> on State<T> {
  final List<ScrollPosition> _watched = <ScrollPosition>[];
  VoidCallback? _onSight;
  bool _seen = false;

  /// True once the widget has been on screen (its start has run).
  bool get firstSeen => _seen;

  /// Calls [start] as soon as this widget is (partly) visible.
  void whenFirstSeen(VoidCallback start) {
    _onSight = start;
    _arm();
  }

  /// Runs the pending start now: the user is plainly looking at the widget
  /// (they tapped it, or chose something it shows).
  void seenNow() {
    final VoidCallback? start = _onSight;
    if (!mounted || start == null) return;
    _onSight = null;
    _seen = true;
    _stopWatching();
    start();
  }

  bool _armed = false;

  /// Looks again after the next frame. A widget can come into view with no
  /// scroll at all: a card above it shrinks or goes away once its data
  /// arrives, or the page it sits on is rebuilt. Scroll listeners alone
  /// miss that, and a chart stayed undrawn (an empty grey ring) until the
  /// next scroll. This only runs when a frame is drawn anyway, so an idle
  /// screen costs nothing.
  void _arm() {
    if (_armed) return;
    _armed = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _armed = false;
      _check();
    });
  }

  /// Every scroll this widget sits in, nearest first (a page view inside
  /// a page that scrolls down: both).
  List<ScrollableState> get _scrollables {
    final List<ScrollableState> out = <ScrollableState>[];
    ScrollableState? s = Scrollable.maybeOf(context);
    while (s != null) {
      out.add(s);
      s = Scrollable.maybeOf(s.context);
    }
    return out;
  }

  bool _visible(List<ScrollableState> scrollables) {
    final RenderObject? box = context.findRenderObject();
    if (!mounted || box is! RenderBox || !box.attached || !box.hasSize) {
      return false;
    }
    final Rect me = box.localToGlobal(Offset.zero) & box.size;
    Rect view =
        Offset.zero & (MediaQuery.maybeSizeOf(context) ?? const Size(1e5, 1e5));
    for (final ScrollableState s in scrollables) {
      final RenderObject? sBox = s.context.findRenderObject();
      if (sBox is RenderBox && sBox.hasSize) {
        view = view.intersect(sBox.localToGlobal(Offset.zero) & sBox.size);
      }
    }
    // A mark with no size yet counts by where it sits.
    return me.overlaps(view) || view.contains(me.center);
  }

  void _check() {
    if (!mounted || _onSight == null) return;
    final List<ScrollableState> scrollables = _scrollables;
    if (_visible(scrollables)) {
      final VoidCallback start = _onSight!;
      _onSight = null;
      _seen = true;
      _stopWatching();
      start();
      return;
    }
    for (final ScrollableState s in scrollables) {
      if (!_watched.contains(s.position)) {
        _watched.add(s.position..addListener(_check));
      }
    }
    _arm();
  }

  void _stopWatching() {
    for (final ScrollPosition p in _watched) {
      p.removeListener(_check);
    }
    _watched.clear();
  }

  @override
  void dispose() {
    _stopWatching();
    super.dispose();
  }
}

/// [value] eased in: from 0 when first on screen, then from the last value
/// to the new one. For rings and bars that fill (a score, a goal).
class DsEased extends StatefulWidget {
  const DsEased({
    super.key,
    required this.value,
    required this.builder,
    this.duration = DsMotion.draw,
  });

  final double value;
  final Widget Function(BuildContext context, double value) builder;
  final Duration duration;

  @override
  State<DsEased> createState() => _DsEasedState();
}

class _DsEasedState extends State<DsEased> with DsFirstSight<DsEased> {
  @override
  void initState() {
    super.initState();
    whenFirstSeen(() => setState(() {}));
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: firstSeen ? widget.value : 0),
      duration: DsMotion.of(context, widget.duration),
      curve: DsMotion.ease,
      builder: (BuildContext context, double v, _) =>
          widget.builder(context, v),
    );
  }
}

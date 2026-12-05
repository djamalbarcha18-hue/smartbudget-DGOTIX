import 'package:flutter/widgets.dart';

import 'package:smartbudget/features/smart_guide/domain/smart_guide.dart';

/// Marks a part of a real screen that a SmartGuide step can light up. It
/// only remembers where its child is: no rebuilds, no cost while no tour
/// runs, and the screen itself knows nothing of the tour.
class SmartGuideTarget extends StatefulWidget {
  const SmartGuideTarget({super.key, required this.anchor, required this.child});

  final GuideAnchor anchor;
  final Widget child;

  @override
  State<SmartGuideTarget> createState() => _SmartGuideTargetState();
}

class _SmartGuideTargetState extends State<SmartGuideTarget> {
  late GlobalKey _key = GlobalKey(debugLabel: 'guide-${widget.anchor.name}');

  @override
  void initState() {
    super.initState();
    SmartGuideAnchors._add(widget.anchor, _key);
  }

  @override
  void didUpdateWidget(SmartGuideTarget old) {
    super.didUpdateWidget(old);
    if (old.anchor != widget.anchor) {
      SmartGuideAnchors._remove(old.anchor, _key);
      _key = GlobalKey(debugLabel: 'guide-${widget.anchor.name}');
      SmartGuideAnchors._add(widget.anchor, _key);
    }
  }

  @override
  void dispose() {
    SmartGuideAnchors._remove(widget.anchor, _key);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: _key, child: widget.child);
}

/// The marked places now on screen.
abstract final class SmartGuideAnchors {
  static final Map<GuideAnchor, List<GlobalKey>> _keys =
      <GuideAnchor, List<GlobalKey>>{};

  static void _add(GuideAnchor a, GlobalKey k) =>
      (_keys[a] ??= <GlobalKey>[]).add(k);

  static void _remove(GuideAnchor a, GlobalKey k) => _keys[a]?.remove(k);

  /// The context of the first of [anchors] that is laid out, or null. The
  /// newest mark wins, so a page still leaving after a transition does not.
  static BuildContext? find(List<GuideAnchor> anchors) {
    for (final GuideAnchor a in anchors) {
      final List<GlobalKey> keys = _keys[a] ?? const <GlobalKey>[];
      // The newest first: the page just opened.
      for (final GlobalKey k in keys.reversed) {
        final BuildContext? ctx = k.currentContext;
        if (ctx == null || !ctx.mounted) continue;
        final RenderObject? ro = ctx.findRenderObject();
        if (ro is! RenderBox || !ro.attached || !ro.hasSize) continue;
        if (ro.size.isEmpty) continue;
        return ctx;
      }
    }
    return null;
  }
}

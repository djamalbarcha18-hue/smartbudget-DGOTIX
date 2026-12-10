import 'package:flutter/widgets.dart';

import 'package:smartbudget/design_system/motion/ds_motion.dart';

/// Shrinks [child] a little while a finger (or the mouse) is held on it and
/// lets it spring back on release: the "it heard me" feel of a tap.
///
/// It only listens to the pointer, so the tap itself still goes to the button
/// inside, and only this small box rebuilds. Nothing moves when the system
/// asks for less motion.
class PressScale extends StatefulWidget {
  const PressScale(
      {super.key, required this.child, this.scale = 0.92, this.enabled = true});

  final Widget child;

  /// Off (a disabled button): nothing moves, but the widget stays in the
  /// tree, so the button inside keeps its state when it is enabled again.
  final bool enabled;

  /// How small it gets while held (1 = no change).
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && !still && widget.enabled ? widget.scale : 1,
        // Quick in, a soft spring out.
        duration: _down ? DsMotion.press ~/ 2 : DsMotion.quick,
        curve: _down ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

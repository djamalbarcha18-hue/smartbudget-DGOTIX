import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/design_system/motion/ds_motion.dart';

/// A page of the app (inside the shell) that comes in softly: the new page
/// fades in while sliding a few pixels in the reading direction (from the
/// end side in Arabic, from the start side in English), and the old one
/// simply fades away underneath.
///
/// Only opacity and a translation move, so nothing is laid out again
/// during the transition. With "reduce motion" on in the device's settings
/// the page is simply there.
class DsPage<T> extends CustomTransitionPage<T> {
  const DsPage({required super.child, super.key})
      : super(
          transitionsBuilder: _transition,
          transitionDuration: DsMotion.page,
          reverseTransitionDuration: DsMotion.page,
        );

  /// How far the new page travels: a hint of direction, not a swipe.
  static const double _shift = 0.025;

  static Widget _transition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (DsMotion.reduced(context)) return child;
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final Animation<double> eased = CurvedAnimation(
      parent: animation,
      curve: DsMotion.ease,
      reverseCurve: DsMotion.exit,
    );
    return FadeTransition(
      opacity: eased,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(rtl ? -_shift : _shift, 0),
          end: Offset.zero,
        ).animate(eased),
        child: child,
      ),
    );
  }
}

import 'package:flutter/material.dart';

/// Lifts a bottom sheet's content above the on-screen keyboard.
///
/// It reads the keyboard's height from its own place in the tree, inside the
/// sheet. The page that opened the sheet can't tell: it sits in the shell's
/// Scaffold, which already took the keyboard's height away, so there it is
/// always zero and the keyboard covered what was being typed.
class AboveKeyboard extends StatelessWidget {
  const AboveKeyboard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: child,
      );
}

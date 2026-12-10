import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/design_system/motion/ds_active.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_glass.dart';

Widget _host(bool active) => MaterialApp(
      theme: ThemeData(extensions: const <ThemeExtension<dynamic>>[
        DsColors.dark,
        DsGlass.dark,
      ]),
      home: Scaffold(
        body: Center(
          child: DsActiveRing(
            active: active,
            child: const SizedBox(width: 40, height: 40),
          ),
        ),
      ),
    );

Color _ring(WidgetTester tester) {
  final Container box = tester.widget<Container>(find.descendant(
      of: find.byType(DsActiveRing), matching: find.byType(Container)));
  final BoxDecoration d = box.foregroundDecoration! as BoxDecoration;
  return (d.border! as Border).top.color;
}

void main() {
  testWidgets('an open button takes the blue ring, a closed one lets go',
      (WidgetTester tester) async {
    await tester.pumpWidget(_host(false));
    expect(_ring(tester).a, 0);
    await tester.pumpWidget(_host(true));
    await tester.pumpAndSettle();
    expect(_ring(tester).a, greaterThan(0.5));
    await tester.pumpWidget(_host(false));
    await tester.pumpAndSettle();
    expect(_ring(tester).a, 0);
  });
}

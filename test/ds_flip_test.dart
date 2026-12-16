import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartbudget/design_system/components/ds_flip.dart';

Widget _host(Widget child) => MaterialApp(
      home: Scaffold(body: Center(child: SizedBox(width: 200, child: child))),
    );

void main() {
  testWidgets('turns over to the back, and back again', (WidgetTester t) async {
    Widget flip(bool back) => _host(DsFlip(
          front: const SizedBox(height: 120, child: Text('front')),
          back: const Text('back'),
          showBack: back,
        ));
    await t.pumpWidget(flip(false));
    expect(find.text('front'), findsOneWidget);
    expect(find.text('back'), findsNothing);

    await t.pumpWidget(flip(true));
    await t.pumpAndSettle();
    expect(find.text('back'), findsOneWidget);
    // The front keeps the size, hidden.
    expect(t.getSize(find.byType(DsFlip)).height, 120);

    await t.pumpWidget(flip(false));
    await t.pumpAndSettle();
    expect(find.text('back'), findsNothing);
  });

  testWidgets('animateIn starts on the front, then turns over once',
      (WidgetTester t) async {
    int flipped = 0;
    await t.pumpWidget(_host(DsFlip(
      front: const SizedBox(height: 80, child: Text('lock')),
      back: const Text('gift'),
      showBack: true,
      animateIn: true,
      onFlipped: () => flipped++,
    )));
    expect(find.text('gift'), findsNothing);
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text('gift'), findsOneWidget);
    expect(flipped, 1);
  });

  test('a reveal is seen once', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    expect(await SeenReveals.seen('goal-done-1'), isFalse);
    await SeenReveals.mark('goal-done-1');
    expect(await SeenReveals.seen('goal-done-1'), isTrue);
    expect(await SeenReveals.seen('goal-done-2'), isFalse);
  });
}

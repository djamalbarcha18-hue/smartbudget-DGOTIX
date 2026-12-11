import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/budget/budget_alert.dart';
import 'package:smartbudget/design_system/components/budget_progress_bar.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';

const Color _green = Color(0xFF10B981);
const Color _orange = Color(0xFFF59E0B);
const Color _red = Color(0xFFEF4444);
const Color _darkRed = Color(0xFFB91C1C);
const Color _deepRed = Color(0xFF7F1D1D);

void main() {
  group('BudgetAlert thresholds', () {
    // Spent (minor units) of a 10 000 budget → expected colour.
    const Map<int, Color> boundaries = <int, Color>{
      0: _green,
      6900: _green, // 69%
      6999: _green, // 69.99%
      7000: _orange, // 70%
      8900: _orange, // 89%
      8999: _orange, // 89.99%
      9000: _red, // 90%
      9500: _red, // 95%
      9599: _red, // 95.99%
      9600: _darkRed, // 96%
      10000: _darkRed, // 100%
      10001: _deepRed, // 100.01%
      12000: _deepRed, // 120%
    };

    boundaries.forEach((int spent, Color expected) {
      test('${spent / 100}% → $expected (minor units)', () {
        expect(BudgetAlert.color(spent, 10000), expected);
      });
      test('${spent / 100}% → $expected (decimal amounts)', () {
        expect(BudgetAlert.color(spent / 100.0, 100.0), expected);
      });
    });

    test('percent form matches the table', () {
      expect(BudgetAlert.ofPercent(69), BudgetAlertLevel.normal);
      expect(BudgetAlert.ofPercent(69.99), BudgetAlertLevel.normal);
      expect(BudgetAlert.ofPercent(70), BudgetAlertLevel.approaching);
      expect(BudgetAlert.ofPercent(89), BudgetAlertLevel.approaching);
      expect(BudgetAlert.ofPercent(90), BudgetAlertLevel.warning);
      expect(BudgetAlert.ofPercent(95), BudgetAlertLevel.warning);
      expect(BudgetAlert.ofPercent(96), BudgetAlertLevel.critical);
      expect(BudgetAlert.ofPercent(100), BudgetAlertLevel.critical);
      expect(BudgetAlert.ofPercent(100.01), BudgetAlertLevel.exceeded);
      expect(BudgetAlert.ofPercent(120), BudgetAlertLevel.exceeded);
    });

    test('floating-point noise never crosses a threshold', () {
      // 0.7 * 100 and 0.57 * 100 are not exact in binary.
      expect(BudgetAlert.ofPercent(0.7 * 100), BudgetAlertLevel.approaching);
      expect(BudgetAlert.of(0.7, 1.0), BudgetAlertLevel.approaching);
      expect(BudgetAlert.of(0.9, 1.0), BudgetAlertLevel.warning);
      expect(BudgetAlert.of(0.96, 1.0), BudgetAlertLevel.critical);
      expect(BudgetAlert.of(1.0, 1.0), BudgetAlertLevel.critical);
      expect(BudgetAlert.of(0.1 + 0.2, 0.3), BudgetAlertLevel.critical);
    });
  });

  group('BudgetAlert safe inputs', () {
    test('zero, negative or missing budget is calm and empty', () {
      for (final num? budget in <num?>[0, -500, null, double.nan,
          double.infinity]) {
        expect(BudgetAlert.of(1000, budget), BudgetAlertLevel.normal,
            reason: '$budget');
        expect(BudgetAlert.fill(1000, budget), 0, reason: '$budget');
      }
    });

    test('zero, negative or missing spending is green and empty', () {
      for (final num? spent in <num?>[0, -300, null, double.nan]) {
        expect(BudgetAlert.of(spent, 10000), BudgetAlertLevel.normal,
            reason: '$spent');
        expect(BudgetAlert.fill(spent, 10000), 0, reason: '$spent');
      }
    });

    test('fill is the real share, capped at a full bar', () {
      expect(BudgetAlert.fill(2500, 10000), closeTo(0.25, 1e-12));
      expect(BudgetAlert.fill(10000, 10000), 1);
      expect(BudgetAlert.fill(25000, 10000), 1);
      expect(BudgetAlert.fill(double.infinity, 10000), 1);
      expect(BudgetAlert.of(double.infinity, 10000), BudgetAlertLevel.exceeded);
    });
  });

  group('BudgetProgressBar', () {
    Future<LinearProgressIndicator> pump(
        WidgetTester tester, int spent, int budget) async {
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(extensions: const <ThemeExtension<dynamic>>[
          DsColors.dark,
        ]),
        home: Scaffold(
          body: SizedBox(
              width: 200,
              child: BudgetProgressBar(spent: spent, budget: budget)),
        ),
      ));
      await tester.pumpAndSettle();
      return tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator));
    }

    Color colorOf(LinearProgressIndicator bar) =>
        (bar.valueColor! as AlwaysStoppedAnimation<Color>).value;

    testWidgets('over budget: full, deep red, no overflow', (WidgetTester t) async {
      final LinearProgressIndicator bar = await pump(t, 15000, 10000);
      expect(bar.value, 1);
      expect(colorOf(bar), _deepRed);
      expect(t.takeException(), isNull);
    });

    testWidgets('92%: standard red at its real share', (WidgetTester t) async {
      final LinearProgressIndicator bar = await pump(t, 9200, 10000);
      expect(bar.value, closeTo(0.92, 1e-9));
      expect(colorOf(bar), _red);
    });

    testWidgets('zero budget: empty bar, no error', (WidgetTester t) async {
      final LinearProgressIndicator bar = await pump(t, 500, 0);
      expect(bar.value, 0);
      expect(colorOf(bar), _green);
      expect(t.takeException(), isNull);
    });

    testWidgets('updates colour and fill when spending changes',
        (WidgetTester t) async {
      expect(colorOf(await pump(t, 5000, 10000)), _green);
      final LinearProgressIndicator bar = await pump(t, 9700, 10000);
      expect(colorOf(bar), _darkRed);
      expect(bar.value, closeTo(0.97, 1e-9));
    });
  });
}

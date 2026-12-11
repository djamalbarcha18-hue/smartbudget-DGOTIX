import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/budget/budget_alert.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/design_system/components/budget_progress_bar.dart';
import 'package:smartbudget/design_system/tokens/ds_budget_alert.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/budget/domain/budget_pace.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';

const BudgetAlertLevel _ok = BudgetAlertLevel.normal;
const BudgetAlertLevel _amber = BudgetAlertLevel.approaching;
const BudgetAlertLevel _red = BudgetAlertLevel.warning;
const BudgetAlertLevel _over = BudgetAlertLevel.exceeded;

const Map<String, DsColors> _themes = <String, DsColors>{
  'dark': DsColors.dark,
  'light': DsColors.light,
  'beige': DsColors.beige,
  'sage': DsColors.sage,
  'pomegranate': DsColors.pomegranate,
  'black': DsColors.black,
};

double _contrast(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double hi = la > lb ? la : lb;
  final double lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  group('BudgetAlert thresholds', () {
    // Spent (minor units) of a 10 000 budget → expected level.
    const Map<int, BudgetAlertLevel> boundaries = <int, BudgetAlertLevel>{
      0: _ok,
      6900: _ok, // 69%
      6999: _ok, // 69.99%
      7000: _amber, // 70%
      8900: _amber, // 89%
      8999: _amber, // 89.99%
      9000: _red, // 90%
      9500: _red, // 95%
      9600: _red, // 96%
      10000: _red, // 100%: the limit, not over it
      10001: _over, // 100.01%
      12000: _over, // 120%
    };

    boundaries.forEach((int spent, BudgetAlertLevel expected) {
      test('${spent / 100}% → ${expected.name}', () {
        expect(BudgetAlert.of(spent, 10000), expected); // minor units
        expect(BudgetAlert.of(spent / 100.0, 100.0), expected); // decimals
        expect(BudgetAlert.ofPercent(spent / 100.0), expected); // percent
      });
    });

    test('floating-point noise never crosses a threshold', () {
      expect(BudgetAlert.ofPercent(0.7 * 100), _amber);
      expect(BudgetAlert.of(0.7, 1.0), _amber);
      expect(BudgetAlert.of(0.9, 1.0), _red);
      expect(BudgetAlert.of(1.0, 1.0), _red);
      expect(BudgetAlert.of(0.1 + 0.2, 0.3), _red);
    });
  });

  group('BudgetAlert safe inputs', () {
    test('zero, negative or missing budget is calm and empty', () {
      for (final num? budget in <num?>[
        0,
        -500,
        null,
        double.nan,
        double.infinity
      ]) {
        expect(BudgetAlert.of(1000, budget), _ok, reason: '$budget');
        expect(BudgetAlert.fill(1000, budget), 0, reason: '$budget');
        expect(BudgetAlert.limitMark(1000, budget), isNull);
        expect(BudgetAlert.overPercent(1000, budget), isNull);
        expect(BudgetAlert.percent(1000, budget), isNull);
      }
    });

    test('zero, negative or missing spending is calm and empty', () {
      for (final num? spent in <num?>[0, -300, null, double.nan]) {
        expect(BudgetAlert.of(spent, 10000), _ok, reason: '$spent');
        expect(BudgetAlert.fill(spent, 10000), 0, reason: '$spent');
      }
    });

    test('fill is the real share, capped at a full bar', () {
      expect(BudgetAlert.fill(2500, 10000), closeTo(0.25, 1e-12));
      expect(BudgetAlert.fill(10000, 10000), 1);
      expect(BudgetAlert.fill(25000, 10000), 1);
      expect(BudgetAlert.of(double.infinity, 10000), _over);
    });

    test('over budget: where the budget ended and by how much', () {
      expect(BudgetAlert.limitMark(15000, 10000), closeTo(2 / 3, 1e-12));
      expect(BudgetAlert.limitMark(10000, 10000), isNull); // not over
      expect(BudgetAlert.overPercent(13500, 10000), 35);
      expect(BudgetAlert.overPercent(10001, 10000), 1); // never "+0%"
      expect(BudgetAlert.overPercent(30000, 10000), 200);
      expect(BudgetAlert.overPercent(9999, 10000), isNull);
      expect(BudgetAlert.percent(9200, 10000), 92);
    });
  });

  group('Theme colours', () {
    test('dark theme keeps the specified hex values', () {
      const DsColors c = DsColors.dark;
      expect(c.budgetAlert(_ok), const Color(0xFF10B981));
      expect(c.budgetAlert(_amber), const Color(0xFFF59E0B));
      expect(c.budgetAlert(_red), const Color(0xFFEF4444));
    });

    _themes.forEach((String name, DsColors c) {
      test('$name: four distinct levels, "over" clearly visible', () {
        final Set<Color> all = <Color>{
          for (final BudgetAlertLevel l in BudgetAlertLevel.values)
            c.budgetAlert(l),
        };
        expect(all.length, 4);
        final Color over = c.budgetAlert(_over);
        // Deeper than the warning red…
        expect(over.computeLuminance(),
            lessThan(c.budgetAlert(_red).computeLuminance()));
        // …yet still at least 3:1 against the card (WCAG, UI parts).
        expect(_contrast(over, c.bgElevated), greaterThanOrEqualTo(3.0),
            reason: '$name over-budget colour fades into the card');
      });
    });
  });

  group('BudgetPace', () {
    test('share of the month passed, only in that month', () {
      final DateTime d = DateTime(2026, 4, 15, 18);
      expect(BudgetPace.monthElapsed(2026, 4, d), 0.5);
      expect(BudgetPace.monthElapsed(2026, 3, d), isNull);
      expect(BudgetPace.monthElapsed(2025, 4, d), isNull);
      expect(BudgetPace.monthElapsed(2026, 2, DateTime(2026, 2, 28)), 1);
    });

    test('only steady day-to-day categories get the mark', () {
      expect(Catalog.steadySpending, contains('الطعام'));
      expect(Catalog.steadySpending, isNot(contains('السكن')));
      expect(Catalog.steadySpending, isNot(contains('الفواتير')));
      for (final String cat in Catalog.steadySpending) {
        expect(Catalog.expenseCategories, contains(cat));
      }
    });
  });

  group('Bell alerts use the same thresholds', () {
    List<AppAlert> alertsFor(int actual) => AlertEngine.build(
          plannedByCategory: const <String, int>{'الطعام': 10000},
          actualByCategory: <String, int>{'الطعام': actual},
          goals: const <Goal>[],
          yearSummary: const FinanceSummary(
            income: Money(0, 'DZD'),
            expense: Money(0, 'DZD'),
            net: Money(0, 'DZD'),
            savingsRate: 0,
            count: 0,
          ),
          currency: 'DZD',
          now: DateTime(2026, 6, 1),
        ).where((AppAlert a) =>
            a.kind == AlertKind.budgetNear ||
            a.kind == AlertKind.budgetOver).toList();

    test('89.99% none, 90–100% near, above 100% over', () {
      expect(alertsFor(8999), isEmpty);
      expect(alertsFor(9000).single.kind, AlertKind.budgetNear);
      expect(alertsFor(10000).single.kind, AlertKind.budgetNear);
      final AppAlert over = alertsFor(10001).single;
      expect(over.kind, AlertKind.budgetOver);
      expect(over.amount.minorUnits, 1);
    });
  });

  group('BudgetProgressBar', () {
    Future<LinearProgressIndicator> pump(WidgetTester tester, int spent,
        int budget,
        {double? pace,
        TextDirection dir = TextDirection.ltr,
        DsColors theme = DsColors.dark}) async {
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(extensions: <ThemeExtension<dynamic>>[theme]),
        home: Directionality(
          textDirection: dir,
          child: Scaffold(
            body: Center(
              child: SizedBox(
                  width: 200,
                  child: BudgetProgressBar(
                      spent: spent, budget: budget, pace: pace)),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      return tester.widget<LinearProgressIndicator>(
          find.byType(LinearProgressIndicator));
    }

    Color colorOf(LinearProgressIndicator bar) =>
        (bar.valueColor! as AlwaysStoppedAnimation<Color>).value;

    Finder marks() => find.descendant(
        of: find.byType(BudgetProgressBar),
        matching: find.byType(PositionedDirectional));

    testWidgets('over budget: full, deeper red, notch, no overflow',
        (WidgetTester t) async {
      final LinearProgressIndicator bar = await pump(t, 15000, 10000);
      expect(bar.value, 1);
      expect(colorOf(bar), DsColors.dark.budgetExceeded);
      expect(marks(), findsOneWidget); // where the budget ended
      expect(t.takeException(), isNull);
    });

    testWidgets('92%: warning red at its real share, read out as 92%',
        (WidgetTester t) async {
      final LinearProgressIndicator bar = await pump(t, 9200, 10000);
      expect(bar.value, closeTo(0.92, 1e-9));
      expect(colorOf(bar), const Color(0xFFEF4444));
      expect(bar.semanticsValue, '92%');
      expect(marks(), findsNothing);
    });

    testWidgets('takes the active theme colours', (WidgetTester t) async {
      final LinearProgressIndicator bar =
          await pump(t, 7500, 10000, theme: DsColors.beige);
      expect(colorOf(bar), DsColors.beige.warning);
    });

    testWidgets('today mark: shown mid-period, hidden once over',
        (WidgetTester t) async {
      await pump(t, 4000, 10000, pace: 0.5);
      expect(marks(), findsOneWidget);
      final Rect mark = t.getRect(marks());
      final Rect track = t.getRect(find.byType(LinearProgressIndicator));
      expect(mark.center.dx, closeTo(track.left + 100, 1.5));

      await pump(t, 4000, 10000, pace: 0.5, dir: TextDirection.rtl);
      expect(t.getRect(marks()).center.dx,
          closeTo(track.right - 100, 1.5)); // follows RTL like the fill

      await pump(t, 12000, 10000, pace: 0.5);
      expect(marks(), findsOneWidget); // only the budget notch
      await pump(t, 4000, 10000, pace: 1);
      expect(marks(), findsNothing); // month over: no "today"
    });

    testWidgets('zero budget: empty bar, no error', (WidgetTester t) async {
      final LinearProgressIndicator bar = await pump(t, 500, 0);
      expect(bar.value, 0);
      expect(t.takeException(), isNull);
    });

    testWidgets('updates colour and fill when spending changes',
        (WidgetTester t) async {
      expect(colorOf(await pump(t, 5000, 10000)), const Color(0xFF10B981));
      final LinearProgressIndicator bar = await pump(t, 9700, 10000);
      expect(colorOf(bar), const Color(0xFFEF4444));
      expect(bar.value, closeTo(0.97, 1e-9));
    });
  });
}

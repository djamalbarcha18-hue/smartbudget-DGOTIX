import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:smartbudget/design_system/components/category_bar_chart.dart';
import 'package:smartbudget/design_system/components/donut_chart.dart';
import 'package:smartbudget/design_system/motion/ds_motion.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_glass.dart';

Widget _host(Widget child, {bool reduce = false}) => MaterialApp(
      theme: ThemeData(extensions: const <ThemeExtension<dynamic>>[
        DsColors.light,
        DsGlass.light,
      ]),
      home: Builder(
        builder: (BuildContext context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
          child: Scaffold(body: Center(child: child)),
        ),
      ),
    );

Widget _progress(double v) => SizedBox(
      width: 200,
      child: DsEased(
        value: v,
        builder: (_, double x) => LinearProgressIndicator(value: x),
      ),
    );

double _bar(WidgetTester tester) =>
    tester.widget<LinearProgressIndicator>(
        find.byType(LinearProgressIndicator)).value!;

Widget _categories(double a) => SizedBox(
      width: 300,
      child: CategoryBarChart(
        segments: <DonutSegment>[
          DonutSegment(label: 'Food', value: a, color: Colors.orange),
          const DonutSegment(label: 'Rent', value: 100, color: Colors.red),
        ],
        total: a + 100,
      ),
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('a progress bar fills smoothly and ends on the real value',
      (WidgetTester tester) async {
    await tester.pumpWidget(_host(_progress(0.6)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(_bar(tester), inExclusiveRange(0, 0.6));
    await tester.pumpAndSettle();
    expect(_bar(tester), 0.6);
    // Saving more: from 0.6 up, not from empty.
    await tester.pumpWidget(_host(_progress(0.9)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_bar(tester), inExclusiveRange(0.6, 0.9));
    await tester.pumpAndSettle();
    expect(_bar(tester), 0.9);
  });

  testWidgets('"reduce motion" on: the bar is simply full to its value',
      (WidgetTester tester) async {
    await tester.pumpWidget(_host(_progress(0.4), reduce: true));
    await tester.pump();
    expect(_bar(tester), 0.4);
  });

  testWidgets('category bars grow once, then stay still',
      (WidgetTester tester) async {
    await tester.pumpWidget(_host(_categories(50)));
    await tester.pump();
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    // The same figures again: nothing moves.
    await tester.pumpWidget(_host(_categories(50)));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    expect(tester.takeException(), isNull);
  });

  test('timings stay inside the agreed ranges', () {
    bool within(Duration d, int lo, int hi) =>
        d.inMilliseconds >= lo && d.inMilliseconds <= hi;
    expect(within(DsMotion.press, 150, 200), isTrue);
    expect(within(DsMotion.quick, 200, 250), isTrue);
    expect(within(DsMotion.panel, 200, 300), isTrue);
    expect(within(DsMotion.page, 250, 350), isTrue);
    expect(within(DsMotion.count, 500, 800), isTrue);
    expect(within(DsMotion.chart, 600, 900), isTrue);
  });
}

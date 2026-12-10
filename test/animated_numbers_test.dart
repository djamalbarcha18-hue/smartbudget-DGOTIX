import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/design_system/components/kpi_card.dart';
import 'package:smartbudget/design_system/motion/ds_counting_text.dart';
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

Widget _figure(Money m) => DsCountingText(
      text: MoneyFormatter.format(m),
      count: DsCount.money(m),
    );

String _shown(WidgetTester tester) =>
    tester.widget<Text>(find.byType(Text)).data!;

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('counts up from zero, then shows the exact figure',
      (WidgetTester tester) async {
    const Money m = Money(123456, 'EUR');
    await tester.pumpWidget(_host(_figure(m)));
    await tester.pump(); // on screen: it starts
    await tester.pump(const Duration(milliseconds: 200));
    expect(_shown(tester), isNot(MoneyFormatter.format(m)));
    await tester.pumpAndSettle();
    expect(_shown(tester), MoneyFormatter.format(m));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a new value counts from the old one, not from zero',
      (WidgetTester tester) async {
    await tester.pumpWidget(_host(_figure(const Money(100000, 'EUR'))));
    await tester.pumpAndSettle();
    await tester.pumpWidget(_host(_figure(const Money(200000, 'EUR'))));
    await tester.pump(const Duration(milliseconds: 100));
    final String mid = _shown(tester);
    // Every step is written like a real amount: same symbol and decimals.
    expect(mid, startsWith(MoneyFormatter.format(const Money(0, 'EUR'))
        .substring(0, 3)));
    expect(mid, isNot(MoneyFormatter.format(const Money(0, 'EUR'))));
    await tester.pumpAndSettle();
    expect(_shown(tester), MoneyFormatter.format(const Money(200000, 'EUR')));
  });

  testWidgets('the same value again: no restart', (WidgetTester tester) async {
    await tester.pumpWidget(_host(_figure(const Money(5000, 'EUR'))));
    await tester.pumpAndSettle();
    await tester.pumpWidget(_host(_figure(const Money(5000, 'EUR'))));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
    expect(_shown(tester), MoneyFormatter.format(const Money(5000, 'EUR')));
  });

  testWidgets('"reduce motion" on: the figure is simply there',
      (WidgetTester tester) async {
    const Money m = Money(987654321, 'EUR');
    await tester.pumpWidget(_host(_figure(m), reduce: true));
    await tester.pump();
    expect(_shown(tester), MoneyFormatter.format(m));
  });

  testWidgets('another currency: shown at once, never counted across',
      (WidgetTester tester) async {
    await tester.pumpWidget(_host(_figure(const Money(100000, 'EUR'))));
    await tester.pumpAndSettle();
    await tester.pumpWidget(_host(_figure(const Money(900000, 'DZD'))));
    await tester.pump();
    expect(_shown(tester), MoneyFormatter.format(const Money(900000, 'DZD')));
  });

  for (final Money m in const <Money>[
    Money(0, 'EUR'),
    Money(-250075, 'EUR'),
    Money(99999999999, 'EUR'),
    Money(1500, 'JPY'),
    Money(123456, 'DZD'),
  ]) {
    testWidgets('settles exactly on ${m.minorUnits} ${m.currencyCode}',
        (WidgetTester tester) async {
      await tester.pumpWidget(_host(_figure(m)));
      await tester.pumpAndSettle();
      expect(_shown(tester), MoneyFormatter.format(m));
    });
  }

  testWidgets('a KPI card with a count ends on its value',
      (WidgetTester tester) async {
    const Money m = Money(250000, 'EUR');
    await tester.pumpWidget(_host(SizedBox(
      width: 260,
      child: KpiCard(
        label: 'Income',
        value: MoneyFormatter.format(m),
        count: DsCount.money(m),
      ),
    )));
    await tester.pumpAndSettle();
    expect(find.text(MoneyFormatter.format(m)), findsOneWidget);
  });

  testWidgets('a percentage counts and ends on the same text',
      (WidgetTester tester) async {
    await tester.pumpWidget(_host(DsCountingText(
      text: MoneyFormatter.percent(0.375),
      count: DsCount.percent(0.375),
    )));
    await tester.pumpAndSettle();
    expect(_shown(tester), MoneyFormatter.percent(0.375));
  });
}

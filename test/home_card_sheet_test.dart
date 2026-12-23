// The customise sheet: anyone tries the card, only PRO keeps it.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_glass.dart';
import 'package:smartbudget/features/billing/application/entitlement_controller.dart';
import 'package:smartbudget/features/billing/domain/plan.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';
import 'package:smartbudget/features/dashboard/application/dashboard_controller.dart';
import 'package:smartbudget/features/dashboard/application/home_card_prefs.dart';
import 'package:smartbudget/features/dashboard/presentation/home_card_sheet.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

const FinanceSummary _summary = FinanceSummary(
  income: Money(221576, 'USD'),
  expense: Money(160454, 'USD'),
  net: Money(61122, 'USD'),
  savingsRate: 0.276,
  count: 9,
);

Future<ProviderContainer> _open(WidgetTester tester, Plan plan) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final ProviderContainer c = ProviderContainer(overrides: <Override>[
    effectivePlanProvider.overrideWithValue(plan),
  ]);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: c,
    child: MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(extensions: const <ThemeExtension<dynamic>>[
        DsColors.light,
        DsGlass.light,
      ]),
      home: Scaffold(
        body: Builder(
            builder: (BuildContext context) => TextButton(
                onPressed: () => HomeCardSheet.show(
                    context, DashboardScope.month, _summary),
                child: const Text('open'))),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return c;
}

/// Ends the page and its background timers before the test does.
Future<void> _close(WidgetTester tester, ProviderContainer c) async {
  await tester.pumpWidget(const SizedBox());
  c.dispose();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('free: tries a style, saving opens the PRO sheet',
      (WidgetTester tester) async {
    final ProviderContainer c = await _open(tester, Plan.free);
    expect(find.text('PRO'), findsOneWidget);
    await tester.ensureVisible(find.text('Ring'));
    await tester.tap(find.text('Ring'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byType(UpgradeSheet), findsOneWidget);
    // The draft waits for the day the account has PRO.
    expect(c.read(homeCardPrefsProvider).style, HomeCardStyle.ring);
    await _close(tester, c);
  });

  testWidgets('PRO: saves and closes; the figures are under More options',
      (WidgetTester tester) async {
    final ProviderContainer c = await _open(tester, Plan.pro);
    expect(find.text('PRO'), findsNothing);
    final Finder list = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(find.text('More options'), 120,
        scrollable: list);
    expect(find.text('Small figures'), findsNothing);
    await tester.tap(find.text('More options'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Small figures'), 200,
        scrollable: list);
    expect(find.text('Small figures'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeCardSheet), findsNothing);
    expect(find.byType(UpgradeSheet), findsNothing);
    expect(c.read(homeCardPrefsProvider), HomeCardPrefs.defaults);
    await _close(tester, c);
  });
}

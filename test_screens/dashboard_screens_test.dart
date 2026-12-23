// ignore_for_file: invalid_use_of_visible_for_testing_member
// Screenshots of the balanced dashboard with sample data, for review before
// "publish". Not part of the normal test run (see screenshots.yml).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show debugDisableShadows;
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/features/billing/domain/plan.dart';
import 'package:smartbudget/features/billing/application/entitlement_controller.dart';
import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/l10n/latin_digits.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/theme/ds_theme.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/budget/application/budget_controller.dart';
import 'package:smartbudget/features/budget/domain/budget_target.dart';
import 'package:smartbudget/features/dashboard/presentation/dashboard_page.dart';
import 'package:smartbudget/features/goals/application/goals_controller.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/notifications/application/notifications_controller.dart';
import 'package:smartbudget/features/notifications/domain/notification_feed.dart';
import 'package:smartbudget/features/sync/application/data_loading.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

Future<void> _loadFonts() async {
  final List<dynamic> manifest = json.decode(
      await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final dynamic f in manifest) {
    final FontLoader loader = FontLoader(f['family'] as String);
    for (final dynamic a in f['fonts'] as List<dynamic>) {
      loader.addFont(rootBundle.load(a['asset'] as String));
    }
    await loader.load();
  }
}

ThemeData _theme(Locale locale, {required bool dark}) {
  final AppLang lang = locale.languageCode == 'ar' ? AppLang.ar : AppLang.en;
  final ThemeData t =
      dark ? DsTheme.dark(lang: lang) : DsTheme.light(lang: lang);
  return t.copyWith(
    textTheme: t.textTheme
        .apply(fontFamily: 'SbPlexArabic', fontFamilyFallback: <String>['SbInter']),
  );
}

List<Transaction> _txns() {
  final DateTime now = AppClock.now();
  DateTime d(int back) => DateTime(now.year, now.month, now.day - back);
  Transaction t(String id, int back, TransactionType type, String cat,
          int cents, String desc) =>
      Transaction(
        id: id,
        date: d(back),
        type: type,
        category: cat,
        amount: Money(cents, 'DZD'),
        description: desc,
        createdAt: d(back),
      );
  return <Transaction>[
    t('1', 0, TransactionType.expense, 'الطعام', 4530, ''),
    t('2', 1, TransactionType.income, 'عمل حر', 120000, ''),
    t('3', 2, TransactionType.expense, 'النقل', 1200, ''),
    t('4', 3, TransactionType.income, 'راتب أساسي', 101576, ''),
    t('5', 4, TransactionType.expense, 'الطعام', 40257, ''),
    t('6', 5, TransactionType.expense, 'السكن', 90000, ''),
    t('7', 6, TransactionType.expense, 'الفواتير', 24467, ''),
  ];
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    LatinDigits.enforce();
    await _loadFonts();
  });

  const int tab = 0;
  for (final String card in const <String>['premium|theme'])
  for (final Locale locale in const <Locale>[Locale('ar')]) {
    for (final bool dark in <bool>[card.startsWith('tiles')]) {
      final String name = 'dashboard_${card.replaceAll('|', '_')}';
      testWidgets(name, (WidgetTester tester) async {
        debugDisableShadows = false;
        addTearDown(() => debugDisableShadows = true);
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        // One home card style per shot: ar light premium (app colour),
        // ar dark ring, en light figures, en dark premium in gold.

        SharedPreferences.setMockInitialValues(<String, Object>{
          'sb_base_currency': 'DZD',
          'sb_home_card_guest': card,
        });
        final DateTime now = AppClock.now();
        await tester.pumpWidget(ProviderScope(
          overrides: <Override>[
            currentAccountIdProvider.overrideWithValue('preview'),
            firstCloudCopyPendingProvider.overrideWithValue(false),
            effectivePlanProvider.overrideWithValue(Plan.free),
            dashboardTabProvider.overrideWith((Ref ref) => tab),
            // One alert, to see how the Smart Focus line looks.
            // A high alert in light mode, a medium one in dark mode.
            notificationsProvider.overrideWith((Ref ref) => <FeedItem>[
                  FeedItem(
                      id: 'budget:preview',
                      alert: AppAlert(
                          kind: dark
                              ? AlertKind.budgetNear
                              : AlertKind.budgetOver,
                          severity: dark
                              ? AlertSeverity.medium
                              : AlertSeverity.high,
                          subject: 'الصحة',
                          amount: const Money(20518, 'DZD'),
                          ratio: 0.9,
                          route: '/budget')),
                ]),
            transactionsProvider.overrideWith(
                (Ref ref) => Stream<List<Transaction>>.value(_txns())),
            // English dark: no budget, to see the figure from the income.
            budgetsProvider.overrideWith((Ref ref) =>
                Stream<List<BudgetTarget>>.value(<BudgetTarget>[
                  if (!(dark && locale.languageCode == 'en'))
                  BudgetTarget(
                      id: 'b1',
                      year: now.year,
                      month: now.month,
                      category: 'الطعام',
                      planned: const Money(50000, 'DZD'),
                      createdAt: now),
                ])),
            goalsProvider.overrideWith((Ref ref) =>
                Stream<List<Goal>>.value(<Goal>[
                  Goal(
                      id: 'g1',
                      name: 'Car',
                      target: const Money(300000, 'DZD'),
                      saved: const Money(192000, 'DZD'),
                      createdAt: now),
                ])),
          ],
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: locale,
            localizationsDelegates: const <LocalizationsDelegate<Object>>[
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            theme: _theme(locale, dark: dark),
            home: const Scaffold(body: DashboardPage()),
          ),
        ));
        await tester.runAsync(() =>
            Future<void>.delayed(const Duration(milliseconds: 200)));
        await tester.pump(const Duration(seconds: 1));
        // A tiny scroll: the animated figures start once "seen" on screen.
        // From the page's edge, where nothing opens on a touch.
        await tester.dragFrom(const Offset(4, 400), const Offset(0, -2));
        await tester.pump(const Duration(seconds: 3));
        await tester.pump(const Duration(seconds: 3));
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/$name.png'));
        await tester.tap(find.text('PRO').first);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('أخضر الغابة'));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/dashboard_sheet.png'));
        await tester.tap(find.text('حفظ'));
        await tester.pumpAndSettle();
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/dashboard_save.png'));
        debugDisableShadows = true;
        if (tab < 9) return;
        // The customise sheet, once (Arabic, light).
        if (tab == 0 && locale.languageCode == 'ar' && !dark) {
          await tester.tap(find.byIcon(Icons.tune_rounded).first);
          await tester.pumpAndSettle();
          await expectLater(find.byType(MaterialApp),
              matchesGoldenFile('goldens/home_sheet_ar.png'));
        }
      });
    }
  }
}

// ignore_for_file: invalid_use_of_visible_for_testing_member
// Screenshots of the other pages in the Pro themes (Blush, Emerald Night),
// for review. Not part of the normal test run (screenshots.yml).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/l10n/latin_digits.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/ds_backdrop.dart';
import 'package:smartbudget/design_system/theme/ds_theme.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/budget/application/budget_controller.dart';
import 'package:smartbudget/features/budget/domain/budget_target.dart';
import 'package:smartbudget/features/billing/application/entitlement_controller.dart';
import 'package:smartbudget/features/billing/domain/plan.dart';
import 'package:smartbudget/features/billing/presentation/plans_page.dart';
import 'package:smartbudget/features/debts/application/debts_controller.dart';
import 'package:smartbudget/features/debts/domain/debt.dart';
import 'package:smartbudget/features/debts/presentation/debts_page.dart';
import 'package:smartbudget/features/financial_health/presentation/financial_health_page.dart';
import 'package:smartbudget/features/goals/presentation/goals_page.dart';
import 'package:smartbudget/features/monthly_budget/presentation/monthly_budget_page.dart';
import 'package:smartbudget/features/reports/presentation/reports_page.dart';
import 'package:smartbudget/features/settings/presentation/settings_page.dart';
import 'package:smartbudget/features/shell/nav_sidebar.dart';
import 'package:smartbudget/features/transactions/presentation/transactions_page.dart';
import 'package:smartbudget/features/wallets/presentation/wallets_page.dart';
import 'package:smartbudget/features/goals/application/goals_controller.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/notifications/application/notifications_controller.dart';
import 'package:smartbudget/features/notifications/presentation/notification_center.dart';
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
      dark ? DsTheme.emerald(lang: lang) : DsTheme.aurora(lang: lang);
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
        amount: Money(cents, 'EUR'),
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

  final Map<String, Widget Function()> pages = <String, Widget Function()>{
    'menu': () => Align(
          alignment: AlignmentDirectional.centerStart,
          child: NavSidebar(
              currentRoute: '/dashboard', onSelect: (_) {}, width: 288),
        ),
    'settings': () => const SettingsPage(),
    'settings_appearance': () =>
        const SettingsPage(area: SettingsArea.appearance),
    'transactions': () => const TransactionsPage(),
    'budget': () => const MonthlyBudgetPage(),
    'goals': () => const GoalsPage(),
    'reports': () => const ReportsPage(),
    'wallets': () => const WalletsPage(),
    'debts': () => const DebtsPage(),
    'health': () => const FinancialHealthPage(),
    'plans': () => const PlansPage(),
    'notifications': () => Padding(
          padding: const EdgeInsets.all(12),
          child: Align(
            alignment: Alignment.topCenter,
            child: NotificationCenterPanel(
              maxHeight: 720,
              onOpen: (_) {},
              onGo: (_) {},
              onMarkAllRead: () {},
              onPlans: () {},
            ),
          ),
        ),
  };

  for (final MapEntry<String, Widget Function()> page in pages.entries) {
    for (final bool dark in const <bool>[false, true]) {
      const Locale locale = Locale('ar');
      final String name = 'page_${dark ? 'blush' : 'aurora'}_${page.key}';
      testWidgets(name, (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        SharedPreferences.setMockInitialValues(<String, Object>{
          'sb_base_currency': 'EUR',
        });
        final DateTime now = AppClock.now();
        await tester.pumpWidget(ProviderScope(
          overrides: <Override>[
            currentAccountIdProvider.overrideWithValue('preview'),
            firstCloudCopyPendingProvider.overrideWithValue(false),
            effectivePlanProvider.overrideWithValue(Plan.pro),
            notificationsProvider.overrideWith((Ref ref) => <FeedItem>[
                  for (final (String cat, int cents) in <(String, int)>[
                    ('السكن', 226420),
                    ('الصحة', 285104),
                    ('النقل', 341367),
                  ])
                    FeedItem(
                        id: 'over:$cat',
                        alert: AppAlert(
                            kind: AlertKind.budgetOver,
                            severity: AlertSeverity.high,
                            subject: cat,
                            amount: Money(cents, 'EUR'),
                            ratio: 1.2,
                            route: '/budget')),
                  FeedItem(
                      id: 'near:food',
                      alert: AppAlert(
                          kind: AlertKind.budgetNear,
                          severity: AlertSeverity.medium,
                          subject: 'الطعام',
                          amount: const Money(18945, 'EUR'),
                          ratio: 0.9,
                          route: '/budget')),
                ]),
            transactionsProvider.overrideWith(
                (Ref ref) => Stream<List<Transaction>>.value(_txns())),
            debtsProvider.overrideWith(
                (Ref ref) => Stream<List<Debt>>.value(<Debt>[])),
            budgetsProvider.overrideWith((Ref ref) =>
                Stream<List<BudgetTarget>>.value(<BudgetTarget>[
                  BudgetTarget(
                      id: 'b1',
                      year: now.year,
                      month: now.month,
                      category: 'الطعام',
                      planned: const Money(50000, 'EUR'),
                      createdAt: now),
                ])),
            goalsProvider.overrideWith((Ref ref) =>
                Stream<List<Goal>>.value(<Goal>[
                  Goal(
                      id: 'g1',
                      name: 'سيارة',
                      target: const Money(300000, 'EUR'),
                      saved: const Money(192000, 'EUR'),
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
            home: Scaffold(
              backgroundColor: Colors.transparent,
              body: Stack(children: <Widget>[
                const Positioned.fill(child: DsBackdrop()),
                Positioned.fill(child: page.value()),
              ]),
            ),
          ),
        ));
        await tester.runAsync(() =>
            Future<void>.delayed(const Duration(milliseconds: 200)));
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 3));
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/$name.png'));
      });
    }
  }
}

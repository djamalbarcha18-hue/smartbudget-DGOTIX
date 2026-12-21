// ignore_for_file: invalid_use_of_visible_for_testing_member
// Pictures of the Ramadan page, its basket and its cards, for review before
// "publish". Run by the Screenshots workflow only.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/l10n/latin_digits.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/settings/islamic_features.dart';
import 'package:smartbudget/design_system/theme/ds_theme.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/budget/application/budget_controller.dart';
import 'package:smartbudget/features/monthly_budget/presentation/monthly_budget_page.dart';
import 'package:smartbudget/features/ramadan/application/ramadan_controller.dart';
import 'package:smartbudget/features/ramadan/domain/giving_baskets.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_basket.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_plan.dart';
import 'package:smartbudget/features/ramadan/presentation/basket_share.dart';
import 'package:smartbudget/features/ramadan/presentation/greeting_card.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_basket_page.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_page.dart';
import 'package:smartbudget/features/ramadan/presentation/season_home_card.dart';
import 'package:smartbudget/features/seasons/application/seasons_controller.dart';
import 'package:smartbudget/features/seasons/domain/season.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

class _Dzd extends BaseCurrencyController {
  @override
  String build() => 'DZD';
}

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

final DateTime _start = DateTime(2027, 2, 8);

/// Made-up prices, only to fill the pictures.
RamadanBasket _basket() {
  RamadanBasket b = RamadanBasket.start(BasketRegion.algeria);
  void set(String key, double q, int? da, BasketState s) => b = b.withItem(b
      .items
      .firstWhere((BasketItem i) => i.key == key)
      .copyWith(
          quantity: q, priceMinor: da == null ? null : da * 100, state: s));
  set('semolina', 2, 500, BasketState.need);
  set('frik', 1, 400, BasketState.need);
  set('dates', 2, 500, BasketState.need);
  set('oil', 1, 700, BasketState.bought);
  set('coffee', 1, 800, BasketState.need);
  set('sugar', 3, null, BasketState.need);
  set('spices', 1, null, BasketState.have);
  set('dish', 1, 200, BasketState.need);
  return b;
}

Future<ProviderContainer> _container(DateTime today,
    {bool plan = true, int eid = 0, bool budgets = false}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  IslamicFeatures.chosen.value = true;
  IslamicFeatures.enabled.value = true;
  final ProviderContainer c = ProviderContainer(overrides: <Override>[
    baseCurrencyProvider.overrideWith(_Dzd.new),
    seasonTodayProvider.overrideWithValue(today),
  ]);
  if (plan) {
    await c.read(seasonStoreProvider).upsert(SeasonPlan(
          id: 'r',
          kind: SeasonKind.ramadan,
          start: _start,
          end: RamadanMath.endOf(_start, 30),
          budget: Money(6000000 + eid, 'DZD'),
          saved: Money.zero('DZD'),
          createdAt: DateTime(2027, 1, 20),
          ramadan: RamadanDetails(
            shares: RamadanMath.split(6000000),
            categories: RamadanDetails.defaultCategories,
            included: const <String>{'pantry'},
            eid: eid,
            basket: _basket(),
            giving: GivingBaskets(
              count: 20,
              ready: 12,
              given: 5,
              fundMinor: 3000000,
              items: <BasketItem>[
                for (final (String k, double q, int da)
                    in const <(String, double, int)>[
                  ('semolina', 1, 1000),
                  ('oil', 1, 650),
                  ('sugar', 2, 100),
                  ('coffee', 1, 300),
                  ('tomato', 1, 150),
                  ('dates', 1, 200),
                ])
                  BasketItem(
                      key: k,
                      group: BasketGroup.food,
                      quantity: q,
                      priceMinor: da * 100),
              ],
            ),
          ),
        ));
    int n = 0;
    Future<void> spend(DateTime d, int da,
        {String? id, String cat = 'الطعام'}) async {
      if (d.isAfter(today)) return;
      await c.read(transactionActionsProvider).add(Transaction(
            id: id ?? 'x${n++}',
            date: d,
            type: TransactionType.expense,
            category: cat,
            amount: Money(da * 100, 'DZD'),
            createdAt: d,
          ));
    }

    await spend(DateTime(2027, 1, 28), 12000, id: 'pantry');
    await spend(DateTime(2027, 2, 9), 12000);
    await spend(DateTime(2027, 2, 13), 100, id: 'a-daily-qalb');
    await spend(DateTime(2027, 2, 15), 3400);
    await spend(DateTime(2027, 2, 16), 200, id: 'b-daily-zlabia');
    await spend(DateTime(2027, 2, 17), 120, id: 'c-daily-bread');
    await spend(DateTime(2027, 2, 17), 500);
    await spend(DateTime(2027, 2, 24), 11000);
    await spend(DateTime(2027, 3, 2), 9000);
    if (eid > 0) {
      await spend(DateTime(2027, 3, 3), 9500, cat: 'الملابس');
      await spend(DateTime(2027, 3, 10), 2500, cat: 'الهدايا');
    }
    if (budgets) {
      // The month's usual budgets, and a few everyday expenses beside
      // Ramadan's.
      await spend(DateTime(2027, 2, 3), 6000, cat: 'النقل');
      await spend(DateTime(2027, 2, 5), 18000, cat: 'السكن');
      for (final (String cat, double da) in const <(String, double)>[
        ('الطعام', 20000),
        ('النقل', 8000),
        ('السكن', 18000),
      ]) {
        await c.read(budgetActionsProvider).setPlanned(
            year: 2027, month: 2, category: cat, amount: da);
      }
      c.read(selectedYearProvider.notifier).state = 2027;
      c.read(selectedMonthProvider.notifier).state = 2;
      c.listen(budgetsProvider, (_, __) {});
    }
  }
  c.listen(transactionsProvider, (_, __) {});
  c.listen(seasonPlansProvider, (_, __) {});
  // Read before the test's fake clock starts, which can't finish it.
  c.listen(hiddenSeasonCardsProvider, (_, __) {});
  await Future<void>.delayed(const Duration(milliseconds: 50));
  await c.read(transactionsProvider.future);
  await c.read(seasonPlansProvider.future);
  return c;
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    LatinDigits.enforce();
    await _loadFonts();
  });

  Future<void> shot(WidgetTester tester, String name, DateTime today,
      Widget child,
      {bool plan = true,
      int eid = 0,
      bool budgets = false,
      bool settle = true,
      bool dark = false,
      double height = 2400,
      AppLang lang = AppLang.ar}) async {
    tester.view.physicalSize = Size(1170, height);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final ProviderContainer c =
        (await tester.runAsync(() =>
            _container(today, plan: plan, eid: eid, budgets: budgets)))!;
    addTearDown(c.dispose);
    final ThemeData t =
        dark ? DsTheme.dark(lang: lang) : DsTheme.light(lang: lang);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: Locale(lang.code),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: t.copyWith(
          textTheme: t.textTheme.apply(
              fontFamily: 'SbPlexArabic',
              fontFamilyFallback: <String>['SbInter']),
        ),
        home: Scaffold(body: SafeArea(child: child)),
      ),
    ));
    await tester.runAsync(() => precacheImage(
        const AssetImage('assets/brand/app-icon.png'),
        tester.element(find.byType(Scaffold))));
    await tester.runAsync(() => precacheImage(
        const AssetImage(GreetingCard.picture),
        tester.element(find.byType(Scaffold))));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      // A page with a running shimmer never settles: let it draw a while.
      for (int i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
    }
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/ramadan_$name.png'));
  }

  const Widget homeCard = Padding(
      padding: EdgeInsets.all(DsSpacing.lg),
      child: SingleChildScrollView(child: SeasonHomeCard()));

  testWidgets('home before', (WidgetTester t) =>
      shot(t, '1_home_before', DateTime(2027, 1, 18), homeCard,
          plan: false, height: 700));
  testWidgets('home during', (WidgetTester t) =>
      shot(t, '2_home_during', DateTime(2027, 2, 17), homeCard, height: 700));
  testWidgets('home after: Eid al-Adha', (WidgetTester t) =>
      shot(t, '3_home_adha', DateTime(2027, 4, 25), homeCard, height: 700));
  testWidgets('setup', (WidgetTester t) =>
      shot(t, '4_setup', DateTime(2027, 1, 25), const RamadanPage(),
          plan: false, height: 3000));
  testWidgets('setup, total typed', (WidgetTester t) async {
    await shot(t, '18_setup_blank', DateTime(2027, 1, 25), const RamadanPage(),
        plan: false, height: 2400);
    await t.enterText(
        find.byKey(const ValueKey<String>('ramadan-total')), '70000');
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/ramadan_19_setup_total.png'));
  });
  testWidgets('before Ramadan', (WidgetTester t) =>
      shot(t, '20_before', DateTime(2027, 1, 25), const RamadanPage(),
          height: 2400));
  testWidgets('day 10', (WidgetTester t) =>
      shot(t, '5_day10', DateTime(2027, 2, 17), const RamadanPage(),
          height: 3900));
  testWidgets('day 10 dark', (WidgetTester t) =>
      shot(t, '6_day10_dark', DateTime(2027, 2, 17), const RamadanPage(),
          dark: true, height: 3900));
  testWidgets('last week', (WidgetTester t) =>
      shot(t, '7_day25', DateTime(2027, 3, 4), const RamadanPage(),
          height: 4500));
  testWidgets('result', (WidgetTester t) =>
      shot(t, '8_result', DateTime(2027, 3, 11), const RamadanPage(),
          height: 3000));
  testWidgets('result with Eid money', (WidgetTester t) =>
      shot(t, '30_result_eid', DateTime(2027, 3, 13), const RamadanPage(),
          eid: 1500000, height: 4200));
  testWidgets('last week with Eid money', (WidgetTester t) =>
      shot(t, '31_day25_eid', DateTime(2027, 3, 4), const RamadanPage(),
          eid: 1500000, height: 4700));
  testWidgets('monthly budget, Ramadan line', (WidgetTester t) =>
      shot(t, '32_budget_line', DateTime(2027, 2, 17),
          const MonthlyBudgetPage(),
          budgets: true, settle: false, height: 3600));
  testWidgets('monthly budget, Ramadan line, English', (WidgetTester t) =>
      shot(t, '33_budget_line_en', DateTime(2027, 2, 17),
          const MonthlyBudgetPage(),
          budgets: true, settle: false, height: 3600, lang: AppLang.en));
  testWidgets('basket', (WidgetTester t) =>
      shot(t, '9_basket', DateTime(2027, 1, 25), const RamadanBasketPage(),
          height: 5400));
  testWidgets('basket: a price, then all recorded', (WidgetTester t) async {
    await shot(t, '21_basket_some', DateTime(2027, 2, 17),
        const RamadanBasketPage(), height: 4800);
    await t.tap(find.text('فريك'));
    await t.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/ramadan_22_basket_price.png'));
    await t.tap(find.text('التالي'));
    await t.pumpAndSettle();
    await t.tap(find.text('حفظ'));
    await t.pumpAndSettle();
    final ProviderContainer c =
        ProviderScope.containerOf(t.element(find.byType(RamadanBasketPage)));
    await t.runAsync(() async {
      final RamadanActions a = c.read(ramadanActionsProvider);
      await a.updateBasket(
          'r',
          BasketRegion.algeria,
          (RamadanBasket b) => b.withItems(<BasketItem>[
                for (final BasketItem i in b.items)
                  i.state == BasketState.have
                      ? i
                      : i.copyWith(state: BasketState.bought),
              ]));
      final SeasonPlan p = (await c.read(seasonStoreProvider).all()).single;
      await a.recordPurchases(p, description: 'قفة رمضان');
      await a.recordPurchases(p,
          description: 'قفة رمضان', receiptMinor: 650000);
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await t.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/ramadan_23_basket_recorded.png'));
  });
  testWidgets('basket: ways to send it', (WidgetTester t) async {
    await shot(t, '24_basket_send_from', DateTime(2027, 2, 17),
        const RamadanBasketPage(), height: 2532);
    await t.tap(find.text('أرسل القفة للعائلة'));
    await t.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/ramadan_25_basket_send.png'));
  });
  testWidgets('baskets to give', (WidgetTester t) =>
      shot(t, '15_giving', DateTime(2027, 1, 30),
          const RamadanBasketPage(giving: true), height: 4200));
  testWidgets('home, basket time', (WidgetTester t) =>
      shot(t, '16_home_basket', DateTime(2027, 1, 28), homeCard, height: 800));
  testWidgets('home, basket time, no plan', (WidgetTester t) =>
      shot(t, '17_home_basket_new', DateTime(2027, 1, 28), homeCard,
          plan: false, height: 700));
  testWidgets('home, Ramadan coming', (WidgetTester t) =>
      shot(t, '11_home_greeting', DateTime(2027, 2, 6), homeCard, height: 800));
  testWidgets('home, Eid', (WidgetTester t) =>
      shot(t, '12_home_eid', DateTime(2027, 3, 10), homeCard, height: 800));
  for (final Greeting g in Greeting.values) {
    testWidgets('greeting ${g.name}', (WidgetTester t) =>
        shot(t, '13_card_${g.name}', DateTime(2027, 2, 6),
            Center(child: GreetingCard(greeting: g)),
            height: 1500));
    testWidgets('greeting ${g.name} in French', (WidgetTester t) =>
        shot(t, '14_card_${g.name}_fr', DateTime(2027, 2, 6),
            Center(child: GreetingCard(greeting: g)),
            height: 1500, lang: AppLang.fr));
  }
  testWidgets('share card, all bought', (WidgetTester t) {
    final RamadanBasket b = _basket();
    return shot(
        t,
        '18_share_bought',
        DateTime(2027, 2, 17),
        SingleChildScrollView(
          child: Center(
            child: BasketShareCard(
                basket: b.withItems(<BasketItem>[
                  for (final BasketItem i in b.items)
                    i.copyWith(state: BasketState.bought),
                ]).toSend,
                currency: 'DZD',
                prices: true,
                title: 'قفة رمضان: تم الشراء'),
          ),
        ),
        height: 4500);
  });
  testWidgets('share card', (WidgetTester t) =>
      shot(
          t,
          '10_share',
          DateTime(2027, 1, 25),
          SingleChildScrollView(
            child: Center(
              child: BasketShareCard(
                  basket: _basket(), currency: 'DZD', prices: true),
            ),
          ),
          height: 4500));
}

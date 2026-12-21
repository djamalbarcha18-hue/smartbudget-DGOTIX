import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/money/centimes.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/settings/islamic_features.dart';
import 'package:smartbudget/features/ramadan/application/ramadan_controller.dart';
import 'package:smartbudget/features/ramadan/domain/giving_baskets.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_basket.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_menu.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_plan.dart';
import 'package:smartbudget/features/ramadan/domain/season_slot.dart';
import 'package:smartbudget/features/ramadan/presentation/basket_share.dart';
import 'package:smartbudget/features/ramadan/presentation/greeting_card.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_basket_page.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_page.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_text.dart';
import 'package:smartbudget/features/ramadan/presentation/season_home_card.dart';
import 'package:smartbudget/features/seasons/application/seasons_controller.dart';
import 'package:smartbudget/features/seasons/domain/season.dart';
import 'package:smartbudget/features/seasons/domain/season_alerts.dart';
import 'package:smartbudget/features/shell/nav_destinations.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/design_system/theme/ds_theme.dart';

final DateTime _start = DateTime(2027, 2, 8);
int _da(int v) => v * 100;

SeasonPlan _plan({RamadanDetails? details, int days = 30}) {
  final RamadanDetails d = details ??
      RamadanDetails(
        shares: RamadanMath.split(_da(60000)),
        categories: RamadanDetails.defaultCategories,
      );
  return SeasonPlan(
    id: 'r',
    kind: SeasonKind.ramadan,
    start: _start,
    end: RamadanMath.endOf(_start, days),
    budget: Money(_da(60000), 'DZD'),
    saved: Money.zero('DZD'),
    createdAt: DateTime(2027, 1, 20),
    ramadan: d,
  );
}

int _n = 0;
Transaction _tx(DateTime d, int da, {String cat = 'الطعام', String? id}) =>
    Transaction(
      id: id ?? 't${_n++}',
      date: d,
      type: TransactionType.expense,
      category: cat,
      amount: Money(_da(da), 'DZD'),
      createdAt: d,
    );

class _Dzd extends BaseCurrencyController {
  @override
  String build() => 'DZD';
}

ProviderContainer _container(DateTime today) =>
    ProviderContainer(overrides: <Override>[
      baseCurrencyProvider.overrideWith(_Dzd.new),
      seasonTodayProvider.overrideWithValue(today),
    ]);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    IslamicFeatures.enabled.value = true;
    IslamicFeatures.chosen.value = true;
  });

  group('the figures', () {
    test('the suggested split adds up to the total', () {
      expect(RamadanMath.split(_da(60000)),
          <int>[_da(12000), _da(13200), _da(9600), _da(10800), _da(14400)]);
      for (final int total in <int>[1, 99, 100003]) {
        for (int from = 0; from < 5; from++) {
          final List<int> s = RamadanMath.split(total, from: from);
          expect(s.fold(0, (int a, int b) => a + b), total);
          expect(s.take(from), everyElement(0));
        }
      }
    });

    test('changing the total or one stage keeps the sum', () {
      final List<int> s = RamadanMath.split(1000);
      expect(RamadanMath.rescale(s, 2000)!.fold(0, (int a, int b) => a + b),
          2000);
      final List<int> kept = RamadanMath.rescale(s, 2000, from: 2)!;
      expect(kept.take(2), s.take(2));
      expect(RamadanMath.rescale(s, 10, from: 2), isNull);
      final List<int> one = RamadanMath.withShare(s, 1, 500)!;
      expect(one[1], 500);
      expect(one.fold(0, (int a, int b) => a + b), 1000);
      expect(RamadanMath.withShare(s, 1, 5000), isNull);
    });

    test('available today: the worked example (800 DA)', () {
      final RamadanReport r = RamadanReport.of(
          _plan(),
          _plan().ramadan!,
          <Transaction>[
            _tx(DateTime(2027, 2, 10), 12100),
            _tx(DateTime(2027, 2, 15), 3600),
            _tx(DateTime(2027, 2, 17, 18, 30), 620),
          ],
          DateTime(2027, 2, 17));
      expect(r.day, 10);
      // 12,000 of the pantry unspent, so carried too: take it out first.
      final SeasonPlan p = _plan(
          details: _plan().ramadan!.copyWith(included: <String>{'pantry'}));
      final RamadanReport x = RamadanReport.of(
          p,
          p.ramadan!,
          <Transaction>[
            _tx(DateTime(2027, 1, 25), 12000, id: 'pantry'),
            _tx(DateTime(2027, 2, 10), 12100),
            _tx(DateTime(2027, 2, 15), 3600),
            _tx(DateTime(2027, 2, 17, 18, 30), 620),
          ],
          DateTime(2027, 2, 17));
      expect(x.stages[2].budget, _da(10700));
      expect(x.spentToday, _da(620));
      expect(x.available, _da(800));
    });

    test('over today, and a week used up', () {
      final SeasonPlan p = _plan(
          details: RamadanDetails(
              shares: <int>[0, 7000, 7000, 7000, 9000],
              categories: const <String>['الطعام']));
      RamadanReport at(int minor) => RamadanReport.of(
          p,
          p.ramadan!,
          <Transaction>[_tx(_start, minor ~/ 100)],
          minor == 7000 ? DateTime(2027, 2, 9) : _start);
      expect(at(1500).available, -500);
      expect(at(7000).exhausted, isTrue);
      expect(at(7000).available, isNull);
    });

    test('what counts: categories, days, and the user’s own choices', () {
      final SeasonPlan p = _plan();
      final RamadanDetails d = p.ramadan!;
      expect(RamadanReport.counts(p, d, _tx(_start, 1)), isTrue);
      expect(RamadanReport.counts(p, d, _tx(_start, 1, cat: 'السكن')), isFalse);
      expect(RamadanReport.counts(p, d, _tx(DateTime(2027, 2, 7), 1)), isFalse);
      // The third day of Eid is in, the next one isn't.
      expect(RamadanReport.counts(p, d, _tx(DateTime(2027, 3, 12), 1)), isTrue);
      expect(
          RamadanReport.counts(p, d, _tx(DateTime(2027, 3, 13), 1)), isFalse);
      final Transaction rent = _tx(_start, 1, cat: 'السكن', id: 'x');
      expect(
          RamadanReport.counts(
              p, d.copyWith(included: <String>{'x'}), rent),
          isTrue);
      expect(
          RamadanReport.counts(p, d.copyWith(excluded: <String>{'y'}),
              _tx(_start, 1, id: 'y')),
          isFalse);
    });

    test('29 days: the last week is a day shorter and Eid comes earlier', () {
      final SeasonPlan p = _plan(days: 29);
      expect(RamadanMath.daysOf(p.start, p.end), 29);
      final RamadanReport last = RamadanReport.of(
          p, p.ramadan!, const <Transaction>[], DateTime(2027, 3, 8));
      expect(last.current, 4);
      expect(last.available, last.stages[4].budget);
      expect(
          RamadanReport.of(p, p.ramadan!, const <Transaction>[],
                  DateTime(2027, 3, 9))
              .ended,
          isTrue);
    });

    test('the plan and its basket survive saving', () {
      final SeasonPlan p = _plan(
          details: _plan().ramadan!.copyWith(
                included: <String>{'a'},
                dailyPrices: <String, int>{'bread': 1500},
                ownDaily: <String, String>{'ownx': 'بوراك'},
                basket: RamadanBasket.start(BasketRegion.algeria).withItem(
                    const BasketItem(
                        key: 'oil',
                        group: BasketGroup.food,
                        quantity: 2.5,
                        priceMinor: 70000,
                        state: BasketState.bought,
                        txnId: 't')),
              ));
      final SeasonPlan q = SeasonPlan.fromJson(p.toJson());
      expect(q.toJson(), p.toJson());
      final BasketItem oil = q.ramadan!.basket!.items
          .firstWhere((BasketItem i) => i.key == 'oil');
      expect(oil.totalMinor, 175000);
      // A plan of the older kind still reads.
      expect(SeasonPlan.fromJson(p.toJson()..remove('ramadan')).ramadan, isNull);
    });

    test('it is a budget to spend: no "set aside" alert', () {
      expect(SeasonAlerts.build(<SeasonPlan>[_plan()], DateTime(2027, 1, 25)),
          isEmpty);
    });
  });

  test('a daily figure has no stray cents', () {
    final SeasonPlan p = _plan(
        details: RamadanDetails(
            shares: <int>[0, _da(10000), 0, 0, _da(50000)],
            categories: const <String>['الطعام']));
    final RamadanReport r =
        RamadanReport.of(p, p.ramadan!, const <Transaction>[], _start);
    expect(r.available, _da(1428)); // 10,000 / 7 = 1,428.57
  });

  group('when it shows', () {
    RamadanPhase? on(int m, int d) =>
        RamadanMoment.of(const <SeasonPlan>[], DateTime(2027, m, d)).phase;

    test('from 18 January to a week after Eid begins, then gone', () {
      expect(on(1, 17), isNull);
      expect(on(1, 18), RamadanPhase.before);
      expect(on(2, 7), RamadanPhase.before);
      expect(on(2, 8), RamadanPhase.during);
      expect(on(3, 9), RamadanPhase.during);
      expect(on(3, 10), RamadanPhase.after);
      expect(on(3, 16), RamadanPhase.after);
      expect(on(3, 17), RamadanPhase.next);
      expect(on(3, 31), isNull);
      expect(RamadanMenu.visibleOn(DateTime(2027, 1, 17)), isFalse);
      expect(RamadanMenu.visibleOn(DateTime(2027, 1, 18)), isTrue);
      expect(RamadanMenu.visibleOn(DateTime(2027, 3, 16)), isTrue);
      expect(RamadanMenu.visibleOn(DateTime(2027, 3, 17)), isFalse);
    });

    test('a first day moved by the user moves the season', () {
      final SeasonPlan p = _plan().copyWith(
          start: DateTime(2027, 2, 9),
          end: RamadanMath.endOf(DateTime(2027, 2, 9), 29));
      final RamadanMoment m =
          RamadanMoment.of(<SeasonPlan>[p], DateTime(2027, 2, 8));
      expect(m.phase, RamadanPhase.before);
      expect(m.plan?.id, 'r');
    });

    SeasonSlot? slot(DateTime d,
            {bool islamic = true,
            bool chosen = true,
            List<SeasonPlan> plans = const <SeasonPlan>[],
            Set<String> hidden = const <String>{}}) =>
        SeasonSlot.pick(
            plans: plans,
            today: d,
            islamic: islamic,
            islamicChosen: chosen,
            hidden: hidden);

    test('the home place goes round the year', () {
      expect(slot(DateTime(2027, 1, 10)), isNull);
      expect(slot(DateTime(2027, 1, 20)), isA<RamadanSlot>());
      expect(slot(DateTime(2027, 3, 13)), isNull); // no plan, no result
      expect(slot(DateTime(2027, 3, 13), plans: <SeasonPlan>[_plan()]),
          isA<RamadanSlot>());
      expect(
          (slot(DateTime(2027, 5, 1))! as OtherSeasonSlot).kind,
          SeasonKind.eidAdha);
      expect((slot(DateTime(2027, 6, 20))! as OtherSeasonSlot).kind,
          SeasonKind.summer);
      expect((slot(DateTime(2027, 8, 10))! as OtherSeasonSlot).kind,
          SeasonKind.schoolStart);
    });

    test('the Eid greeting: its three days, with or without a plan', () {
      for (final List<SeasonPlan> plans in <List<SeasonPlan>>[
        const <SeasonPlan>[],
        <SeasonPlan>[_plan()],
      ]) {
        expect(slot(DateTime(2027, 3, 9), plans: plans), isNot(isA<EidSlot>()));
        for (int d = 10; d <= 12; d++) {
          expect(slot(DateTime(2027, 3, d), plans: plans), isA<EidSlot>());
        }
        expect(
            slot(DateTime(2027, 3, 13), plans: plans), isNot(isA<EidSlot>()));
      }
      // Closed: the result takes the place back.
      expect(
          slot(DateTime(2027, 3, 10),
              plans: <SeasonPlan>[_plan()], hidden: <String>{'eid-2027'}),
          isA<RamadanSlot>());
      // Seen after 29 days: Eid is a day earlier.
      expect(
          slot(DateTime(2027, 3, 9), plans: <SeasonPlan>[_plan(days: 29)]),
          isA<EidSlot>());
    });

    test('the Ramadan greeting: three days before it and its first day', () {
      bool on(int d) =>
          RamadanMoment.greets(_start, DateTime(2027, 2, d));
      expect(<bool>[for (int d = 4; d <= 9; d++) on(d)],
          <bool>[false, true, true, true, true, false]);
    });

    test('the code in the greeting picture leads to the app’s address', () {
      expect(GreetingCard.codeUrl, AppConfig.appShareUrl);
    });

    test('the greeting letters are a font the app can read', () {
      final List<int> head =
          File('assets/fonts/ruqaa/ArefRuqaa-Greetings.ttf')
              .readAsBytesSync()
              .take(4)
              .toList();
      expect(head, <int>[0, 1, 0, 0]);
    });

    test('a link goes with the invitation, never with the Eid greeting', () {
      for (final AppLang g in AppLang.offered) {
        final RamadanText r = RamadanText(g);
        expect(greetingMessage(r, Greeting.ramadan), contains('https://'));
        expect(greetingMessage(r, Greeting.eid), isNot(contains('http')));
      }
    });

    test('nothing of Ramadan with the Islamic features off', () {
      for (int i = 0; i < 365; i++) {
        final SeasonSlot? s =
            slot(addDays(DateTime(2027), i), islamic: false);
        expect(s is RamadanSlot || s is AskIslamicSlot || s is EidSlot,
            isFalse);
        if (s is OtherSeasonSlot) expect(s.kind, isNot(SeasonKind.eidAdha));
      }
      IslamicFeatures.enabled.value = false;
      expect(RamadanMenu.visible, isFalse);
      expect(
          AppNav.destinations
              .any((NavDestination d) => d.section == AppSection.ramadan),
          isFalse);
    });

    test('not answered yet: asked, never guessed', () {
      expect(slot(DateTime(2027, 1, 20), chosen: false), isA<AskIslamicSlot>());
      expect(slot(DateTime(2027, 1, 10), chosen: false), isNull);
    });

    test('"not now" hides this season only', () {
      final SeasonSlot s = slot(DateTime(2027, 1, 20))!;
      expect(slot(DateTime(2027, 1, 25), hidden: <String>{s.key}), isNull);
      expect(slot(DateTime(2028, 1, 20), hidden: <String>{s.key}),
          isA<RamadanSlot>());
    });
  });

  test('the month’s weeks leave Home only during Ramadan, with a plan',
      () async {
    Future<bool> hidden(DateTime today, int month,
        {bool plan = true, bool islamic = true}) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      IslamicFeatures.enabled.value = islamic;
      final ProviderContainer c = _container(today);
      addTearDown(c.dispose);
      if (plan) await c.read(seasonStoreProvider).upsert(_plan());
      c.listen(seasonPlansProvider, (_, __) {});
      await c.read(seasonPlansProvider.future);
      return c.read(
          ramadanReplacesWeeksProvider((year: 2027, month: month)));
    }

    expect(await hidden(DateTime(2027, 2, 8), 2), isTrue);
    expect(await hidden(DateTime(2027, 3, 9), 3), isTrue);
    expect(await hidden(DateTime(2027, 2, 7), 2), isFalse); // not begun
    expect(await hidden(DateTime(2027, 3, 10), 3), isFalse); // Eid
    expect(await hidden(DateTime(2027, 2, 17), 1), isFalse); // another month
    expect(await hidden(DateTime(2027, 2, 17), 2, plan: false), isFalse);
    expect(await hidden(DateTime(2027, 2, 17), 2, islamic: false), isFalse);
  });

  group('baskets to give', () {
    // One basket: 2 oil at 700 and 1 semolina at 1,100 = 2,500 DA.
    const GivingBaskets g = GivingBaskets(count: 20, items: <BasketItem>[
      BasketItem(
          key: 'oil', group: BasketGroup.food, quantity: 2, priceMinor: 70000),
      BasketItem(
          key: 'semolina', group: BasketGroup.food, priceMinor: 110000),
    ]);

    test('the worked example: 20 baskets of 2,500 DA', () {
      expect(g.each.minor, _da(2500));
      expect(g.totalMinor, _da(50000));
      expect(g.affordable(_da(30000)), 12);
      expect(g.affordable(_da(2499)), 0);
      final RamadanBasket all = g.shopping(BasketRegion.algeria);
      expect(all.items.first.quantity, 40);
      expect(RamadanBasket.total(all.toBuy).minor, g.totalMinor);
      expect(
          basketAsText(const RamadanText(AppLang.ar), all, 'DZD',
              prices: false,
              title: const RamadanText(AppLang.ar).shoppingFor(20)),
          allOf(contains('مشتريات 20 قفة'), contains('زيت × 40')));
    });

    test('no figure without a price', () {
      const GivingBaskets n = GivingBaskets(
          items: <BasketItem>[BasketItem(key: 'oil', group: BasketGroup.food)]);
      expect(n.affordable(_da(30000)), isNull);
      expect(n.allPriced, isFalse);
    });

    test('given ≤ ready ≤ count, whatever is changed', () {
      GivingBaskets b = g.copyWith(ready: 12, given: 5);
      expect((b.ready, b.given), (12, 5));
      b = b.copyWith(count: 4);
      expect((b.count, b.ready, b.given), (4, 4, 4));
      expect(b.copyWith(ready: 2).given, 2);
      expect(b.copyWith(count: 0).count, 1);
    });

    test('prices typed for the home basket are offered, not counted', () {
      final RamadanBasket home = RamadanBasket.start(BasketRegion.algeria)
          .withItem(const BasketItem(
              key: 'oil', group: BasketGroup.food, priceMinor: 70000));
      final GivingBaskets s = GivingBaskets.start(BasketRegion.algeria, home);
      final BasketItem oil =
          s.items.firstWhere((BasketItem i) => i.key == 'oil');
      expect((oil.priceMinor, oil.lastPriceMinor), (null, 70000));
      expect(s.each.priced, 0);
    });

    test('they survive saving', () {
      final SeasonPlan p = _plan(
          details: _plan().ramadan!.copyWith(
              giving: g.copyWith(
                  ready: 12,
                  given: 5,
                  fundMinor: _da(30000),
                  txnIds: <String>{'x'})));
      expect(SeasonPlan.fromJson(p.toJson()).toJson(), p.toJson());
      expect(SeasonPlan.fromJson(p.toJson()).ramadan!.giving!.given, 5);
    });

    for (final DateTime day in <DateTime>[
      DateTime(2027, 1, 30),
      DateTime(2027, 2, 10),
    ]) {
      test('recorded as charity on ${day.month}/${day.day}, outside the plan',
          () async {
        final ProviderContainer c = _container(day);
        addTearDown(c.dispose);
        c.listen(transactionsProvider, (_, __) {});
        final RamadanActions a = c.read(ramadanActionsProvider);
        await c.read(seasonStoreProvider).upsert(_plan());
        await c.read(transactionsProvider.future);
        await a.updateGiving('r', BasketRegion.algeria, (_) => g);
        await a.recordGiving(
            _plan(), BasketRegion.algeria, _da(50000), 'قفف التوزيع');
        await pumpEventQueue();
        final SeasonPlan p = (await c.read(seasonStoreProvider).all()).single;
        final List<Transaction> txns =
            c.read(transactionsProvider).requireValue;
        expect(txns.single.category, 'صدقة وتبرّعات');
        expect(p.ramadan!.giving!.recorded(txns, 'DZD'), _da(50000));
        expect(p.ramadan!.giving!.count, 20);
        // The home's Ramadan budget is untouched.
        expect(RamadanReport.of(p, p.ramadan!, txns, day).spent, 0);
        // Deleted: no longer recorded.
        await c.read(transactionActionsProvider).delete(txns.single.id);
        await pumpEventQueue();
        expect(
            p.ramadan!.giving!
                .recorded(c.read(transactionsProvider).requireValue, 'DZD'),
            0);
      });
    }

    test('Home puts the basket forward from 25 January to 4 February', () {
      expect(RamadanMoment.basketTime(_start, DateTime(2027, 1, 24)), isFalse);
      expect(RamadanMoment.basketTime(_start, DateTime(2027, 1, 25)), isTrue);
      expect(RamadanMoment.basketTime(_start, DateTime(2027, 2, 4)), isTrue);
      expect(RamadanMoment.basketTime(_start, DateTime(2027, 2, 5)), isFalse);
      expect(RamadanMoment.greets(_start, DateTime(2027, 2, 5)), isTrue);
    });
  });

  group('the basket', () {
    test('regions add their own items and keep what was touched', () {
      expect(RamadanBasket.start(BasketRegion.common).items, hasLength(20));
      RamadanBasket b = RamadanBasket.start(BasketRegion.algeria);
      b = b.withItem(b.items
          .firstWhere((BasketItem i) => i.key == 'frik')
          .copyWith(priceMinor: 40000));
      final RamadanBasket gulf = b.inRegion(BasketRegion.gulf);
      final List<String> keys =
          gulf.items.map((BasketItem i) => i.key).toList();
      expect(keys, contains('frik'));
      expect(keys, isNot(contains('diouls')));
      expect(keys, contains('cardamom'));
      expect(keys.toSet().length, keys.length);
    });

    test('a new week renews only the fresh items; prices are remembered', () {
      const BasketItem meat = BasketItem(
          key: 'meat',
          group: BasketGroup.food,
          priceMinor: 200000,
          state: BasketState.bought,
          txnId: 'a');
      const BasketItem oil = BasketItem(
          key: 'oil',
          group: BasketGroup.food,
          priceMinor: 70000,
          state: BasketState.bought,
          txnId: 'a');
      const RamadanBasket b = RamadanBasket(
          region: BasketRegion.common, items: <BasketItem>[meat, oil]);
      final RamadanBasket n = b.freshAgain();
      expect(n.items.first.state, BasketState.need);
      expect(n.items.first.priceMinor, isNull);
      expect(n.items.first.lastPriceMinor, 200000);
      expect(n.items.last.state, BasketState.bought);
      expect(
          b.restarted().items.map((BasketItem i) => i.state).toSet(),
          <BasketState>{BasketState.need});
    });

    test('recorded once: one expense per kind, undone when it is deleted',
        () async {
      final ProviderContainer c = _container(DateTime(2027, 1, 25));
      addTearDown(c.dispose);
      c.listen(transactionsProvider, (_, __) {});
      c.listen(seasonPlansProvider, (_, __) {});
      final RamadanActions a = c.read(ramadanActionsProvider);
      await c.read(seasonStoreProvider).upsert(_plan());
      await a.updateBasket(
          'r',
          BasketRegion.algeria,
          (RamadanBasket b) => b
              .withItem(const BasketItem(
                  key: 'oil',
                  group: BasketGroup.food,
                  priceMinor: 70000,
                  state: BasketState.bought))
              .withItem(const BasketItem(
                  key: 'dish',
                  group: BasketGroup.home,
                  priceMinor: 20000,
                  state: BasketState.bought))
              .withItem(const BasketItem(
                  key: 'sugar',
                  group: BasketGroup.food,
                  state: BasketState.bought)));
      await c.read(transactionsProvider.future);

      expect(await a.recordPurchases(_plan(), description: 'قفة'), 2);
      await pumpEventQueue();
      List<Transaction> txns = c.read(transactionsProvider).requireValue;
      expect(txns, hasLength(2));
      expect(txns.map((Transaction t) => t.splitId).toSet(), hasLength(1));
      // Again: the item without a price is all that is left.
      expect(await a.recordPurchases(_plan(), description: 'قفة'), 0);

      SeasonPlan p = (await c.read(seasonStoreProvider).all()).single;
      RamadanReport r =
          RamadanReport.of(p, p.ramadan!, txns, DateTime(2027, 1, 25));
      expect(r.stages.first.spent, 90000);

      expect(
          await a.recordPurchases(_plan(),
              description: 'قفة', receiptMinor: 30000),
          1);
      await c.read(transactionActionsProvider).delete(txns.first.id);
      await pumpEventQueue();
      txns = c.read(transactionsProvider).requireValue;
      expect(txns, hasLength(2));
      p = (await c.read(seasonStoreProvider).all()).single;
      expect(
          p.ramadan!.basket!.unrecorded(<String>{
            for (final Transaction t in txns) t.id,
          }),
          hasLength(1));
    });

    test('a daily buy counts today and adds up by item', () async {
      final ProviderContainer c = _container(DateTime(2027, 2, 9));
      addTearDown(c.dispose);
      c.listen(transactionsProvider, (_, __) {});
      final RamadanActions a = c.read(ramadanActionsProvider);
      await c.read(seasonStoreProvider).upsert(_plan());
      await c.read(transactionsProvider.future);
      await a.recordDaily(_plan(), 'zlabia', 'زلابية', 20000);
      await a.recordDaily(_plan(), 'zlabia', 'زلابية', 25000);
      await pumpEventQueue();
      final SeasonPlan p = (await c.read(seasonStoreProvider).all()).single;
      final List<Transaction> txns = c.read(transactionsProvider).requireValue;
      final RamadanReport r =
          RamadanReport.of(p, p.ramadan!, txns, DateTime(2027, 2, 9));
      expect(r.spentToday, 45000);
      expect(p.ramadan!.dailyPrices['zlabia'], 25000);
      expect(RamadanDaily.totals(txns, r.counted, 'DZD'),
          <String, int>{'zlabia': 45000});
    });

    test('the text to send: only what is left, prices when asked', () {
      const RamadanText ar = RamadanText(AppLang.ar);
      const RamadanBasket b = RamadanBasket(
          region: BasketRegion.algeria,
          items: <BasketItem>[
            BasketItem(
                key: 'oil', group: BasketGroup.food, quantity: 2, priceMinor: 70000),
            BasketItem(key: 'sugar', group: BasketGroup.food),
            BasketItem(
                key: 'tea', group: BasketGroup.food, state: BasketState.have),
          ]);
      final String priced = basketAsText(ar, b, 'DZD', prices: true);
      expect(priced, contains('زيت × 2'));
      expect(priced, contains('1,400'));
      expect(priced, contains('1 من 2'));
      expect(priced, isNot(contains('شاي')));
      expect(priced, contains('https://smartbudget.dgotix.com/'));
      expect(basketAsText(ar, b, 'DZD', prices: false),
          isNot(contains('1,400')));
    });
  });

  test('every ready-made item has a name', () {
    const RamadanText en = RamadanText(AppLang.en);
    for (final String k in <String>[
      ...RamadanBasket.commonFood,
      ...RamadanBasket.commonHome,
      ...RamadanBasket.algeriaFood,
      ...RamadanBasket.gulfFood,
      for (final BasketRegion r in BasketRegion.values)
        ...RamadanDaily.keysFor(r),
    ]) {
      expect(en.name(k), isNot(k), reason: k);
    }
  });

  Future<void> pump(WidgetTester tester, ProviderContainer c, Widget child,
      {String lang = 'ar'}) async {
    tester.view.physicalSize = const Size(320, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DsTheme.light(lang: AppLang.fromCode(lang)),
        home: Scaffold(body: child),
      ),
    ));
    await tester.pumpAndSettle();
  }

  for (final String lang in <String>['ar', 'fr']) {
    testWidgets('small phone, $lang: set up a plan, then see its stages',
        (WidgetTester tester) async {
      final ProviderContainer c = _container(DateTime(2027, 1, 25));
      addTearDown(c.dispose);
      await pump(tester, c, const RamadanPage(), lang: lang);
      await tester.enterText(
          find.byKey(const ValueKey<String>('ramadan-total')), '60000');
      await tester.pumpAndSettle();
      expect(find.textContaining('13,200'), findsOneWidget);
      final Finder save =
          find.text(lookupAppLocalizations(Locale(lang)).save);
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      final RamadanText r = RamadanText(AppLang.fromCode(lang));
      expect(find.text(r.leftToPrepare), findsOneWidget);
      expect(find.text(r.basket), findsOneWidget);
      expect(find.text(r.alsoMonthly), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('small phone: Eid announced after 29 days, from the page',
      (WidgetTester tester) async {
    final ProviderContainer c = _container(DateTime(2027, 3, 9));
    addTearDown(c.dispose);
    await c.read(seasonStoreProvider).upsert(_plan());
    await pump(tester, c, const RamadanPage());
    const RamadanText r = RamadanText(AppLang.ar);
    expect(find.text(r.goodbye), findsNothing);
    await tester.tap(find.text(r.eidTodayYes));
    await tester.pumpAndSettle();
    expect(find.text(r.goodbye), findsOneWidget);
    expect(find.text(r.eidTodayYes), findsNothing);
  });

  for (final Greeting g in Greeting.values) {
    testWidgets('small phone: the ${g.name} card opens and fits',
        (WidgetTester tester) async {
      final ProviderContainer c = _container(g == Greeting.eid
          ? DateTime(2027, 3, 10)
          : DateTime(2027, 2, 6));
      addTearDown(c.dispose);
      await pump(tester, c, const SeasonHomeCard());
      await tester
          .tap(find.textContaining(const RamadanText(AppLang.ar).sendGreeting));
      await tester.pumpAndSettle();
      expect(find.byType(GreetingCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final String lang in <String>['ar', 'fr']) {
    testWidgets('small phone, $lang: baskets to give, counted and followed',
        (WidgetTester tester) async {
      final ProviderContainer c = _container(DateTime(2027, 1, 30));
      addTearDown(c.dispose);
      await c.read(seasonStoreProvider).upsert(_plan(
          details: _plan().ramadan!.copyWith(
              giving: const GivingBaskets(
                  count: 20,
                  ready: 12,
                  given: 5,
                  fundMinor: 3000000,
                  items: <BasketItem>[
            BasketItem(
                key: 'oil', group: BasketGroup.food, priceMinor: 250000),
          ]))));
      await pump(tester, c, const RamadanBasketPage(), lang: lang);
      final RamadanText r = RamadanText(AppLang.fromCode(lang));
      await tester.tap(find.text(r.toGive));
      await tester.pumpAndSettle();
      expect(find.textContaining('50,000'), findsOneWidget);
      expect(find.text(r.makesBaskets(12)), findsOneWidget);
      await tester.tap(find.text(r.useThisNumber));
      await tester.pumpAndSettle();
      expect(find.text(r.of('12', '12')), findsOneWidget);
      expect(find.text(r.of('5', '12')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final String lang in <String>['ar', 'fr']) {
    testWidgets('small phone, $lang: a basket all bought can still be sent',
        (WidgetTester tester) async {
      final ProviderContainer c = _container(DateTime(2027, 2, 17));
      addTearDown(c.dispose);
      await c.read(seasonStoreProvider).upsert(_plan(
          details: _plan().ramadan!.copyWith(
              basket: const RamadanBasket(
                  region: BasketRegion.algeria,
                  items: <BasketItem>[
            BasketItem(
                key: 'oil',
                group: BasketGroup.food,
                state: BasketState.bought),
            BasketItem(
                key: 'tea', group: BasketGroup.food, state: BasketState.have),
          ]))));
      await pump(tester, c, const RamadanBasketPage(), lang: lang);
      final RamadanText r = RamadanText(AppLang.fromCode(lang));
      await tester.tap(find.text(r.send));
      await tester.pumpAndSettle();
      final Finder card = find.byType(BasketShareCard);
      expect(card, findsOneWidget);
      Finder inCard(String s) =>
          find.descendant(of: card, matching: find.textContaining(s));
      expect(inCard(r.boughtTag), findsOneWidget);
      expect(inCard(r.name('oil')), findsOneWidget);
      expect(inCard(r.name('tea')), findsNothing);
      // Nothing left to tick: no list to send.
      expect(find.text(r.sendList), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  for (final String lang in <String>['ar', 'fr']) {
    testWidgets('small phone, $lang: prices one after the other, then what '
        'was bought and paid', (WidgetTester tester) async {
      final ProviderContainer c = _container(DateTime(2027, 2, 17));
      addTearDown(c.dispose);
      await c.read(seasonStoreProvider).upsert(_plan(
          details: _plan().ramadan!.copyWith(
              basket: const RamadanBasket(
                  region: BasketRegion.algeria,
                  items: <BasketItem>[
            BasketItem(key: 'dish', group: BasketGroup.home),
            BasketItem(key: 'oil', group: BasketGroup.food, quantity: 2),
            BasketItem(key: 'sugar', group: BasketGroup.food),
            BasketItem(
                key: 'tea', group: BasketGroup.food, state: BasketState.have),
          ]))));
      await pump(tester, c, const RamadanBasketPage(), lang: lang);
      final RamadanText r = RamadanText(AppLang.fromCode(lang));
      Future<List<BasketItem>> items() async =>
          (await c.read(seasonStoreProvider).all())
              .single
              .ramadan!
              .basket!
              .items;
      Finder price() => find.byType(TextField).last;

      // Nothing bought: no button to press, and what is at home is folded.
      expect(find.text(r.record), findsNothing);
      expect(find.text(r.nothingToRecord), findsOneWidget);
      expect(find.text(r.name('tea')), findsNothing);
      expect(find.text(r.folded(r.have, 1)), findsOneWidget);

      // Oil, sugar, then the cleaning item: the order they are shown in.
      await tester.tap(find.text('${r.name('oil')} × 2'));
      await tester.pumpAndSettle();
      expect(find.text(r.of('1', '3')), findsOneWidget);
      await tester.enterText(price(), '700');
      await tester.tap(find.text(r.next));
      await tester.pumpAndSettle();
      expect(find.text(r.of('2', '3')), findsOneWidget);
      expect(tester.widget<TextField>(price()).controller!.text, isEmpty);
      // The keyboard's own key goes on too.
      await tester.enterText(price(), '150');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();
      expect(find.text(r.of('3', '3')), findsOneWidget);
      expect(find.text(r.next), findsNothing);
      await tester.enterText(price(), '200');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.byType(BasketItemSheet), findsNothing);
      expect(<String, int?>{
        for (final BasketItem i in await items()) i.key: i.priceMinor,
      }, <String, int?>{
        'dish': 20000,
        'oil': 70000,
        'sugar': 15000,
        'tea': null,
      });
      expect(find.textContaining('1,750'), findsOneWidget);

      // A tick takes the item out of the list, into the folded part.
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      expect(find.text('${r.name('oil')} × 2'), findsNothing);
      expect(find.text(r.folded(r.boughtPart, 1)), findsOneWidget);
      await tester.tap(find.text(r.folded(r.boughtPart, 1)));
      await tester.pumpAndSettle();
      expect(find.text('${r.name('oil')} × 2'), findsOneWidget);

      await tester.tap(find.text(r.record));
      await tester.pumpAndSettle();
      await tester.tap(find.text(r.recordPrices));
      await tester.pumpAndSettle();
      expect(find.text(r.record), findsNothing);
      expect(find.text(r.allRecorded), findsOneWidget);
      expect(find.text(r.paid), findsOneWidget);
      // Paid, and beside the item itself.
      expect(find.textContaining('1,400'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 10));
    });
  }

  for (final String lang in <String>['ar', 'fr', 'id']) {
    testWidgets('small phone, $lang: a basket can go as a list to tick',
        (WidgetTester tester) async {
      final ProviderContainer c = _container(DateTime(2027, 2, 17));
      addTearDown(c.dispose);
      await c.read(seasonStoreProvider).upsert(_plan());
      await pump(tester, c, const RamadanBasketPage(), lang: lang);
      final RamadanText r = RamadanText(AppLang.fromCode(lang));
      await tester.tap(find.text(r.send));
      await tester.pumpAndSettle();
      expect(find.text(r.sendList), findsOneWidget);
      expect(find.text(r.sendListHint), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('dinars are also said in millions, unless turned off',
      (WidgetTester tester) async {
    addTearDown(() => Centimes.enabled.value = true);
    final ProviderContainer c = _container(DateTime(2027, 1, 25));
    addTearDown(c.dispose);
    await pump(tester, c, const RamadanPage());
    await tester.enterText(
        find.byKey(const ValueKey<String>('ramadan-total')), '70000');
    await tester.pumpAndSettle();
    final Finder million =
        find.textContaining(RegExp(r'^\W*7\W* ملايين$', unicode: true));
    expect(million, findsOneWidget);
    await tester.enterText(
        find.byKey(const ValueKey<String>('ramadan-total')), '120000');
    await tester.pumpAndSettle();
    expect(find.textContaining(RegExp(r'^\W*12\W* مليون$', unicode: true)),
        findsOneWidget);
    await tester.enterText(
        find.byKey(const ValueKey<String>('ramadan-total')), '70000');
    await tester.pumpAndSettle();
    Centimes.enabled.value = false;
    await tester.pumpAndSettle();
    expect(million, findsNothing);
  });

  testWidgets('home: the card in season, nothing out of it',
      (WidgetTester tester) async {
    ProviderContainer c = _container(DateTime(2027, 1, 18));
    addTearDown(c.dispose);
    await pump(tester, c, const SeasonHomeCard());
    expect(find.text('رمضان بعد 21 يومًا'), findsOneWidget);
    // With a plan, during Ramadan: today's figure on the card.
    final ProviderContainer d = _container(DateTime(2027, 2, 8));
    addTearDown(d.dispose);
    await d.read(seasonStoreProvider).upsert(_plan());
    await pump(tester, d, const SeasonHomeCard());
    expect(find.text('اليوم 1 من رمضان'), findsOneWidget);
    expect(find.textContaining('المتاح لك اليوم'), findsOneWidget);
    c = _container(DateTime(2027, 4, 5));
    addTearDown(c.dispose);
    await pump(tester, c, const SeasonHomeCard());
    expect(tester.getSize(find.byType(SeasonHomeCard)).height, 0);
  });
}

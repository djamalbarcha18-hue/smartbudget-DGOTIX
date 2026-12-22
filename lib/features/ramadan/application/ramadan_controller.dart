import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/settings/islamic_features.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/exchange_rates/application/rates_controller.dart';
import 'package:smartbudget/features/ramadan/domain/giving_baskets.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_basket.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_menu.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_plan.dart';
import 'package:smartbudget/features/ramadan/domain/season_slot.dart';
import 'package:smartbudget/features/seasons/application/seasons_controller.dart';
import 'package:smartbudget/features/seasons/domain/season.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/wallets/application/wallets_controller.dart';
import 'package:smartbudget/features/wallets/domain/wallet.dart';

/// Replaced in tests and screenshots.
final seasonTodayProvider = Provider<DateTime>((_) => SeasonClock.today());

/// "Show Islamic features" answered, for providers that depend on it.
final islamicChosenProvider = Provider<bool>((ref) {
  void changed() => ref.invalidateSelf();
  IslamicFeatures.chosen.addListener(changed);
  ref.onDispose(() => IslamicFeatures.chosen.removeListener(changed));
  return IslamicFeatures.chosen.value;
});

final ramadanMomentProvider = Provider<RamadanMoment>((ref) => RamadanMoment.of(
    ref.watch(seasonPlansProvider).valueOrNull ?? const <SeasonPlan>[],
    ref.watch(seasonTodayProvider)));

/// Whether Home leaves out the month's weeks for ([year], [month]): only
/// while Ramadan runs, for a user with a Ramadan plan, and only for the
/// months it falls in. Its weeks start on other days, and two "week 2" with
/// different figures would look like a mistake.
final ramadanReplacesWeeksProvider =
    Provider.family<bool, ({int year, int month})>((ref, m) {
  if (!ref.watch(islamicFeaturesProvider)) return false;
  final RamadanMoment r = ref.watch(ramadanMomentProvider);
  if (r.phase != RamadanPhase.during || r.plan?.ramadan == null) return false;
  final DateTime last =
      addDays(r.start, RamadanMath.daysOf(r.start, r.end) - 1);
  final int at = m.year * 12 + m.month;
  return at >= r.start.year * 12 + r.start.month &&
      at <= last.year * 12 + last.month;
});

/// Seasonal cards closed by the user (null while they are being read, so a
/// closed card doesn't flash at start). Kept on the device.
final hiddenSeasonCardsProvider =
    StateNotifierProvider<HiddenSeasonCards, Set<String>?>(
        (_) => HiddenSeasonCards());

class HiddenSeasonCards extends StateNotifier<Set<String>?> {
  HiddenSeasonCards() : super(null) {
    _load();
  }
  static const String _key = 'sb_season_cards_hidden';

  Future<void> _load() async {
    Set<String> saved = <String>{};
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      saved = (p.getStringList(_key) ?? const <String>[]).toSet();
    } catch (_) {
      // Show the card.
    }
    if (mounted) state = <String>{...saved, ...?state};
  }

  Future<void> hide(String key) async {
    final Set<String> next = <String>{...?state, key};
    state = next;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setStringList(_key, next.toList());
    } catch (_) {
      // Non-fatal: hidden until the app restarts.
    }
  }
}

final seasonSlotProvider = Provider<SeasonSlot?>((ref) {
  final Set<String>? hidden = ref.watch(hiddenSeasonCardsProvider);
  final List<SeasonPlan>? plans = ref.watch(seasonPlansProvider).valueOrNull;
  if (hidden == null || plans == null) return null;
  return SeasonSlot.pick(
    plans: plans,
    today: ref.watch(seasonTodayProvider),
    islamic: ref.watch(islamicFeaturesProvider),
    islamicChosen: ref.watch(islamicChosenProvider),
    hidden: hidden,
  );
});

final ramadanActionsProvider = Provider<RamadanActions>(RamadanActions.new);

class RamadanActions {
  RamadanActions(this._ref);
  final Ref _ref;

  /// Saves the plan made or edited on the Ramadan page.
  Future<void> savePlan({
    required SeasonPlan? existing,
    required DateTime start,
    required int days,
    required List<int> shares,
    required List<String> categories,
    required String currency,
    required DateTime today,
    int eid = 0,
  }) async {
    final int total = shares.fold(eid, (int a, int b) => a + b);
    final RamadanDetails? old = existing?.ramadan;
    final int day = RamadanMath.dayNumber(start, today);
    final RamadanDetails details = old == null
        ? RamadanDetails(
            shares: shares,
            categories: categories,
            // Begun during Ramadan: only what is spent from today.
            from: day > 1 ? today : null,
            eid: eid,
          )
        : old.copyWith(shares: shares, categories: categories, eid: eid);
    await _ref.read(seasonStoreProvider).upsert(SeasonPlan(
          id: existing?.id ?? SeasonActions.newId(),
          kind: SeasonKind.ramadan,
          start: start,
          end: RamadanMath.endOf(start, days),
          budget: Money(total, currency),
          saved: existing?.saved.currencyCode == currency
              ? existing!.saved
              : Money.zero(currency),
          createdAt: existing?.createdAt ?? AppClock.now(),
          ramadan: details,
        ));
  }

  /// Eid was announced after 29 days: today is its first day.
  Future<void> endAfter29(SeasonPlan plan) async {
    final List<SeasonPlan> all = await _ref.read(seasonStoreProvider).all();
    for (final SeasonPlan p in all) {
      if (p.id != plan.id) continue;
      await _ref
          .read(seasonStoreProvider)
          .upsert(p.copyWith(end: RamadanMath.endOf(p.start, 29)));
      return;
    }
  }

  /// Changes the plan as it is stored now, so two quick taps both count.
  Future<void> _update(
      String planId, RamadanDetails Function(RamadanDetails) change) async {
    final List<SeasonPlan> all = await _ref.read(seasonStoreProvider).all();
    for (final SeasonPlan p in all) {
      if (p.id != planId || p.ramadan == null) continue;
      await _ref
          .read(seasonStoreProvider)
          .upsert(p.copyWith(ramadan: change(p.ramadan!)));
      return;
    }
  }

  /// Counts [t] in the plan, or leaves it out.
  Future<void> setCounted(SeasonPlan plan, Transaction t, bool on) =>
      _update(plan.id, (RamadanDetails r) {
        final bool auto = RamadanReport.countsByDefault(plan, r, t);
        final Set<String> inn = <String>{...r.included}..remove(t.id);
        final Set<String> out = <String>{...r.excluded}..remove(t.id);
        if (on && !auto) inn.add(t.id);
        if (!on && auto) out.add(t.id);
        return r.copyWith(included: inn, excluded: out);
      });

  Future<void> updateBasket(String planId, BasketRegion startWith,
          RamadanBasket Function(RamadanBasket) change) =>
      _update(
          planId,
          (RamadanDetails r) => r.copyWith(
              basket: change(r.basket ?? RamadanBasket.start(startWith))));

  Future<void> updateGiving(String planId, BasketRegion region,
          GivingBaskets Function(GivingBaskets) change) =>
      _update(
          planId,
          (RamadanDetails r) => r.copyWith(
              giving: change(
                  r.giving ?? GivingBaskets.start(region, r.basket))));

  /// Baskets given are charity: an expense of the month like any other, left
  /// out of the Ramadan plan so it stays the budget of the home (the user
  /// can count it from the plan's list of expenses).
  Future<void> recordGiving(SeasonPlan plan, BasketRegion region, int minor,
      String description) async {
    final String id = '${TransactionActions.newId()}-give';
    await _update(plan.id, (RamadanDetails r) {
      final GivingBaskets g =
          r.giving ?? GivingBaskets.start(region, r.basket);
      return r.copyWith(
        excluded: <String>{...r.excluded, id},
        giving: g.copyWith(txnIds: <String>{...g.txnIds, id}),
      );
    });
    await _expense(plan, id, minor, 'صدقة وتبرّعات', description);
  }

  /// Records what was bought: one expense per kind of item from their prices,
  /// or [receiptMinor] as a single one. Returns how many items it covered.
  Future<int> recordPurchases(
    SeasonPlan plan, {
    required String description,
    int? receiptMinor,
  }) async {
    final List<SeasonPlan> all = await _ref.read(seasonStoreProvider).all();
    final RamadanDetails? r = all
        .where((SeasonPlan p) => p.id == plan.id)
        .firstOrNull
        ?.ramadan;
    final RamadanBasket? basket = r?.basket;
    if (basket == null) return 0;
    final Set<String> known = <String>{
      for (final Transaction t
          in _ref.read(transactionsProvider).valueOrNull ??
              const <Transaction>[])
        t.id,
    };
    final List<BasketItem> open = basket.unrecorded(known);
    if (open.isEmpty) return 0;

    final String group = TransactionActions.newId();
    final Map<String, String> txnOf = <String, String>{};
    final List<(String, String, int)> parts = <(String, String, int)>[];
    if (receiptMinor != null) {
      parts.add((group, _category(BasketGroup.food), receiptMinor));
      for (final BasketItem i in open) {
        txnOf[i.key] = group;
      }
    } else {
      for (final BasketGroup g in BasketGroup.values) {
        final List<BasketItem> priced = <BasketItem>[
          for (final BasketItem i in open)
            if (i.group == g && (i.totalMinor ?? 0) > 0) i,
        ];
        if (priced.isEmpty) continue;
        final String id = '$group-${g.index}';
        parts.add((id, _category(g), RamadanBasket.total(priced).minor));
        for (final BasketItem i in priced) {
          txnOf[i.key] = id;
        }
      }
    }
    if (parts.isEmpty) return 0;

    // Linked first: a second tap finds nothing left to record.
    await _update(
        plan.id,
        (RamadanDetails r) => r.copyWith(
              included: <String>{
                ...r.included,
                for (final (String id, String _, int _) in parts) id,
              },
              basket: r.basket!.withItems(<BasketItem>[
                for (final BasketItem i in r.basket!.items)
                  txnOf[i.key] == null ? i : i.copyWith(txnId: txnOf[i.key]),
              ]),
            ));

    final String currency = plan.budget.currencyCode;
    final String base = _ref.read(baseCurrencyProvider);
    final DateTime now = AppClock.now();
    for (final (String id, String category, int minor) in parts) {
      final Money amount = Money(minor, currency);
      await _ref.read(transactionActionsProvider).add(Transaction(
            id: id,
            date: _ref.read(seasonTodayProvider),
            type: TransactionType.expense,
            category: category,
            amount: amount,
            baseAmount:
                WalletMath.baseValue(amount, base, _ref.read(ratesProvider)),
            description: description,
            walletId: _wallet(currency),
            splitId: parts.length > 1 ? group : null,
            createdAt: now,
          ));
    }
    return txnOf.length;
  }

  /// The user's usual wallet when it holds [currency]; null is "General".
  String? _wallet(String currency) {
    final String id = _ref.read(effectiveDefaultWalletProvider);
    if (id == Wallet.generalId) return null;
    final bool fits = _ref
        .read(walletsProvider)
        .any((Wallet w) => w.id == id && w.currency == currency);
    return fits ? id : null;
  }

  Future<void> _expense(SeasonPlan plan, String id, int minor,
      String category, String description) async {
    final Money amount = Money(minor, plan.budget.currencyCode);
    final DateTime now = AppClock.now();
    final String? wallet = _wallet(plan.budget.currencyCode);
    await _ref.read(transactionActionsProvider).add(Transaction(
          id: id,
          date: _ref.read(seasonTodayProvider),
          type: TransactionType.expense,
          category: category,
          amount: amount,
          baseAmount: WalletMath.baseValue(amount,
              _ref.read(baseCurrencyProvider), _ref.read(ratesProvider)),
          description: description,
          walletId: wallet,
          createdAt: now,
        ));
  }

  /// One daily buy: an expense today, its amount remembered for next time.
  /// Returns the expense's id (to undo it).
  Future<String> recordDaily(
      SeasonPlan plan, String key, String name, int minor) async {
    final String id = RamadanDaily.txnId(TransactionActions.newId(), key);
    await _update(
        plan.id,
        (RamadanDetails r) => r.copyWith(
            included: <String>{...r.included, id},
            dailyPrices: <String, int>{...r.dailyPrices, key: minor}));
    await _expense(plan, id, minor, _category(BasketGroup.food), name);
    return id;
  }

  Future<void> addDaily(String planId, String name) => _update(
      planId,
      (RamadanDetails r) => r.copyWith(ownDaily: <String, String>{
            ...r.ownDaily,
            'own${AppClock.now().microsecondsSinceEpoch.toRadixString(36)}':
                name,
          }));

  Future<void> removeDaily(String planId, String key) => _update(
      planId,
      (RamadanDetails r) => r.copyWith(
          ownDaily: <String, String>{...r.ownDaily}..remove(key)));

  /// Zakat al-Fitr: people times the amount the user typed.
  Future<void> recordFitr(
      SeasonPlan plan, int minor, String description) async {
    final String id = '${TransactionActions.newId()}${RamadanDaily.fitrMark}';
    await _update(
        plan.id,
        (RamadanDetails r) =>
            r.copyWith(included: <String>{...r.included, id}));
    await _expense(plan, id, minor, 'زكاة', description);
  }

  static String _category(BasketGroup g) => switch (g) {
        BasketGroup.food => 'الطعام',
        BasketGroup.home => 'المنظفات ومستلزمات المنزل',
      };
}

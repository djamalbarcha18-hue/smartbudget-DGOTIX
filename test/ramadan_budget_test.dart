import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/settings/islamic_features.dart';
import 'package:smartbudget/features/budget/application/budget_controller.dart';
import 'package:smartbudget/features/budget/application/budget_month_view.dart';
import 'package:smartbudget/features/budget/domain/budget_target.dart';
import 'package:smartbudget/features/ramadan/application/ramadan_controller.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_plan.dart';
import 'package:smartbudget/features/seasons/application/seasons_controller.dart';
import 'package:smartbudget/features/seasons/domain/season.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

// Ramadan 1448: day 1 on 8 Feb 2027, 30 days to 9 Mar, Eid 10–12 Mar;
// its preparation from 18 Jan.
final DateTime _start = DateTime(2027, 2, 8);
int _da(int v) => v * 100;

SeasonPlan _plan(
    {int eid = 0, String currency = 'DZD', Set<String> included = const <String>{}}) {
  final List<int> shares = RamadanMath.split(_da(60000));
  return SeasonPlan(
    id: 'r',
    kind: SeasonKind.ramadan,
    start: _start,
    end: RamadanMath.endOf(_start, 30),
    budget: Money(_da(60000) + eid, currency),
    saved: Money.zero(currency),
    createdAt: DateTime(2027, 1, 10),
    ramadan: RamadanDetails(
      shares: shares,
      categories: RamadanDetails.defaultCategories,
      eid: eid,
      included: included,
    ),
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

RamadanMonth? _month(SeasonPlan p, List<Transaction> t, int y, int m,
        {DateTime? today}) =>
    RamadanMonth.of(p, p.ramadan!, t, y, m, today ?? DateTime(2027, 2, 20));

class _Dzd extends BaseCurrencyController {
  @override
  String build() => 'DZD';
}

Future<ProviderContainer> _app({
  required List<SeasonPlan> plans,
  required List<Transaction> txns,
  List<BudgetTarget> budgets = const <BudgetTarget>[],
  int month = 2,
  DateTime? today,
}) async {
  final ProviderContainer c = ProviderContainer(overrides: <Override>[
    baseCurrencyProvider.overrideWith(_Dzd.new),
    seasonTodayProvider.overrideWithValue(today ?? DateTime(2027, 2, 20)),
    seasonPlansProvider.overrideWith((_) => Stream.value(plans)),
    transactionsProvider.overrideWith((_) => Stream.value(txns)),
    budgetsProvider.overrideWith((_) => Stream.value(budgets)),
    selectedYearProvider.overrideWith((_) => 2027),
    selectedMonthProvider.overrideWith((_) => month),
  ]);
  addTearDown(c.dispose);
  await c.read(seasonPlansProvider.future);
  await c.read(transactionsProvider.future);
  await c.read(budgetsProvider.future);
  return c;
}

BudgetTarget _budget(String cat, int da, {int month = 2}) => BudgetTarget(
      id: '$cat$month',
      year: 2027,
      month: month,
      category: cat,
      planned: Money(_da(da), 'DZD'),
      createdAt: DateTime(2027, 1, 1),
    );

int _of(List<CategoryTotal> l, String cat) => l
    .where((CategoryTotal t) => t.category == cat)
    .fold(0, (int a, CategoryTotal t) => a + t.amount.minorUnits);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    IslamicFeatures.enabled.value = true;
    IslamicFeatures.chosen.value = true;
  });

  group('1 · the plan spread over the months', () {
    test('January, February and March give back the whole plan', () {
      for (final int eid in <int>[0, _da(15000), 7]) {
        final SeasonPlan p = _plan(eid: eid);
        final int sum = <int>[1, 2, 3]
            .map((int m) => _month(p, const <Transaction>[], 2027, m)!.planned)
            .fold(0, (int a, int b) => a + b);
        expect(sum, _da(60000) + eid);
      }
    });

    test('January holds 14 of the 21 preparation days', () {
      final SeasonPlan p = _plan();
      expect(_month(p, const <Transaction>[], 2027, 1)!.planned,
          p.ramadan!.shares[0] * 14 ~/ 21);
    });

    test('Eid money falls in March, with the last week and Eid', () {
      final int jan = _month(_plan(), const <Transaction>[], 2027, 1)!.planned;
      final RamadanMonth? withEid =
          _month(_plan(eid: _da(15000)), const <Transaction>[], 2027, 1);
      expect(withEid!.planned, jan);
      final int marNo =
          _month(_plan(), const <Transaction>[], 2027, 3)!.planned;
      expect(
          _month(_plan(eid: _da(15000)), const <Transaction>[], 2027, 3)!
              .planned,
          marNo + _da(15000));
    });

    test('months without Ramadan have no line', () {
      expect(_month(_plan(), const <Transaction>[], 2026, 12), isNull);
      expect(_month(_plan(), const <Transaction>[], 2027, 4), isNull);
    });
  });

  group('2 · expenses, including the basket', () {
    test('a Ramadan food expense moves onto the line', () async {
      final Transaction food = _tx(DateTime(2027, 2, 12), 4000);
      final Transaction basket =
          _tx(DateTime(2027, 2, 2), 9000, id: 'basket-1');
      final Transaction rent = _tx(DateTime(2027, 2, 1), 30000, cat: 'السكن');
      // The basket bought before Ramadan is added to it when recorded.
      final ProviderContainer c = await _app(
          plans: <SeasonPlan>[_plan(included: <String>{'basket-1'})],
          txns: <Transaction>[food, basket, rent]);
      final List<CategoryTotal> view = c.read(budgetActualViewProvider);
      expect(_of(view, RamadanMonth.budgetKey), _da(13000));
      expect(_of(view, 'الطعام'), 0);
      expect(_of(view, 'السكن'), _da(30000));
      expect(c.read(budgetPlannedViewProvider)[RamadanMonth.budgetKey],
          isNotNull);
    });
  });

  group('3 · the month’s totals stay the same', () {
    test('only the budget reading changes', () async {
      final List<Transaction> txns = <Transaction>[
        _tx(DateTime(2027, 2, 12), 4000),
        _tx(DateTime(2027, 2, 3), 2500, cat: 'النقل'),
      ];
      final ProviderContainer c =
          await _app(plans: <SeasonPlan>[_plan()], txns: txns);
      expect(c.read(monthlySummaryProvider).expense.minorUnits, _da(6500));
      expect(_of(c.read(monthExpenseCategoryTotalsProvider), 'الطعام'),
          _da(4000));
    });
  });

  group('4 · editing and deleting', () {
    test('the line follows an edit and a deletion', () {
      final SeasonPlan p = _plan();
      final Transaction t = _tx(DateTime(2027, 2, 12), 4000, id: 'x');
      expect(_month(p, <Transaction>[t], 2027, 2)!.spent, _da(4000));
      final Transaction edited = t.copyWith(amount: Money(_da(1000), 'DZD'));
      expect(_month(p, <Transaction>[edited], 2027, 2)!.spent, _da(1000));
      // Moved to a category Ramadan doesn't count: back in its own.
      final Transaction moved = t.copyWith(category: 'النقل');
      expect(_month(p, <Transaction>[moved], 2027, 2)!.ids, isEmpty);
      expect(_month(p, const <Transaction>[], 2027, 2)!.spent, 0);
    });

    test('a month change moves the expense with it', () {
      final SeasonPlan p = _plan();
      final Transaction t = _tx(DateTime(2027, 2, 28), 4000, id: 'x');
      final Transaction later = t.copyWith(date: DateTime(2027, 3, 2));
      expect(_month(p, <Transaction>[later], 2027, 2)!.spent, 0);
      expect(_month(p, <Transaction>[later], 2027, 3)!.spent, _da(4000));
    });
  });

  group('5 · spending more than planned', () {
    test('the Ramadan line is over, Food stays within its budget', () async {
      final ProviderContainer c = await _app(
        plans: <SeasonPlan>[_plan()],
        txns: <Transaction>[
          _tx(DateTime(2027, 2, 10), 50000),
          _tx(DateTime(2027, 2, 2), 3000, cat: 'الطعام'),
        ],
        budgets: <BudgetTarget>[_budget('الطعام', 20000)],
      );
      final List<CategoryTotal> view = c.read(budgetActualViewProvider);
      final int line = _of(view, RamadanMonth.budgetKey);
      expect(line > c.read(budgetPlannedViewProvider)[RamadanMonth.budgetKey]!
          .minorUnits, isTrue);
      // Food bought before Ramadan and not added to it stays in Food, well
      // within its own budget.
      expect(_of(view, 'الطعام'), _da(3000));
    });
  });

  group('6 · out of Ramadan', () {
    test('April reads exactly as before', () async {
      final List<Transaction> txns = <Transaction>[
        _tx(DateTime(2027, 4, 5), 4000)
      ];
      final ProviderContainer c = await _app(
          plans: <SeasonPlan>[_plan()],
          txns: txns,
          budgets: <BudgetTarget>[_budget('الطعام', 20000, month: 4)],
          month: 4,
          today: DateTime(2027, 4, 10));
      expect(c.read(budgetRamadanMonthProvider), isNull);
      expect(c.read(budgetPlannedViewProvider),
          c.read(monthPlannedByCategoryProvider));
      expect(_of(c.read(budgetActualViewProvider), 'الطعام'), _da(4000));
    });
  });

  group('7 · history', () {
    test('March keeps its Ramadan line after the season', () async {
      final ProviderContainer c = await _app(
          plans: <SeasonPlan>[_plan()],
          txns: <Transaction>[_tx(DateTime(2027, 3, 4), 4000)],
          month: 3,
          today: DateTime(2027, 6, 1));
      final RamadanMonth? m = c.read(budgetRamadanMonthProvider);
      expect(m, isNotNull);
      expect(m!.spent, _da(4000));
      expect(m.report.ended, isTrue);
    });
  });

  group('8 · nothing counted twice', () {
    test('the lines add up to the month’s expenses', () async {
      final List<Transaction> txns = <Transaction>[
        _tx(DateTime(2027, 2, 12), 4000),
        _tx(DateTime(2027, 2, 14), 1500, cat: 'الملابس'),
        _tx(DateTime(2027, 2, 3), 2500, cat: 'النقل'),
        _tx(DateTime(2027, 2, 20), 700, cat: 'الطعام'),
      ];
      final ProviderContainer c =
          await _app(plans: <SeasonPlan>[_plan()], txns: txns);
      int sum(List<CategoryTotal> l) =>
          l.fold(0, (int a, CategoryTotal t) => a + t.amount.minorUnits);
      expect(sum(c.read(budgetActualViewProvider)),
          sum(c.read(monthExpenseCategoryTotalsProvider)));
    });

    test('Eid money and the weeks share no expense', () {
      final SeasonPlan p = _plan(eid: _da(15000));
      final List<Transaction> txns = <Transaction>[
        _tx(DateTime(2027, 2, 15), 6000, cat: 'الملابس'), // Eid clothes
        _tx(DateTime(2027, 2, 15), 2000), // food, week 2
        _tx(DateTime(2027, 3, 10), 3000), // Eid day
      ];
      final RamadanReport r =
          RamadanReport.of(p, p.ramadan!, txns, DateTime(2027, 3, 20));
      expect(r.eidSpent, _da(9000));
      expect(r.stages[2].spent, _da(2000));
      expect(r.spent, _da(11000));
      expect(r.total, _da(75000));
      expect(r.byCategory, <String, int>{
        'الطعام': _da(5000),
        'الملابس': _da(6000),
      }.map((String k, int v) => MapEntry<String, int>(k, v)));
      expect(r.byCategory.keys.first, 'الملابس');
    });
  });

  group('9 · everything else unchanged', () {
    test('without the Islamic features there is no line', () async {
      IslamicFeatures.enabled.value = false;
      final ProviderContainer c = await _app(
          plans: <SeasonPlan>[_plan()],
          txns: <Transaction>[_tx(DateTime(2027, 2, 12), 4000)]);
      expect(c.read(budgetRamadanMonthProvider), isNull);
      expect(_of(c.read(budgetActualViewProvider), 'الطعام'), _da(4000));
    });

    test('without a Ramadan plan there is no line', () async {
      final ProviderContainer c = await _app(
          plans: const <SeasonPlan>[],
          txns: <Transaction>[_tx(DateTime(2027, 2, 12), 4000)]);
      expect(c.read(budgetRamadanMonthProvider), isNull);
    });

    test('a plan in another currency waits', () async {
      final ProviderContainer c = await _app(
          plans: <SeasonPlan>[_plan(currency: 'EUR')],
          txns: <Transaction>[_tx(DateTime(2027, 2, 12), 4000)]);
      expect(c.read(budgetRamadanMonthProvider), isNull);
    });

    test('without Eid money, Eid days stay in the last stage', () {
      final SeasonPlan p = _plan();
      final RamadanReport r = RamadanReport.of(p, p.ramadan!,
          <Transaction>[_tx(DateTime(2027, 3, 10), 3000)], DateTime(2027, 3, 20));
      expect(r.hasEid, isFalse);
      expect(r.stages[4].spent, _da(3000));
      expect(r.total, _da(60000));
    });

    test('plans saved before keep reading, Eid money is kept', () {
      final RamadanDetails old = _plan().ramadan!;
      final Map<String, dynamic> json =
          jsonDecode(jsonEncode(old.toJson())) as Map<String, dynamic>;
      expect(json.containsKey('eid'), isFalse);
      expect(RamadanDetails.tryParse(json)!.eid, 0);
      final RamadanDetails withEid = old.copyWith(eid: _da(15000));
      expect(
          RamadanDetails.tryParse(
                  jsonDecode(jsonEncode(withEid.toJson())) as Object)!
              .eid,
          _da(15000));
    });
  });
}

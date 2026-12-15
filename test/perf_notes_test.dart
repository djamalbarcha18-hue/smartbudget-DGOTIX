import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/dashboard/presentation/perf_notes.dart';
import 'package:smartbudget/features/dashboard/presentation/performance_tab.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

int _n = 0;
Transaction _t(DateTime d, TransactionType type, int cents,
        [String category = 'food']) =>
    Transaction(
      id: '${_n++}',
      date: d,
      type: type,
      category: category,
      amount: Money(cents, 'EUR'),
      createdAt: d,
    );

Transaction _e(int day, int cents, [String c = 'food', int month = 12]) =>
    _t(DateTime(2026, month, day), TransactionType.expense, cents, c);

List<PerfNote> _notes(List<Transaction> all) => PerfNotes.of(
    PerfData.build(all, PerfPeriod.month, 'EUR', DateTime(2026, 12, 15, 9)));

void main() {
  test('nothing recorded: no notes', () {
    expect(_notes(const <Transaction>[]), isEmpty);
  });

  test('spending down on the same days of last month comes first', () {
    final List<PerfNote> n = _notes(<Transaction>[
      _e(3, 6000),
      _e(5, 9000, 'food', 11),
      _e(25, 99999, 'food', 11), // after the 15th: not compared
    ]);
    expect(n.first.kind, PerfNoteKind.spendDown);
    expect(n.first.amount, const Money(3000, 'EUR'));
    expect(n.first.percent, closeTo(1 / 3, 1e-9));
    expect(n.first.tone, PerfNoteTone.positive);
  });

  test('a change under 5% says nothing', () {
    final List<PerfNote> n =
        _notes(<Transaction>[_e(3, 10200), _e(4, 10000, 'food', 11)]);
    expect(n.where((PerfNote x) => x.kind == PerfNoteKind.spendUp), isEmpty);
    expect(n.where((PerfNote x) => x.kind == PerfNoteKind.spendDown), isEmpty);
  });

  test('the category that rose most, and not twice as the top share', () {
    final List<PerfNote> n = _notes(<Transaction>[
      _e(2, 20000, 'health'),
      _e(4, 5000, 'food'),
      _e(2, 5000, 'health', 11),
      _e(4, 5000, 'food', 11),
    ]);
    final PerfNote up =
        n.firstWhere((PerfNote x) => x.kind == PerfNoteKind.categoryUp);
    expect(up.category, 'health');
    expect(up.amount, const Money(15000, 'EUR'));
    expect(up.percent, closeTo(3, 1e-9));
    expect(n.where((PerfNote x) => x.kind == PerfNoteKind.topShare), isEmpty);
  });

  test('spending over income is a warning; income kept otherwise', () {
    List<PerfNote> n = _notes(<Transaction>[
      _t(DateTime(2026, 12, 1), TransactionType.income, 10000),
      _e(2, 12000),
    ]);
    expect(
        n.any((PerfNote x) =>
            x.kind == PerfNoteKind.overspent &&
            x.amount == const Money(2000, 'EUR')),
        isTrue);
    n = _notes(<Transaction>[
      _t(DateTime(2026, 12, 1), TransactionType.income, 10000),
      _e(2, 6000),
    ]);
    expect(
        n.any((PerfNote x) =>
            x.kind == PerfNoteKind.saved && (x.percent! - 0.4).abs() < 1e-9),
        isTrue);
  });

  test('at most three notes', () {
    final List<PerfNote> n = _notes(<Transaction>[
      _t(DateTime(2026, 12, 1), TransactionType.income, 100000),
      _e(2, 30000, 'health'),
      _e(3, 2000, 'food'),
      _e(2, 5000, 'health', 11),
      _e(3, 2000, 'food', 11),
    ]);
    expect(n.length, lessThanOrEqualTo(PerfNotes.max));
  });

  test('days without spending and the biggest day, by day', () {
    final List<PerfNote> n = PerfNotes.of(PerfData.build(<Transaction>[
      _e(2, 500),
      _e(9, 4000),
    ], PerfPeriod.month, 'EUR', DateTime(2026, 12, 15, 9)));
    // No month before to compare with: the daily notes have room.
    final PerfNote days =
        n.firstWhere((PerfNote x) => x.kind == PerfNoteKind.noSpendDays);
    expect(days.count, 13);
    final PerfNote big =
        n.firstWhere((PerfNote x) => x.kind == PerfNoteKind.biggestDay);
    expect(big.date, DateTime(2026, 12, 9));
    expect(big.amount, const Money(4000, 'EUR'));
  });
}

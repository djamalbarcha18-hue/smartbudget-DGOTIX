import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/debts/domain/credit_ledger.dart';
import 'package:smartbudget/features/debts/domain/debt.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/wallets/domain/wallet.dart';

final DateTime _d = DateTime(2026, 12, 18);

Debt _tab({int original = 0, int paid = 0, bool credit = true}) => Debt(
      id: 'shop',
      party: 'Hanout Ali',
      type: DebtType.borrowed,
      original: Money(original, 'DZD'),
      paid: Money(paid, 'DZD'),
      createdAt: _d,
      credit: credit,
    );

Transaction _buy(String id, int minor, {String? debtId = 'shop'}) =>
    Transaction(
      id: id,
      date: _d,
      type: TransactionType.expense,
      category: 'الطعام',
      amount: Money(minor, 'DZD'),
      debtId: debtId,
      createdAt: _d,
    );

WalletMove _pay(int minor) => WalletMove(
      id: '${CreditLedger.paymentPrefix('shop')}x$minor',
      kind: MoveKind.adjustment,
      date: _d,
      amount: Money(-minor, 'DZD'),
      toId: Wallet.generalId,
      createdAt: _d,
    );

void main() {
  test('a tab is its purchases less its payments', () {
    final ({int bought, int paid}) t = CreditLedger.totals(
        _tab(),
        <Transaction>[_buy('a', 30000), _buy('b', 12000), _buy('c', 5000, debtId: null)],
        <WalletMove>[_pay(20000)]);
    expect(t.bought, 42000);
    expect(t.paid, 20000);
  });

  test('a tab out of step is put right; one in step is left alone', () {
    final List<Transaction> txns = <Transaction>[_buy('a', 30000)];
    final List<Debt> fixed = CreditLedger.outOfStep(
        <Debt>[_tab(), _tab(credit: false)], txns, const <WalletMove>[]);
    expect(fixed, hasLength(1));
    expect(fixed.single.original.minorUnits, 30000);
    expect(fixed.single.credit, isTrue);
    expect(
        CreditLedger.outOfStep(
            <Debt>[_tab(original: 30000)], txns, const <WalletMove>[]),
        isEmpty);
  });

  test('the same shop is found whatever the case and spaces', () {
    expect(CreditLedger.find(<Debt>[_tab()], '  hanout   ALI ', 'DZD'),
        isNotNull);
    expect(CreditLedger.find(<Debt>[_tab()], 'Hanout Ali', 'EUR'), isNull);
  });

  test('a purchase on credit takes nothing from the wallet; paying does', () {
    final Wallet general = Wallet(
        id: Wallet.generalId,
        name: '',
        type: WalletType.cash,
        opening: const Money(100000, 'DZD'),
        createdAt: _d);
    final Map<String, int> before = WalletMath.balances(
      wallets: <Wallet>[general],
      txns: <Transaction>[_buy('a', 30000), _buy('c', 5000, debtId: null)],
      moves: const <WalletMove>[],
      creditDebts: <String>{'shop'},
    );
    expect(before[Wallet.generalId], 95000);
    final Map<String, int> after = WalletMath.balances(
      wallets: <Wallet>[general],
      txns: <Transaction>[_buy('a', 30000), _buy('c', 5000, debtId: null)],
      moves: <WalletMove>[_pay(30000)],
      creditDebts: <String>{'shop'},
    );
    expect(after[Wallet.generalId], 65000);
  });

  test('the link survives saving and loading', () {
    final Transaction t = Transaction.fromJson(_buy('a', 100).toJson());
    expect(t.debtId, 'shop');
    expect(Debt.fromJson(_tab().toJson()).credit, isTrue);
    expect(Debt.fromJson(_tab(credit: false).toJson()).credit, isFalse);
  });
}

/// Shop tabs ("on credit"): purchases recorded on a credit [Debt] and the
/// payments made on it. A purchase is an expense the day it was bought but
/// takes nothing from a wallet; a payment takes money from a wallet (as a
/// wallet move, never an expense), so nothing is counted twice. The debt's
/// amounts are always worked out from the two, never typed. Pure Dart.
library;

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/debts/domain/debt.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/wallets/domain/wallet.dart';

abstract final class CreditLedger {
  /// Payment moves are told apart by their id.
  static String paymentPrefix(String debtId) => 'credit-$debtId-';

  static bool isPaymentOf(WalletMove m, String debtId) =>
      m.kind == MoveKind.adjustment && m.id.startsWith(paymentPrefix(debtId));

  /// The purchases recorded on [debt], newest first.
  static List<Transaction> purchases(Debt debt, List<Transaction> txns) =>
      <Transaction>[
        for (final Transaction t in txns)
          if (t.debtId == debt.id && t.isExpense) t,
      ]..sort((Transaction a, Transaction b) => b.date.compareTo(a.date));

  /// The payments made on [debt], newest first.
  static List<WalletMove> payments(Debt debt, List<WalletMove> moves) =>
      <WalletMove>[
        for (final WalletMove m in moves)
          if (isPaymentOf(m, debt.id)) m,
      ]..sort((WalletMove a, WalletMove b) => b.date.compareTo(a.date));

  /// What was bought and what was paid on [debt], in its currency.
  static ({int bought, int paid}) totals(
      Debt debt, List<Transaction> txns, List<WalletMove> moves) {
    final String currency = debt.original.currencyCode;
    int bought = 0;
    for (final Transaction t in purchases(debt, txns)) {
      final Transaction? v = t.inCurrency(currency);
      if (v != null) bought += v.amount.minorUnits;
    }
    int paid = 0;
    for (final WalletMove m in payments(debt, moves)) {
      if (m.amount.currencyCode == currency) paid -= m.amount.minorUnits;
    }
    return (bought: bought, paid: paid);
  }

  /// The credit debts whose stored amounts no longer match their purchases
  /// and payments (one was added, edited or deleted), with the right ones.
  static List<Debt> outOfStep(
      List<Debt> debts, List<Transaction> txns, List<WalletMove> moves) {
    final List<Debt> out = <Debt>[];
    for (final Debt d in debts) {
      if (!d.credit) continue;
      final ({int bought, int paid}) t = totals(d, txns, moves);
      if (t.bought == d.original.minorUnits && t.paid == d.paid.minorUnits) {
        continue;
      }
      final String c = d.original.currencyCode;
      out.add(d.copyWith(original: Money(t.bought, c), paid: Money(t.paid, c)));
    }
    return out;
  }

  /// A shop name as compared: no case, no extra spaces.
  static String normalize(String name) =>
      name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

  /// The credit debt with [party] in [currency], if there is one.
  static Debt? find(List<Debt> debts, String party, String currency) {
    final String key = normalize(party);
    for (final Debt d in debts) {
      if (d.credit &&
          d.original.currencyCode == currency &&
          normalize(d.party) == key) {
        return d;
      }
    }
    return null;
  }

  /// The ids of the credit debts: purchases on them take nothing from a
  /// wallet.
  static Set<String> creditIds(List<Debt> debts) =>
      <String>{for (final Debt d in debts) if (d.credit) d.id};
}

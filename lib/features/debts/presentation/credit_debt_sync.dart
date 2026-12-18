import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/features/debts/application/debts_controller.dart';
import 'package:smartbudget/features/debts/domain/credit_ledger.dart';
import 'package:smartbudget/features/debts/domain/debt.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/wallets/application/wallets_controller.dart';
import 'package:smartbudget/features/wallets/domain/wallet.dart';

/// Keeps every credit debt's amounts equal to its purchases and payments,
/// whatever screen added, edited or deleted one ([CreditLedger.outOfStep]).
/// Invisible; wraps the routed page. Runs only once all three lists are
/// loaded, so a list still loading never zeroes a debt.
class CreditDebtSync extends ConsumerStatefulWidget {
  const CreditDebtSync({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<CreditDebtSync> createState() => _CreditDebtSyncState();
}

class _CreditDebtSyncState extends ConsumerState<CreditDebtSync> {
  bool _running = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual<AsyncValue<List<Debt>>>(
        debtsProvider, (_, __) => _sync(), fireImmediately: true);
    ref.listenManual<AsyncValue<List<Transaction>>>(
        transactionsProvider, (_, __) => _sync());
    ref.listenManual<AsyncValue<List<WalletMove>>>(
        walletMovesProvider, (_, __) => _sync());
  }

  Future<void> _sync({bool again = true}) async {
    if (_running) return;
    final List<Debt>? debts = ref.read(debtsProvider).valueOrNull;
    final List<Transaction>? txns = ref.read(transactionsProvider).valueOrNull;
    final List<WalletMove>? moves = ref.read(walletMovesProvider).valueOrNull;
    if (debts == null || txns == null || moves == null) return;
    if (!debts.any((Debt d) => d.credit)) return;
    final List<Debt> fix = CreditLedger.outOfStep(debts, txns, moves);
    if (fix.isEmpty) return;
    _running = true;
    bool ok = false;
    try {
      final DebtActions actions = ref.read(debtActionsProvider);
      for (final Debt d in fix) {
        await actions.update(d);
      }
      ok = true;
    } catch (_) {
      // Retried on the next change.
    } finally {
      _running = false;
    }
    // A change that came while this ran: check once more.
    if (ok && again && mounted) await _sync(again: false);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

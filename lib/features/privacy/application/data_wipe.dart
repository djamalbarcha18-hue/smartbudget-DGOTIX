import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/backup/application/backup_controller.dart';
import 'package:smartbudget/features/backup/domain/backup_model.dart';
import 'package:smartbudget/features/sync/application/sync_controller.dart';

final dataWipeProvider = Provider<DataWipe>(DataWipe.new);

/// "Erase my financial data" (Settings → Privacy): every record goes —
/// transactions, budgets, goals, debts and tabs, wallets, recurring items,
/// subscriptions, trips, metals, crypto, seasons, darets — on this device
/// and in the cloud copy, so sync doesn't bring them back. The account, the
/// plan, the settings and the user's own categories stay. The cloud's daily
/// snapshots are left to expire on their own: a way back for a while.
class DataWipe {
  DataWipe(this._ref);
  final Ref _ref;

  Future<void> eraseFinancialData() async {
    final BackupService backup = _ref.read(backupServiceProvider);
    final BackupData now = await backup.snapshot();
    final SyncController sync = _ref.read(syncControllerProvider.notifier);
    // Before the lists are emptied, so a round that starts meanwhile sends
    // the deletions too.
    sync.trustEmptying();
    await backup.replaceAll(
      BackupData(
        exportedAt: AppClock.now(),
        baseCurrency: now.baseCurrency,
        transactions: const [],
        budgets: const [],
        customIncome: now.customIncome,
        customExpense: now.customExpense,
      ),
      setBaseCurrency: false,
    );
    sync.trustEmptying();
    await sync.syncNow();
  }
}

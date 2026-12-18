import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/features/auth/application/mfa_gate.dart';
import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/core/network/connectivity.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/storage/account_keys.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/backup/application/backup_controller.dart';
import 'package:smartbudget/features/backup/application/backup_status_controller.dart';
import 'package:smartbudget/features/backup/domain/backup_model.dart';
import 'package:smartbudget/features/budget/application/budget_controller.dart';
import 'package:smartbudget/features/challenges/application/challenges_controller.dart';
import 'package:smartbudget/features/daret/application/daret_controller.dart';
import 'package:smartbudget/features/debts/application/debts_controller.dart';
import 'package:smartbudget/features/goals/application/goals_controller.dart';
import 'package:smartbudget/features/portfolio/application/portfolio_controller.dart';
import 'package:smartbudget/features/recurring/application/recurring_controller.dart';
import 'package:smartbudget/features/seasons/application/seasons_controller.dart';
import 'package:smartbudget/features/metals/application/metals_controller.dart';
import 'package:smartbudget/features/crypto_wallet/application/crypto_wallet_controller.dart';
import 'package:smartbudget/features/subscriptions/application/subscriptions_controller.dart';
import 'package:smartbudget/features/trips/application/trips_controller.dart';
import 'package:smartbudget/features/sync/data/sync_remote.dart';
import 'package:smartbudget/features/sync/domain/sync_merge.dart';
import 'package:smartbudget/features/sync/domain/sync_scope.dart';
import 'package:smartbudget/features/transactions/application/custom_categories_controller.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/wallets/application/wallets_controller.dart';
import 'package:smartbudget/features/billing/application/feature_gate_provider.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/core/storage/read_health.dart';
import 'package:smartbudget/features/sync/domain/sync_guard.dart';

enum SyncPhase { off, idle, syncing, offline, error }

class SyncStatus {
  const SyncStatus(this.phase, {this.lastSyncedAt});

  final SyncPhase phase;
  final DateTime? lastSyncedAt;

  SyncStatus copyWith({SyncPhase? phase, DateTime? lastSyncedAt}) =>
      SyncStatus(phase ?? this.phase,
          lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt);
}

/// Whether there is a cloud to sync with (a real Supabase project).
final syncAvailableProvider = Provider<bool>((_) => AppEnv.hasSupabase);

/// The account's "sync across devices" setting (on by default).
final syncEnabledProvider =
    NotifierProvider<SyncEnabledController, bool>(SyncEnabledController.new);

class SyncEnabledController extends Notifier<bool> {
  static const String _base = 'sb_sync_enabled';

  @override
  bool build() {
    final String? account = ref.watch(currentAccountIdProvider);
    _load(account);
    return true;
  }

  Future<void> _load(String? account) async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      final bool? v = p.getBool(AccountKeys.of(_base, account));
      if (v != null && ref.read(currentAccountIdProvider) == account) state = v;
    } catch (_) {
      // Keep the default.
    }
  }

  Future<void> set(bool on) async {
    state = on;
    final SharedPreferences p = await SharedPreferences.getInstance();
    await p.setBool(
        AccountKeys.of(_base, ref.read(currentAccountIdProvider)), on);
  }
}

/// Keeps this device and the account's cloud copy in step, automatically:
/// shortly after any change, on start, when the connection comes back, when
/// the app returns to the screen and every few minutes. Changes are noticed
/// (and timed) even offline, so the newest change still wins once online.
/// See [SyncMerge].
final syncControllerProvider =
    NotifierProvider<SyncController, SyncStatus>(SyncController.new);

class SyncController extends Notifier<SyncStatus> {
  static const String _ledgerBase = 'sb_sync_ledger';
  static const String _lastBase = 'sb_sync_last';

  /// The cloud version this device last matched, and when it last downloaded
  /// the whole copy (see [_round]).
  static const String _seenBase = 'sb_sync_seen';
  static const String _fullBase = 'sb_sync_full';

  /// A device with nothing new to send checks the cloud version (a few bytes)
  /// instead of downloading the whole copy, but still downloads it at least
  /// this often, in case the version alone ever misses a change.
  static const Duration fullEvery = Duration(hours: 6);
  static const Duration afterChange = Duration(seconds: 4);
  static const Duration every = Duration(minutes: 10);

  /// Until when emptied lists are taken as the user's own deletions (after
  /// "Erase my financial data"), not as a storage problem: they reach the
  /// cloud copy, so the data doesn't come back. Null: the usual guard.
  DateTime? _trustEmptyingUntil;

  /// The user just erased their financial data on purpose: for the next
  /// two minutes, emptied lists are sent as deletions.
  void trustEmptying() => _trustEmptyingUntil =
      AppClock.now().add(const Duration(minutes: 2));

  String? _account;
  Timer? _timer;
  Timer? _periodic;
  AppLifecycleListener? _life;
  final List<StreamSubscription<Object?>> _subs =
      <StreamSubscription<Object?>>[];
  bool _running = false;
  bool _again = false;
  DateTime _quietUntil = DateTime.fromMillisecondsSinceEpoch(0);
  bool _disposed = false;

  /// Signed in, sync on and a cloud to sync with (set before listening, as a
  /// listener may fire while build() runs).
  bool _active = false;

  /// PRO (and the trial, and the beta) syncs everything; FREE syncs the
  /// basics for the last few months (see [SyncScope]).
  bool _full = false;

  @override
  SyncStatus build() {
    _disposed = false;
    _active = false;
    final String? account = ref.watch(currentAccountIdProvider);
    final bool enabled = ref.watch(syncEnabledProvider);
    ref.onDispose(_stop);
    // Everyone syncs; what is covered depends on the plan.
    _full = ref.watch(featureGateProvider(Feature.cloudSyncFull)).allowed;
    // Nothing is synced while the sign-in still owes its two-step code (the
    // database refuses that half-done session anyway).
    if (!ref.watch(syncAvailableProvider) ||
        account == null ||
        !enabled ||
        ref.watch(mfaRequiredProvider)) {
      return const SyncStatus(SyncPhase.off);
    }
    _account = account;
    _active = true;
    _start();
    _loadLast(account);
    return const SyncStatus(SyncPhase.idle);
  }

  void _start() {
    void changed() {
      if (AppClock.now().isBefore(_quietUntil)) return; // our own apply
      schedule(afterChange);
    }

    ref.listen(onlineProvider, (AsyncValue<bool>? prev, AsyncValue<bool> next) {
      if (next.valueOrNull == true && prev?.valueOrNull != true) {
        schedule(Duration.zero);
      }
    });
    ref.listen(transactionsProvider, (_, __) => changed());
    ref.listen(budgetsProvider, (_, __) => changed());
    ref.listen(goalsProvider, (_, __) => changed());
    ref.listen(debtsProvider, (_, __) => changed());
    ref.listen(projectsProvider, (_, __) => changed());
    ref.listen(recurringRulesProvider, (_, __) => changed());
    ref.listen(customCategoriesProvider, (_, __) => changed());
    ref.listen(baseCurrencyProvider, (_, __) => changed());
    for (final Stream<Object?> s in <Stream<Object?>>[
      ref.read(seasonStoreProvider).watchAll(),
      ref.read(daretStoreProvider).watchAll(),
      ref.read(challengeStoreProvider).watchAll(),
      ref.read(walletStoreProvider).watchAll(),
      ref.read(walletMoveStoreProvider).watchAll(),
      ref.read(tripStoreProvider).watchAll(),
      ref.read(metalStoreProvider).watchAll(),
      ref.read(metalSaleStoreProvider).watchAll(),
      ref.read(cryptoStoreProvider).watchAll(),
      ref.read(subscriptionStoreProvider).watchAll(),
    ]) {
      _subs.add(s.listen((_) => changed()));
    }
    _periodic = Timer.periodic(every, (_) => schedule(Duration.zero));
    _life = AppLifecycleListener(
      onResume: () => schedule(Duration.zero),
      onShow: () => schedule(Duration.zero),
    );
    schedule(const Duration(seconds: 2));
  }

  void _stop() {
    _disposed = true;
    _active = false;
    // May run twice (a rebuild, then the container going away).
    _timer?.cancel();
    _timer = null;
    _periodic?.cancel();
    _periodic = null;
    _life?.dispose();
    _life = null;
    for (final StreamSubscription<Object?> s in _subs) {
      s.cancel();
    }
    _subs.clear();
  }

  Future<void> _loadLast(String account) async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      final int? ms = p.getInt(AccountKeys.of(_lastBase, account));
      if (ms != null && !_disposed && _account == account) {
        state = state.copyWith(
            lastSyncedAt: DateTime.fromMillisecondsSinceEpoch(ms));
      }
    } catch (_) {}
  }

  /// Syncs after [delay] (a newer call replaces a pending one).
  void schedule(Duration delay) {
    if (_disposed || !_active) return;
    _timer?.cancel();
    _timer = Timer(delay, syncNow);
  }

  /// One sync round now (or right after the one running).
  Future<void> syncNow() async {
    if (_disposed || !_active) return;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      await _round();
    } catch (_) {
      if (!_disposed) state = state.copyWith(phase: SyncPhase.error);
    } finally {
      _running = false;
      if (_again && !_disposed) {
        _again = false;
        schedule(const Duration(seconds: 1));
      }
    }
  }

  Future<void> _round() async {
    final String account = _account!;
    final BackupService backup = ref.read(backupServiceProvider);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String ledgerKey = AccountKeys.of(_ledgerBase, account);
    final int now = AppClock.now().millisecondsSinceEpoch;

    // 1. Notice this device's changes (works offline). A base currency that
    //    is still only the language's suggestion isn't the user's choice: it
    //    must not replace the account's own.
    //    (Once this device has synced one, it stays, so it is never sent as
    //    a deletion.)
    final SyncScope scope =
        _full ? const SyncScope.full() : SyncScope.free(AppClock.now());
    Records all = await _records(backup);
    // The account was switched while reading: [all] may be the other
    // account's records. Nothing of it is written or sent.
    if (_disposed || _account != account) return;
    final Entries? stored = _ledger(prefs.getString(ledgerKey));
    final Entries ledger = scope.pruneLedger(
        stored ?? <String, Map<String, SyncEntry>>{}, all);
    final Records records = scope.local(all, ledger);
    if (!ref.read(baseCurrencyProvider.notifier).isChosen &&
        ledger['settings']?['baseCurrency'] == null) {
      records['settings']?.remove('baseCurrency');
    }
    Entries local = SyncMerge.detect(ledger, records, now);
    // A ledger that couldn't be read says nothing about when things changed:
    // the device's records count as the oldest, so newer cloud edits win.
    if (stored == null && _ledgerUnreadable(prefs.getString(ledgerKey))) {
      local = SyncGuard.untimed(local);
    }
    // Only deletions the device can trust are sent to the other devices
    // (all of them right after the user erased their data on purpose).
    final DateTime? trustUntil = _trustEmptyingUntil;
    final bool trusted =
        trustUntil != null && AppClock.now().isBefore(trustUntil);
    if (!trusted) {
      local = SyncGuard.withoutSuspectDeletions(ledger, local,
          readLoss: ReadHealth.lostSomething);
    }
    await prefs.setString(ledgerKey, jsonEncode(SyncMerge.ledgerToJson(local)));

    if (ref.read(isOfflineProvider)) {
      state = state.copyWith(phase: SyncPhase.offline);
      return;
    }
    state = state.copyWith(phase: SyncPhase.syncing);

    // 2. Merge with the cloud copy, apply, upload; again if another device
    //    uploaded in between.
    final SyncRemote remote = ref.read(syncRemoteProvider);
    final String seenKey = AccountKeys.of(_seenBase, account);
    final String fullKey = AccountKeys.of(_fullBase, account);

    // Nothing new on this device and the cloud copy is the version already
    // matched, recently downloaded in full: there is nothing to merge, so the
    // whole copy is not downloaded again (it is the largest thing the app
    // sends or receives, every few minutes).
    final int? seen = prefs.getInt(seenKey);
    final int? fullAt = prefs.getInt(fullKey);
    if (seen != null &&
        fullAt != null &&
        now - fullAt < fullEvery.inMilliseconds &&
        SyncMerge.same(local, ledger)) {
      final int? current = await remote.probe();
      if (_disposed || _account != account) return;
      if (current != null && current == seen) {
        await _markSynced(prefs, account);
        return;
      }
    }

    for (int attempt = 0; attempt < 3; attempt++) {
      final RemoteCopy copy = await remote.pull();
      if (_disposed || _account != account) return;
      final Entries cloudAll = SyncMerge.fromCloud(copy.doc);
      final Entries cloud = scope.cloudIn(cloudAll, local, all);
      final Entries held = scope.cloudHeld(cloudAll, local, all);
      Entries merged = SyncMerge.merge(local, cloud, now: now);
      // What the device holds afterwards: everything it had (so nothing
      // outside the scope is touched) with the merge applied on top.
      final Records target = scope.compose(all, merged);
      if (!SyncMerge.sameRecords(all, target)) {
        // Something was saved on this device while the cloud copy was
        // downloading: writing [target] now would erase it. Start over, so
        // the new change is noticed and merged too.
        final Records fresh = await _records(backup);
        if (_disposed || _account != account) return;
        if (!_sameData(fresh, all)) {
          _again = true;
          return;
        }
        _quietUntil = AppClock.now().add(const Duration(seconds: 3));
        await backup.replaceAll(
          BackupData.fromJson(SyncMerge.backupFromRecords(target)),
          setBaseCurrency: target['settings']?['baseCurrency'] != null,
        );
        all = await _records(backup);
        _quietUntil = AppClock.now().add(const Duration(seconds: 2));
        if (_disposed || _account != account) return;
      }
      merged = SyncMerge.rebase(merged, all);
      await prefs.setString(
          ledgerKey, jsonEncode(SyncMerge.ledgerToJson(merged)));
      local = merged;
      final bool unchanged = SyncMerge.same(merged, cloud);
      if (unchanged || await remote.push(
              SyncMerge.toCloud(scope.withHeld(merged, held)), copy)) {
        // The version this device now matches (an upload makes the next one).
        final int? matched = !copy.versioned
            ? null
            : unchanged
                ? copy.version
                : (copy.version ?? 0) + 1;
        if (matched == null) {
          await prefs.remove(seenKey);
        } else {
          await prefs.setInt(seenKey, matched);
        }
        await prefs.setInt(fullKey, now);
        await _markSynced(prefs, account);
        return;
      }
    }
    state = state.copyWith(phase: SyncPhase.error);
  }

  Future<void> _markSynced(SharedPreferences prefs, String account) async {
    final DateTime at = AppClock.now();
    await prefs.setInt(
        AccountKeys.of(_lastBase, account), at.millisecondsSinceEpoch);
    ref.read(backupStatusProvider.notifier).markBackedUp().ignore();
    state = SyncStatus(SyncPhase.idle, lastSyncedAt: at);
  }

  static Future<Records> _records(BackupService backup) async =>
      SyncMerge.recordsFromBackup((await backup.snapshot()).toJson());

  /// Whether [a] and [b] hold the same records, the settings aside (the round
  /// may leave the suggested base currency out of its copy on purpose).
  static bool _sameData(Records a, Records b) {
    Records data(Records r) => <String, Map<String, Map<String, dynamic>>>{
          for (final MapEntry<String, Map<String, Map<String, dynamic>>> c
              in r.entries)
            if (c.key != 'settings') c.key: c.value,
        };
    return SyncMerge.sameRecords(data(a), data(b));
  }

  /// The stored ledger; empty when there is none yet, null when the stored
  /// text couldn't be read.
  static Entries? _ledger(String? raw) {
    if (raw == null || raw.isEmpty) return <String, Map<String, SyncEntry>>{};
    try {
      return SyncMerge.ledgerFromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static bool _ledgerUnreadable(String? raw) =>
      raw != null && raw.isNotEmpty && _ledger(raw) == null;
}

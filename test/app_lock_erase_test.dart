/// "Forgot PIN" → erase: nothing of the account may be reachable afterwards.
/// On Android the app restarts in place, so what stays in memory (the signed
/// in account) or in the device database would open without the PIN.
library;

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb.dart' as idb;
import 'package:idb_shim/idb_client_memory.dart' show newIdbFactoryMemory;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/storage/local_db.dart';
import 'package:smartbudget/core/storage/record_lists.dart';
import 'package:smartbudget/features/app_lock/application/app_lock_controller.dart';
import 'package:smartbudget/features/app_lock/data/lock_store.dart';
import 'package:smartbudget/features/app_lock/domain/lock_config.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/auth/data/fake_auth_repository.dart';
import 'package:smartbudget/features/auth/domain/auth_failure.dart';
import 'package:smartbudget/features/auth/domain/auth_repository.dart';
import 'package:smartbudget/features/reminders/data/reminder_notifications.dart';
import 'package:smartbudget/features/sadaqah/data/sadaqah_notifications.dart';
import 'package:smartbudget/features/subscriptions/data/subscription_notifications.dart';
import 'package:smartbudget/features/transactions/data/fake_transaction_repository.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

const String _uid = '11111111-1111-4111-8111-111111111111';

class _Reminders extends Fake implements ReminderNotifications {
  int cancelled = 0;
  @override
  Future<void> cancel() async => cancelled++;
}

class _Subscriptions extends Fake implements SubscriptionNotifications {
  int cancelled = 0;
  @override
  Future<void> cancel() async => cancelled++;
}

class _Sadaqah extends Fake implements SadaqahNotifications {
  int cancelled = 0;
  @override
  Future<void> cancel() async => cancelled++;
}

/// The server can't be told, but the session ends on the device.
class _OfflineAuth extends FakeAuthRepository {
  @override
  Future<void> signOut() async {
    await super.signOut();
    throw const AuthFailure(AuthFailureKind.network);
  }
}

/// The session couldn't be ended at all.
class _StuckAuth extends FakeAuthRepository {
  @override
  Future<void> signOut() async =>
      throw const AuthFailure(AuthFailureKind.unknown);
}

class _StuckLists extends PrefsRecordLists {
  const _StuckLists();
  @override
  Future<void> eraseAll() async => throw StateError('stuck');
}

Future<List<String>> _transactions() async {
  final FakeTransactionRepository repo =
      FakeTransactionRepository(userId: _uid);
  await repo.watchAll().first;
  return <String>[for (final Transaction t in repo.current) t.id];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Reminders reminders;
  late _Subscriptions subscriptions;
  late _Sadaqah sadaqah;
  late idb.IdbFactory factory;

  setUp(() async {
    reminders = _Reminders();
    subscriptions = _Subscriptions();
    sadaqah = _Sadaqah();
    ReminderNotifications.instance = reminders;
    SubscriptionNotifications.instance = subscriptions;
    SadaqahNotifications.instance = sadaqah;
    factory = newIdbFactoryMemory();
    RecordLists.current = LocalDbRecordLists(factory);
    SharedPreferences.resetStatic();
    SharedPreferences.setMockInitialValues(<String, Object>{
      'sb_auth_uid': _uid,
      'sb_auth_email': 'user@example.com',
      'sb_txns_$_uid': jsonEncode(<Object>[
        Transaction(
          id: 'salary',
          date: DateTime(2026, 12, 1),
          type: TransactionType.income,
          category: 'الراتب',
          amount: const Money(9000000, 'DZD'),
          createdAt: DateTime(2026, 12, 1),
        ).toJson(),
      ]),
    });
    await LockStore.save(const LockConfig().withPin('1234'));
  });

  tearDown(() => RecordLists.current = const PrefsRecordLists());

  /// The app as it is opened: what the device kept, and the account.
  Future<ProviderContainer> open({AuthRepository? auth}) async {
    final LockConfig lock = await LockStore.load();
    final ProviderContainer pc = ProviderContainer(overrides: <Override>[
      initialLockConfigProvider.overrideWithValue(lock),
      if (auth != null) authRepositoryProvider.overrideWithValue(auth),
    ]);
    addTearDown(pc.dispose);
    pc.listen(authControllerProvider, (_, __) {});
    for (int i = 0;
        i < 100 &&
            pc.read(authControllerProvider).status == AuthStatus.unknown;
        i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    return pc;
  }

  test('the records, the account and the PIN are all gone', () async {
    final ProviderContainer pc = await open();
    expect(pc.read(appLockProvider).locked, isTrue);
    expect(pc.read(authControllerProvider).isAuthenticated, isTrue);
    expect(await _transactions(), <String>['salary']);

    expect(await pc.read(appLockProvider.notifier).eraseDevice(), isTrue);
    expect(pc.read(authRepositoryProvider).currentUser, isNull);
    expect(reminders.cancelled, 1);
    expect(subscriptions.cancelled, 1);
    expect(sadaqah.cancelled, 1);

    // Opened again on the same device database.
    RecordLists.current = LocalDbRecordLists(factory);
    final ProviderContainer again = await open();
    expect(again.read(appLockProvider).locked, isFalse);
    expect(again.read(authControllerProvider).isAuthenticated, isFalse);
    expect(await _transactions(), isEmpty);
  });

  test('offline, the erase still goes through', () async {
    final ProviderContainer pc = await open(auth: _OfflineAuth());
    expect(await pc.read(appLockProvider.notifier).eraseDevice(), isTrue);
    expect((await LockStore.load()).enabled, isFalse);
  });

  test('while the account is still signed in, the lock stays', () async {
    final ProviderContainer pc = await open(auth: _StuckAuth());
    expect(await pc.read(appLockProvider.notifier).eraseDevice(), isFalse);
    expect(pc.read(appLockProvider).locked, isTrue);
    expect((await LockStore.load()).matches('1234'), isTrue);
  });

  test('when the records cannot be erased, the lock stays', () async {
    final ProviderContainer pc = await open();
    RecordLists.current = const _StuckLists();
    expect(await pc.read(appLockProvider.notifier).eraseDevice(), isFalse);
    expect(pc.read(appLockProvider).locked, isTrue);
    expect((await LockStore.load()).matches('1234'), isTrue);
  });
}

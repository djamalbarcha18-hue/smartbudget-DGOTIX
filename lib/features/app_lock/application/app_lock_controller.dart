import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/app_lock/data/device_auth.dart';
import 'package:smartbudget/features/app_lock/data/lock_store.dart';
import 'package:smartbudget/features/app_lock/domain/lock_config.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/reminders/data/reminder_notifications.dart';
import 'package:smartbudget/features/sadaqah/data/sadaqah_notifications.dart';
import 'package:smartbudget/features/subscriptions/data/subscription_notifications.dart';

/// The settings read at startup (overridden in main) so a locked app never
/// flashes its content before the lock screen.
final initialLockConfigProvider =
    Provider<LockConfig>((ref) => const LockConfig());

/// Wrong attempts saved before the app was closed (overridden in main), so a
/// restart doesn't reset the lock-out.
final initialLockAttemptsProvider =
    Provider<LockAttempts>((ref) => const LockAttempts());

final deviceAuthAvailableProvider =
    FutureProvider<bool>((ref) => deviceAuthAvailable());

class AppLockState {
  const AppLockState({
    required this.config,
    required this.locked,
    this.failures = 0,
    this.retryAt,
  });

  final LockConfig config;
  final bool locked;
  final int failures;
  final DateTime? retryAt;

  AppLockState copyWith({
    LockConfig? config,
    bool? locked,
    int? failures,
    DateTime? retryAt,
    bool clearRetry = false,
  }) =>
      AppLockState(
        config: config ?? this.config,
        locked: locked ?? this.locked,
        failures: failures ?? this.failures,
        retryAt: clearRetry ? null : retryAt ?? this.retryAt,
      );
}

enum PinResult { ok, wrong, waiting }

final appLockProvider =
    NotifierProvider<AppLockController, AppLockState>(AppLockController.new);

class AppLockController extends Notifier<AppLockState> {
  DateTime? _hiddenAt;

  @override
  AppLockState build() {
    final LockConfig c = ref.watch(initialLockConfigProvider);
    final LockAttempts a = ref.watch(initialLockAttemptsProvider);
    return AppLockState(
      config: c,
      locked: c.enabled,
      failures: c.enabled ? a.failures : 0,
      retryAt: c.enabled ? a.retryAt : null,
    );
  }

  Duration get waitRemaining {
    final DateTime? at = state.retryAt;
    if (at == null) return Duration.zero;
    final Duration d = at.difference(AppClock.now());
    return d.isNegative ? Duration.zero : d;
  }

  PinResult unlockWithPin(String pin) {
    if (waitRemaining > Duration.zero) return PinResult.waiting;
    if (state.config.matches(pin)) {
      state = state.copyWith(locked: false, failures: 0, clearRetry: true);
      _persistAttempts();
      return PinResult.ok;
    }
    _fail();
    return PinResult.wrong;
  }

  /// "Forgot PIN": checks the recovery code without unlocking yet (a new PIN
  /// comes first). Wrong codes count toward the same lock-out as PINs.
  PinResult checkRecovery(String code) {
    if (waitRemaining > Duration.zero) return PinResult.waiting;
    if (state.config.matchesRecovery(code)) {
      state = state.copyWith(failures: 0, clearRetry: true);
      _persistAttempts();
      return PinResult.ok;
    }
    _fail();
    return PinResult.wrong;
  }

  /// Sets [newPin] after a valid recovery [code] and returns the NEW recovery
  /// code (the used one is retired). The app stays locked until
  /// [finishRecovery], so the new code can be shown first.
  Future<String?> resetWithRecovery(String code, String newPin) async {
    if (!state.config.matchesRecovery(code)) return null;
    final String fresh = RecoveryCode.generate();
    await _save(state.config.withPin(newPin).withRecovery(fresh),
        locked: true);
    return fresh;
  }

  void finishRecovery() => state = state.copyWith(locked: false);

  void _fail() {
    final int f = state.failures + 1;
    final Duration wait = lockoutAfter(f);
    state = state.copyWith(
      failures: f,
      retryAt: wait == Duration.zero ? null : AppClock.now().add(wait),
      clearRetry: wait == Duration.zero,
    );
    _persistAttempts();
  }

  void _persistAttempts() => LockStore.saveAttempts(
      LockAttempts(failures: state.failures, retryAt: state.retryAt));

  Future<bool> unlockWithDevice() async {
    final String? id = state.config.credentialId;
    if (id == null) return false;
    final bool ok = await verifyDeviceAuth(id);
    if (ok) {
      state = state.copyWith(locked: false, failures: 0, clearRetry: true);
      _persistAttempts();
    }
    return ok;
  }

  void lock() {
    if (state.config.enabled) state = state.copyWith(locked: true);
  }

  void onHidden() => _hiddenAt = AppClock.now();

  void onShown() {
    final DateTime? at = _hiddenAt;
    _hiddenAt = null;
    if (at == null || !state.config.enabled || state.locked) return;
    final Duration away = AppClock.now().difference(at);
    if (away >= Duration(minutes: state.config.autoLockMinutes)) lock();
  }

  bool checkPin(String pin) => state.config.matches(pin);

  /// Changes the PIN (the recovery code stays valid).
  Future<void> setPin(String pin) => _save(state.config.withPin(pin));

  /// Turns the lock on with [pin] and returns its recovery code, which is
  /// shown once and never stored in clear.
  Future<String> enable(String pin) async {
    final String code = RecoveryCode.generate();
    await _save(state.config.withPin(pin).withRecovery(code));
    return code;
  }

  /// Replaces the recovery code (the old one stops working).
  Future<String> newRecoveryCode() async {
    final String code = RecoveryCode.generate();
    await _save(state.config.withRecovery(code));
    return code;
  }

  Future<void> disable() => _save(const LockConfig());

  Future<void> setAutoLock(int minutes) =>
      _save(state.config.copyWith(autoLockMinutes: minutes));

  Future<bool> enableDeviceUnlock(String userName) async {
    final String? id = await registerDeviceAuth(userName: userName);
    if (id == null) return false;
    await _save(state.config.copyWith(credentialId: id));
    return true;
  }

  Future<void> disableDeviceUnlock() =>
      _save(state.config.copyWith(clearCredential: true));

  /// "Forgot PIN": signs out, erases this device's data and starts over.
  /// False when that couldn't be done; the app then stays locked.
  Future<bool> eraseAndRestart() async {
    if (!await eraseDevice()) return false;
    reloadApp();
    return true;
  }

  /// Signs out, then erases this device's data (the PIN last).
  ///
  /// Signed out first: on Android the app restarts in place, so an account
  /// left signed in would open again without the PIN and bring its records
  /// back from the cloud. It also ends sync, so what is erased here is never
  /// taken for deletions in the cloud copy.
  @visibleForTesting
  Future<bool> eraseDevice() async {
    try {
      await ref
          .read(authControllerProvider.notifier)
          .signOut()
          .timeout(const Duration(seconds: 6));
    } catch (_) {
      // Offline: the server isn't told, but the session is gone here (checked
      // next).
    }
    if (ref.read(authRepositoryProvider).currentUser != null) return false;
    try {
      await LockStore.eraseDevice();
    } catch (_) {
      return false;
    }
    await _cancelReminders();
    return true;
  }

  /// Reminders already handed to the phone name subscriptions and would still
  /// show after the erase.
  static Future<void> _cancelReminders() async {
    for (final Future<void> Function() cancel in <Future<void> Function()>[
      () => ReminderNotifications.instance.cancel(),
      () => SubscriptionNotifications.instance.cancel(),
      () => SadaqahNotifications.instance.cancel(),
    ]) {
      try {
        await cancel().timeout(const Duration(seconds: 3));
      } catch (_) {
        // Best effort: the data itself is gone.
      }
    }
  }

  Future<void> _save(LockConfig c, {bool locked = false}) async {
    await LockStore.save(c);
    state = state.copyWith(config: c, locked: locked);
  }
}

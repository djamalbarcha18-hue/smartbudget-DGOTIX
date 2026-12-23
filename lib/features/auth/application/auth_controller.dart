import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/features/auth/data/device_data_adoption.dart';
import 'package:smartbudget/features/auth/data/fake_auth_repository.dart';
import 'package:smartbudget/features/auth/data/supabase_auth_repository.dart';
import 'package:smartbudget/features/auth/domain/auth_repository.dart';
import 'package:smartbudget/features/auth/domain/auth_user.dart';

/// Binds the active [AuthRepository]: real Supabase when configured, else the
/// local dev backend (fake). This is the single switch between demo and
/// production — no UI or business code depends on the concrete backend.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final AuthRepository repo =
      AppEnv.hasSupabase ? SupabaseAuthRepository() : FakeAuthRepository();
  ref.onDispose(repo.dispose);
  return repo;
});

enum AuthStatus { unknown, authenticated, unauthenticated }

@immutable
class AuthState {
  const AuthState({required this.status, this.user});

  const AuthState.unknown()
      : status = AuthStatus.unknown,
        user = null;

  final AuthStatus status;
  final AuthUser? user;

  bool get isAuthenticated => status == AuthStatus.authenticated;

  AuthState _resolved(AuthUser? user) => AuthState(
        status: user != null
            ? AuthStatus.authenticated
            : AuthStatus.unauthenticated,
        user: user,
      );
}

/// Holds auth state and exposes the auth actions to the UI. Actions throw
/// [AuthFailure] on error; state itself is driven by the repository stream, so
/// there is a single source of truth for "who is signed in".
/// Whether «Continue with Google» is offered (see [AppEnv.googleSignIn]).
final googleSignInEnabledProvider =
    Provider<bool>((ref) => AppEnv.googleSignIn);

/// The e-mail address typed on one of the sign-in, sign-up and reset screens,
/// so moving to another doesn't ask for it again. In memory only, and forgotten
/// once somebody is signed in.
final authEmailDraftProvider = StateProvider<String>((ref) => '');

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);

/// The signed-in account's id (null when signed out). Changes only when
/// another account signs in or out, so data kept per account reloads then.
final currentAccountIdProvider = Provider<String?>((ref) =>
    ref.watch(authControllerProvider.select((AuthState s) => s.user?.id)));

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    final AuthRepository repo = ref.watch(authRepositoryProvider);
    final StreamSubscription<AuthUser?> sub = repo
        .authStateChanges()
        .asyncMap(_adoptDeviceData)
        .listen((AuthUser? user) {
      state = state._resolved(user);
      if (user != null && ref.read(authEmailDraftProvider).isNotEmpty) {
        ref.read(authEmailDraftProvider.notifier).state = '';
      }
    }, onError: (Object _) {
      // The session couldn't be refreshed (no connection): it is tried again,
      // and whoever is signed in stays signed in.
    });
    ref.onDispose(sub.cancel);
    return const AuthState.unknown();
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  /// Runs before the user is published, so per-user stores load the moved
  /// data rather than an empty account.
  static Future<AuthUser?> _adoptDeviceData(AuthUser? user) async {
    if (user == null || !AppEnv.hasSupabase) return user;
    try {
      await adoptDeviceData(await SharedPreferences.getInstance(), user);
    } catch (_) {
      // Best-effort: the old data stays where it was.
    }
    return user;
  }

  Future<void> signIn({
    required String email,
    required String password,
    String? captchaToken,
  }) =>
      _repo.signIn(email: email, password: password, captchaToken: captchaToken);

  /// False when the e-mail address must be confirmed before signing in.
  Future<bool> signUp({
    required String email,
    required String password,
    String? displayName,
    String? captchaToken,
  }) async =>
      await _repo.signUp(
          email: email,
          password: password,
          displayName: displayName,
          captchaToken: captchaToken) !=
      null;

  /// Opens Google's sign-in; the router follows once the session arrives.
  Future<void> signInWithGoogle() => _repo.signInWithGoogle();

  Future<void> signInWithGoogleIdToken(
          {required String idToken, required String nonce}) =>
      _repo.signInWithGoogleIdToken(idToken: idToken, nonce: nonce);

  Future<void> signOut() => _repo.signOut();

  /// Signs out on every device, this one included.
  Future<void> signOutEverywhere() => _repo.signOutEverywhere();

  Future<void> sendPasswordReset({required String email, String? captchaToken}) =>
      _repo.sendPasswordReset(email: email, captchaToken: captchaToken);

  Future<void> resendConfirmation({required String email, String? captchaToken}) =>
      _repo.resendConfirmation(email: email, captchaToken: captchaToken);

  Future<void> resetPasswordWithCode({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      _repo.resetPasswordWithCode(
          email: email, code: code, newPassword: newPassword);
}

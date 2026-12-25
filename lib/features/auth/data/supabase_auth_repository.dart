import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'package:smartbudget/features/auth/data/google_native.dart';
import 'package:smartbudget/features/auth/domain/auth_failure.dart';
import 'package:smartbudget/features/auth/domain/auth_repository.dart';
import 'package:smartbudget/features/auth/domain/auth_user.dart';
import 'package:smartbudget/features/auth/domain/google_nonce.dart';

/// Real authentication backed by Supabase.
///
/// Bound only when SUPABASE_URL/ANON_KEY are configured (see AppEnv). Provider
/// exceptions are mapped to the backend-agnostic [AuthFailure] so the UI never
/// depends on the Supabase SDK.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository() : _client = sb.Supabase.instance.client;

  final sb.SupabaseClient _client;

  @override
  Stream<AuthUser?> authStateChanges() =>
      // The library replays every past event to a new listener. After the app
      // restarts in place (AppRestart) that includes the sign-in of an account
      // signed out since: without a session now, nobody is signed in.
      _client.auth.onAuthStateChange.map((sb.AuthState s) =>
          _client.auth.currentSession == null ? null : _map(s.session?.user));

  @override
  AuthUser? get currentUser => _map(_client.auth.currentUser);

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
    String? captchaToken,
  }) async {
    try {
      final sb.AuthResponse res = await _client.auth.signInWithPassword(
          email: email.trim(), password: password, captchaToken: captchaToken);
      final AuthUser? user = _map(res.user);
      if (user == null) throw const AuthFailure(AuthFailureKind.unknown);
      return user;
    } on sb.AuthException catch (e) {
      throw authFailureOf(e);
    } catch (e) {
      throw AuthFailure(AuthFailureKind.unknown, e.toString());
    }
  }

  @override
  Future<AuthUser?> signUp({
    required String email,
    required String password,
    String? displayName,
    String? captchaToken,
  }) async {
    try {
      final sb.AuthResponse res = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        captchaToken: captchaToken,
        data: displayName != null && displayName.trim().isNotEmpty
            ? <String, dynamic>{'display_name': displayName.trim()}
            : null,
      );
      final sb.User? created = res.user;
      if (created == null) throw const AuthFailure(AuthFailureKind.unknown);
      // With e-mail confirmation on, signing up an address that already has
      // an account returns a placeholder user with no identities (and sends
      // nothing) instead of an error.
      if (created.identities?.isEmpty ?? false) {
        throw const AuthFailure(AuthFailureKind.emailAlreadyInUse);
      }
      // No session yet: the confirmation link must be opened first.
      if (res.session == null) return null;
      return _map(created);
    } on sb.AuthException catch (e) {
      throw authFailureOf(e);
    } catch (e) {
      throw AuthFailure(AuthFailureKind.unknown, e.toString());
    }
  }

  /// Where Google sends the user back: the site itself on the web, the app
  /// on Android (com.dgotix.smartbudget://login-callback, declared in the
  /// AndroidManifest). Both must be listed in Supabase > Authentication >
  /// URL Configuration > Redirect URLs.
  static const String appCallback = 'com.dgotix.smartbudget://login-callback';

  @override
  Future<void> signInWithGoogle() async {
    if (GoogleNative.supported) {
      final GoogleNonce nonce = GoogleNonce.create();
      final String token = await GoogleNative.idToken(nonce.hashed);
      return signInWithGoogleIdToken(idToken: token, nonce: nonce.raw);
    }
    try {
      final bool opened = await _client.auth.signInWithOAuth(
        sb.OAuthProvider.google,
        redirectTo: kIsWeb ? '${Uri.base.origin}/' : appCallback,
        authScreenLaunchMode: kIsWeb
            ? sb.LaunchMode.platformDefault
            : sb.LaunchMode.externalApplication,
      );
      if (!opened) throw const AuthFailure(AuthFailureKind.network);
    } on sb.AuthException catch (e) {
      throw authFailureOf(e);
    } on AuthFailure {
      rethrow;
    } catch (e) {
      throw AuthFailure(AuthFailureKind.unknown, e.toString());
    }
  }

  @override
  Future<void> signInWithGoogleIdToken({
    required String idToken,
    required String nonce,
  }) async {
    try {
      await _client.auth.signInWithIdToken(
        provider: sb.OAuthProvider.google,
        idToken: idToken,
        nonce: nonce,
      );
    } on sb.AuthException catch (e) {
      throw authFailureOf(e);
    } catch (e) {
      throw AuthFailure(AuthFailureKind.unknown, e.toString());
    }
  }

  @override
  Future<void> signOut() async {
    await GoogleNative.forget();
    await _client.auth.signOut();
  }

  @override
  Future<void> signOutEverywhere() async {
    await GoogleNative.forget();
    await _client.auth.signOut(scope: sb.SignOutScope.global);
  }

  @override
  Future<void> sendPasswordReset(
      {required String email, String? captchaToken}) async {
    try {
      await _client.auth
          .resetPasswordForEmail(email.trim(), captchaToken: captchaToken);
    } on sb.AuthException catch (e) {
      throw authFailureOf(e);
    } catch (e) {
      throw AuthFailure(AuthFailureKind.unknown, e.toString());
    }
  }

  @override
  Future<void> resetPasswordWithCode({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    // 1) Prove ownership of the email with the one-time recovery code. This
    //    opens a short recovery session.
    try {
      await _client.auth.verifyOTP(
        type: sb.OtpType.recovery,
        email: email.trim(),
        token: code.trim(),
      );
    } on sb.AuthRetryableFetchException catch (e) {
      // Not sent: the code is still good.
      throw authFailureOf(e);
    } on sb.AuthException catch (e) {
      final AuthFailure f = authFailureOf(e);
      throw f.kind == AuthFailureKind.rateLimited
          ? f
          : AuthFailure(AuthFailureKind.invalidCode, e.message);
    } catch (e) {
      throw AuthFailure(AuthFailureKind.network, e.toString());
    }

    // 2) Set the new password inside that session.
    try {
      await _client.auth.updateUser(sb.UserAttributes(password: newPassword));
    } on sb.AuthException catch (e) {
      // The password they "forgot", typed again: it is already the account's
      // password, and the code proved the e-mail is theirs. Signed in.
      if (!isSamePassword(e)) {
        // Don't leave a half-finished recovery session signed in.
        await _safeSignOut();
        final AuthFailure f = authFailureOf(e);
        throw f.kind == AuthFailureKind.network
            ? f
            : AuthFailure(AuthFailureKind.weakPassword, e.message);
      }
    } catch (e) {
      await _safeSignOut();
      throw AuthFailure(AuthFailureKind.unknown, e.toString());
    }

    // 3) A new password ends every other session (security audit 2026-12,
    //    M-2): whoever held a stolen session or device is signed out.
    //    Best effort: the password is already changed either way.
    try {
      await _client.auth.signOut(scope: sb.SignOutScope.others);
    } catch (_) {
      // The other sessions still expire with their refresh tokens.
    }
  }

  @override
  Future<void> resendConfirmation(
      {required String email, String? captchaToken}) async {
    try {
      await _client.auth.resend(
          type: sb.OtpType.signup,
          email: email.trim(),
          captchaToken: captchaToken);
    } on sb.AuthException catch (e) {
      throw authFailureOf(e);
    } catch (e) {
      throw AuthFailure(AuthFailureKind.unknown, e.toString());
    }
  }

  Future<void> _safeSignOut() async {
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Best-effort.
    }
  }

  @override
  void dispose() {}

  AuthUser? _map(sb.User? u) {
    if (u == null || u.email == null) return null;
    // The name the user typed at sign-up, else the one their Google account
    // carries (Google sign-in fills "full_name" / "name").
    final String name = <Object?>[
      u.userMetadata?['display_name'],
      u.userMetadata?['full_name'],
      u.userMetadata?['name'],
    ].whereType<String>().map((String s) => s.trim()).firstWhere(
        (String s) => s.isNotEmpty,
        orElse: () => '');
    return AuthUser(
      id: u.id,
      email: u.email!,
      displayName: name.isEmpty ? null : name,
      // Set by Google sign-in; absent for email accounts.
      avatarUrl: AuthUser.googleAvatarUrl(
          u.userMetadata?['avatar_url'] ?? u.userMetadata?['picture']),
    );
  }
}

/// What an error from Supabase Auth means for the user. Its error code decides
/// when there is one; the wording only for older answers without a code.
AuthFailure authFailureOf(sb.AuthException e) {
  // The request never got an answer (no connection, the server out of reach).
  // Checked first: the library quotes the failed address in the message, and
  // ".../token?grant_type=password" would read as a wrong code or password.
  if (e is sb.AuthRetryableFetchException) {
    return AuthFailure(
        e.statusCode == null ? AuthFailureKind.network : AuthFailureKind.unknown,
        e.message);
  }
  final AuthFailureKind? byCode = switch (e.code) {
    'over_request_rate_limit' ||
    'over_email_send_rate_limit' =>
      AuthFailureKind.rateLimited,
    'captcha_failed' => AuthFailureKind.captchaFailed,
    'user_already_exists' || 'email_exists' => AuthFailureKind.emailAlreadyInUse,
    'email_not_confirmed' => AuthFailureKind.emailNotConfirmed,
    'invalid_credentials' => AuthFailureKind.invalidCredentials,
    'otp_expired' => AuthFailureKind.invalidCode,
    'weak_password' => AuthFailureKind.weakPassword,
    _ => null,
  };
  if (byCode != null) return AuthFailure(byCode, e.message);
  if (e.statusCode == '429') {
    return AuthFailure(AuthFailureKind.rateLimited, e.message);
  }
  final String msg = e.message.toLowerCase();
  if (msg.contains('captcha')) {
    return AuthFailure(AuthFailureKind.captchaFailed, e.message);
  }
  if (msg.contains('already registered') || msg.contains('already in use')) {
    return AuthFailure(AuthFailureKind.emailAlreadyInUse, e.message);
  }
  if (msg.contains('not confirmed')) {
    return AuthFailure(AuthFailureKind.emailNotConfirmed, e.message);
  }
  if (msg.contains('invalid login') || msg.contains('invalid credentials')) {
    return AuthFailure(AuthFailureKind.invalidCredentials, e.message);
  }
  if (msg.contains('token') || msg.contains('otp') || msg.contains('expired')) {
    return AuthFailure(AuthFailureKind.invalidCode, e.message);
  }
  if (msg.contains('password')) {
    return AuthFailure(AuthFailureKind.weakPassword, e.message);
  }
  if (msg.contains('not found')) {
    return AuthFailure(AuthFailureKind.userNotFound, e.message);
  }
  if (msg.contains('network') || msg.contains('timeout')) {
    return AuthFailure(AuthFailureKind.network, e.message);
  }
  return AuthFailure(AuthFailureKind.unknown, e.message);
}

/// The new password equals the current one.
bool isSamePassword(sb.AuthException e) =>
    e.code == 'same_password' ||
    e.message.toLowerCase().contains('should be different from the old');

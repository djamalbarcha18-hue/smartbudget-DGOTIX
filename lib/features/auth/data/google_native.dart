import 'package:flutter/foundation.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/features/auth/domain/auth_failure.dart';

/// «Continue with Google» in the Android app: Google's own account window
/// (Credential Manager), without a browser. Google answers with an ID token
/// made for the website's client id, which Supabase already accepts, so the
/// same Google account opens the same SmartBudget account on both.
///
/// Google recognises the app by its package name and the SHA-1 of its signing
/// key: both keys (Google Play's and the upload key) need an Android OAuth
/// client in the same Google Cloud project (docs/GOOGLE_SIGN_IN.md).
abstract final class GoogleNative {
  static bool get supported =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      AppEnv.googleWebClientId.isNotEmpty;

  /// The ID token of the account the user picks. [hashedNonce] is written into
  /// it. Throws [AuthFailure] ([AuthFailureKind.cancelled] when the window is
  /// closed).
  static Future<String> idToken(String hashedNonce) async {
    final GoogleSignInPlatform google = GoogleSignInPlatform.instance;
    try {
      // On Android this only keeps the values for the next request.
      await google.init(InitParameters(
        serverClientId: AppEnv.googleWebClientId,
        nonce: hashedNonce,
      ));
      final AuthenticationResults r =
          await google.authenticate(const AuthenticateParameters());
      final String? token = r.authenticationTokens.idToken;
      if (token == null || token.isEmpty) {
        throw const AuthFailure(AuthFailureKind.unknown, 'no_id_token');
      }
      return token;
    } on GoogleSignInException catch (e) {
      throw failureOf(e);
    }
  }

  /// Forgets the chosen account on this phone, so the next sign-in asks again.
  static Future<void> forget() async {
    if (!supported) return;
    try {
      await GoogleSignInPlatform.instance.signOut(const SignOutParams());
    } catch (_) {
      // Best effort: the app's own session is what counts.
    }
  }

  /// Closing the window is no error. A signing key Google doesn't know is
  /// reported as "cancelled" too, with a code in the text: that one is said.
  static AuthFailure failureOf(GoogleSignInException e) {
    final String text = '${e.description ?? ''} ${e.details ?? ''}';
    final bool closed = e.code == GoogleSignInExceptionCode.canceled ||
        e.code == GoogleSignInExceptionCode.interrupted;
    final bool setup = text.contains('[16]') || text.contains('[28444]');
    if (closed && !setup) {
      return AuthFailure(AuthFailureKind.cancelled, text);
    }
    if (text.contains('[7]') || text.toLowerCase().contains('network')) {
      return AuthFailure(AuthFailureKind.network, text);
    }
    return AuthFailure(AuthFailureKind.unknown, text);
  }
}

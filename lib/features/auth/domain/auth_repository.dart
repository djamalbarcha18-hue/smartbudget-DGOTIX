import 'package:smartbudget/features/auth/domain/auth_user.dart';

/// Backend-agnostic authentication contract.
///
/// The presentation/application layers depend ONLY on this interface. Swapping
/// the fake dev backend for Supabase (or any other provider) is a one-line
/// provider override — no UI or business code changes.
abstract interface class AuthRepository {
  /// Emits the current user (or null when signed out) and every change after.
  Stream<AuthUser?> authStateChanges();

  /// The currently cached user, if any (synchronous best-effort).
  AuthUser? get currentUser;

  /// Throws [AuthFailure] on error.
  /// [captchaToken]: the human check's token, when one is required.
  Future<AuthUser> signIn({
    required String email,
    required String password,
    String? captchaToken,
  });

  /// Returns the signed-in user, or null when the account was created but the
  /// e-mail address must be confirmed (link sent by e-mail) before signing in.
  /// Throws [AuthFailure] on error.
  Future<AuthUser?> signUp({
    required String email,
    required String password,
    String? displayName,
    String? captchaToken,
  });

  /// Opens Google's sign-in (a browser page). The session arrives later
  /// through [authStateChanges] when the user comes back; a new Google user
  /// gets an account then. Throws [AuthFailure] when the page can't open.
  Future<void> signInWithGoogle();

  /// Signs in with the ID token Google's own button gave this site (web).
  /// [nonce] is the raw value whose SHA-256 was given to Google; the server
  /// checks the two match. A new Google user gets an account; one whose
  /// confirmed address already has an account signs into it. Throws
  /// [AuthFailure] on error.
  Future<void> signInWithGoogleIdToken({
    required String idToken,
    required String nonce,
  });

  Future<void> signOut();

  /// Signs this account out on every device, this one included (each
  /// session's refresh token is revoked on the server).
  Future<void> signOutEverywhere();

  /// Emails a one-time recovery code to [email]. Throws [AuthFailure] on
  /// error. For privacy it succeeds whether or not an account exists.
  Future<void> sendPasswordReset({required String email, String? captchaToken});

  /// Verifies the emailed recovery [code] and sets [newPassword]. On success
  /// the user is signed in. Throws [AuthFailure] ([AuthFailureKind.invalidCode]
  /// for a wrong/expired code, [AuthFailureKind.weakPassword] if the server
  /// rejects the password).
  Future<void> resetPasswordWithCode({
    required String email,
    required String code,
    required String newPassword,
  });

  /// Sends the sign-up confirmation e-mail to [email] again. Throws
  /// [AuthFailure] on error.
  Future<void> resendConfirmation({required String email, String? captchaToken});

  /// Release resources (close streams). Called on provider dispose.
  void dispose();
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'package:smartbudget/core/env/app_env.dart';

/// A two-step verification being set up: the new factor and what the
/// authenticator app needs (its link, the key, the QR code as SVG).
class MfaEnrollment {
  const MfaEnrollment({
    required this.factorId,
    required this.secret,
    required this.uri,
    required this.qrSvg,
  });

  final String factorId;
  final String secret;

  /// otpauth:// link: opens the authenticator app on the same phone.
  final String uri;

  /// The QR code as SVG markup, for a second device to scan.
  final String qrSvg;
}

/// Optional two-step verification (TOTP: a 6-digit code from an
/// authenticator app), through Supabase Auth (security audit 2026-12, M-3).
/// Once on, a new sign-in is only half done (aal1) until the code is given
/// (aal2); the database and the server functions refuse the half-done one.
class MfaService {
  const MfaService();

  bool get _ready =>
      AppEnv.hasSupabase &&
      sb.Supabase.instance.client.auth.currentSession != null;

  /// Whether this session still owes its code: signed in with the password
  /// only, on an account that has two-step verification on.
  bool needsChallenge() {
    if (!_ready) return false;
    final sb.AuthMFAGetAuthenticatorAssuranceLevelResponse r =
        sb.Supabase.instance.client.auth.mfa.getAuthenticatorAssuranceLevel();
    return r.currentLevel == sb.AuthenticatorAssuranceLevels.aal1 &&
        r.nextLevel == sb.AuthenticatorAssuranceLevels.aal2;
  }

  /// The verified authenticator of this account, or null when it is off.
  Future<String?> verifiedFactorId() async {
    if (!_ready) return null;
    final sb.AuthMFAListFactorsResponse r =
        await sb.Supabase.instance.client.auth.mfa.listFactors();
    return r.totp.isEmpty ? null : r.totp.first.id;
  }

  /// Starts the setup. An unfinished earlier setup is dropped first.
  Future<MfaEnrollment> enroll() async {
    final mfa = sb.Supabase.instance.client.auth.mfa;
    final sb.AuthMFAListFactorsResponse existing = await mfa.listFactors();
    for (final sb.Factor f in existing.all) {
      if (f.status != sb.FactorStatus.verified) await mfa.unenroll(f.id);
    }
    final sb.AuthMFAEnrollResponse e = await mfa.enroll(
        factorType: sb.FactorType.totp,
        issuer: 'SmartBudget',
        friendlyName: 'SmartBudget');
    final sb.TOTPEnrollment t = e.totp!;
    return MfaEnrollment(
        factorId: e.id, secret: t.secret, uri: t.uri, qrSvg: svgOf(t.qrCode));
  }

  /// Checks [code] for [factorId]: finishes a setup, or a sign-in.
  Future<void> verify(String factorId, String code) async {
    await sb.Supabase.instance.client.auth.mfa
        .challengeAndVerify(factorId: factorId, code: code.trim());
  }

  /// Ends every other session of this account (this device stays in).
  Future<void> signOutOthers() async {
    await sb.Supabase.instance.client.auth
        .signOut(scope: sb.SignOutScope.others);
  }

  /// Turns two-step verification off.
  Future<void> unenroll(String factorId) async {
    await sb.Supabase.instance.client.auth.mfa.unenroll(factorId);
  }

  /// The SVG markup of a QR code that may come as a data: URL.
  static String svgOf(String qr) {
    final int i = qr.indexOf('<svg');
    return i <= 0 ? qr : qr.substring(i);
  }
}

final mfaServiceProvider = Provider<MfaService>((_) => const MfaService());

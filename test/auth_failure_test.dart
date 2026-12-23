import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'package:smartbudget/features/auth/data/supabase_auth_repository.dart';
import 'package:smartbudget/features/auth/domain/auth_failure.dart';

void main() {
  AuthFailureKind kind(sb.AuthException e) => authFailureOf(e).kind;

  test('no connection is a network error, whatever address the message quotes', () {
    expect(
        kind(sb.AuthRetryableFetchException(
            message: 'ClientException with SocketException: Failed host lookup, '
                'uri=https://x.supabase.co/auth/v1/token?grant_type=password')),
        AuthFailureKind.network);
    expect(kind(sb.AuthRetryableFetchException(message: 'token', statusCode: '503')),
        AuthFailureKind.unknown);
  });

  test('the error code decides', () {
    AuthFailureKind of(String code) =>
        kind(sb.AuthException('x', statusCode: '400', code: code));
    expect(of('over_email_send_rate_limit'), AuthFailureKind.rateLimited);
    expect(of('over_request_rate_limit'), AuthFailureKind.rateLimited);
    expect(of('captcha_failed'), AuthFailureKind.captchaFailed);
    expect(of('user_already_exists'), AuthFailureKind.emailAlreadyInUse);
    expect(of('email_not_confirmed'), AuthFailureKind.emailNotConfirmed);
    expect(of('invalid_credentials'), AuthFailureKind.invalidCredentials);
    expect(of('otp_expired'), AuthFailureKind.invalidCode);
    expect(of('something_new'), AuthFailureKind.unknown);
  });

  test('without a code: the wording, and 429 is too many tries', () {
    expect(kind(const sb.AuthException('Invalid login credentials')),
        AuthFailureKind.invalidCredentials);
    expect(kind(const sb.AuthException('Email not confirmed')),
        AuthFailureKind.emailNotConfirmed);
    expect(
        kind(const sb.AuthException(
            'For security purposes, you can only request this after 59 seconds.',
            statusCode: '429')),
        AuthFailureKind.rateLimited);
  });

  test('the same password again is recognised', () {
    expect(isSamePassword(const sb.AuthException('x', code: 'same_password')), isTrue);
    expect(
        isSamePassword(const sb.AuthException(
            'New password should be different from the old password.')),
        isTrue);
    expect(isSamePassword(const sb.AuthException('Password is too weak', code: 'weak_password')),
        isFalse);
  });
}

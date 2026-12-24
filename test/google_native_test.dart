import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';

import 'package:smartbudget/features/auth/data/google_native.dart';
import 'package:smartbudget/features/auth/domain/auth_failure.dart';

void main() {
  AuthFailureKind kind(GoogleSignInExceptionCode code, [String? text]) =>
      GoogleNative.failureOf(GoogleSignInException(code: code, description: text)).kind;

  test('off without the client id', () => expect(GoogleNative.supported, isFalse));

  test('closing the window is not an error', () {
    expect(kind(GoogleSignInExceptionCode.canceled), AuthFailureKind.cancelled);
    expect(kind(GoogleSignInExceptionCode.interrupted), AuthFailureKind.cancelled);
  });

  test('a signing key Google does not know is said, not swallowed', () {
    expect(kind(GoogleSignInExceptionCode.canceled, '[16] Account reauth failed.'),
        AuthFailureKind.unknown);
    expect(
        kind(GoogleSignInExceptionCode.unknownError,
            '[28444] Developer console is not set up correctly.'),
        AuthFailureKind.unknown);
  });

  test('no connection', () {
    expect(kind(GoogleSignInExceptionCode.unknownError, '7: [7] NETWORK_ERROR'),
        AuthFailureKind.network);
  });
}

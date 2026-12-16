import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/auth/data/mfa_service.dart';

/// True while the signed-in session still owes its two-step verification
/// code: the app then shows only the code screen (and syncs nothing).
final mfaRequiredProvider =
    NotifierProvider<MfaGate, bool>(MfaGate.new);

class MfaGate extends Notifier<bool> {
  @override
  bool build() {
    // Read again for every account signed in.
    ref.watch(currentAccountIdProvider);
    return ref.watch(mfaServiceProvider).needsChallenge();
  }

  /// Reads the session again (after the code was accepted).
  void recheck() => state = ref.read(mfaServiceProvider).needsChallenge();
}

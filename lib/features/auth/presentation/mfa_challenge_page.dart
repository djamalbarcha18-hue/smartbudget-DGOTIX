import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/input/code_clipboard.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/ds_text_field.dart';
import 'package:smartbudget/design_system/components/latin_digits_formatter.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/auth/application/mfa_gate.dart';
import 'package:smartbudget/features/auth/data/mfa_service.dart';
import 'package:smartbudget/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';

/// After the password, on an account with two-step verification on: the
/// 6-digit code from the authenticator app. Nothing else of the app opens
/// until it is accepted (the router keeps the session here).
class MfaChallengePage extends ConsumerStatefulWidget {
  const MfaChallengePage({super.key});

  @override
  ConsumerState<MfaChallengePage> createState() => _MfaChallengePageState();
}

class _MfaChallengePageState extends ConsumerState<MfaChallengePage> {
  final TextEditingController _code = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final AppLocalizations l = AppLocalizations.of(context);
    final String code = _code.text.trim();
    if (code.length != 6) {
      AppNotify.warning(l.mfaWrongCode);
      return;
    }
    setState(() => _busy = true);
    try {
      final MfaService mfa = ref.read(mfaServiceProvider);
      final String? factor = await mfa.verifiedFactorId();
      if (!mounted) return;
      if (factor == null) {
        ref.read(mfaRequiredProvider.notifier).recheck();
        return;
      }
      await mfa.verify(factor, code);
      if (!mounted) return;
      ref.read(mfaRequiredProvider.notifier).recheck();
    } catch (_) {
      AppNotify.error(l.mfaWrongCode);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    return AuthScaffold(
      title: l.mfaTitle,
      subtitle: l.mfaChallengeBody,
      children: <Widget>[
        DsTextField(
          label: l.mfaCodeHint,
          controller: _code,
          keyboardType: TextInputType.number,
          autofocus: true,
          autofillHints: const <String>[AutofillHints.oneTimeCode],
          inputFormatters: <TextInputFormatter>[
            ...LatinDigitsFormatter.only,
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          onSubmitted: (_) => _verify(),
          onPaste: () async {
            final String code = await CodeClipboard.digits();
            if (code.isEmpty || !mounted) return;
            _code.text = code;
            if (code.length == 6) await _verify();
          },
        ),
        const SizedBox(height: DsSpacing.lg),
        DsButton(
          label: l.mfaVerify,
          expand: true,
          onPressed: _busy ? null : _verify,
        ),
        const SizedBox(height: DsSpacing.sm),
        TextButton(
          onPressed: _busy
              ? null
              : () => ref.read(authControllerProvider.notifier).signOut(),
          child: Text(l.authSignOut),
        ),
      ],
    );
  }
}

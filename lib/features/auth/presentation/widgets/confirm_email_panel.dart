import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/auth/presentation/auth_helpers.dart';
import 'package:smartbudget/features/auth/presentation/captcha/captcha.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// «Check your email»: the confirmation link was sent to [email]. From here
/// the user signs in once they opened it, or has it sent again (once a
/// minute, the server's own limit).
class ConfirmEmailPanel extends ConsumerStatefulWidget {
  const ConfirmEmailPanel({
    super.key,
    required this.email,
    required this.signingIn,
    required this.onSignIn,
    this.justSent = true,
  });

  final String email;
  final bool signingIn;
  final VoidCallback onSignIn;

  /// The first e-mail left just now: sending again waits a minute.
  final bool justSent;

  @override
  ConsumerState<ConfirmEmailPanel> createState() => _ConfirmEmailPanelState();
}

class _ConfirmEmailPanelState extends ConsumerState<ConfirmEmailPanel> {
  static const int _wait = 60;
  bool _sending = false;
  int _left = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.justSent) _startWait();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startWait() {
    _timer?.cancel();
    _left = _wait;
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted) return t.cancel();
      setState(() => _left--);
      if (_left <= 0) t.cancel();
    });
  }

  Future<void> _resend() async {
    final AppLocalizations l = AppLocalizations.of(context);
    setState(() => _sending = true);
    try {
      final String? captcha = await captchaToken(context, ref);
      await ref
          .read(authControllerProvider.notifier)
          .resendConfirmation(email: widget.email, captchaToken: captcha);
      if (!mounted) return;
      setState(_startWait);
      AppNotify.success(l.authResentEmail);
    } catch (error) {
      if (!mounted || isAuthCancelled(error)) return;
      AppNotify.error(authFailureMessage(error, l));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Icon(Icons.mark_email_unread_outlined, size: 48, color: c.brand),
        const SizedBox(height: DsSpacing.lg),
        Text(l.authConfirmTip,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: c.textMuted)),
        const SizedBox(height: DsSpacing.lg),
        DsButton(
          label: l.authSignIn,
          expand: true,
          loading: widget.signingIn,
          onPressed: widget.signingIn ? null : widget.onSignIn,
        ),
        const SizedBox(height: DsSpacing.sm),
        TextButton(
          key: const Key('auth-resend-confirmation'),
          onPressed: (_sending || _left > 0) ? null : _resend,
          child: Text(_left > 0 ? l.authResendIn(_left) : l.authResendEmail),
        ),
      ],
    );
  }
}

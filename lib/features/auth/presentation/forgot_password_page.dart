import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/core/input/code_clipboard.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/ds_text_field.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/auth/application/pending_reset.dart';
import 'package:smartbudget/features/auth/presentation/auth_helpers.dart';
import 'package:smartbudget/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:smartbudget/features/auth/presentation/widgets/password_requirements.dart';
import 'package:smartbudget/features/auth/presentation/captcha/captcha.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';

/// Account recovery in two steps:
///   1. enter the email → a one-time code is emailed;
///   2. enter that code + a new strong password (typed twice).
/// On success the user is signed in (the router then leaves this screen).
class ForgotPasswordPage extends ConsumerStatefulWidget {
  const ForgotPasswordPage({super.key, this.from});

  /// The page asked for before signing in (`?from=`), opened afterwards.
  final String? from;

  @override
  ConsumerState<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
  static const int _resendSeconds = 60;

  final GlobalKey<FormState> _emailForm = GlobalKey<FormState>();
  final GlobalKey<FormState> _resetForm = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _code = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _confirm = TextEditingController();

  bool _codeSent = false;
  bool _loading = false;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _email.text = ref.read(authEmailDraftProvider);
    _restore();
  }

  /// Back from the mail app after Android closed SmartBudget: reopen the
  /// code step for the address the code went to.
  Future<void> _restore() async {
    final String? email = await PendingReset.load();
    if (email == null || !mounted || _codeSent) return;
    setState(() {
      _email.text = email;
      _codeSent = true;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = _resendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _cooldown = _cooldown > 0 ? _cooldown - 1 : 0);
      if (_cooldown == 0) t.cancel();
    });
  }

  /// Step 1 (and "resend"): email a recovery code.
  Future<void> _sendCode() async {
    final AppLocalizations l = AppLocalizations.of(context);
    if (!_codeSent && !_emailForm.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final String? captcha = await captchaToken(context, ref);
      await ref
          .read(authControllerProvider.notifier)
          .sendPasswordReset(email: _email.text, captchaToken: captcha);
      await PendingReset.save(_email.text);
      if (!mounted) return;
      setState(() => _codeSent = true);
      _startCooldown();
      AppNotify.success(l.authResetSent);
    } catch (error) {
      if (mounted && !isAuthCancelled(error)) {
        AppNotify.error(authFailureMessage(error, l));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Step 2: verify the code and set the new password.
  Future<void> _resetPassword() async {
    final AppLocalizations l = AppLocalizations.of(context);
    if (!_resetForm.currentState!.validate()) return;
    // Notifications need no context: success signs the user in and the
    // router navigates away from this screen.
    setState(() => _loading = true);
    try {
      await ref.read(authControllerProvider.notifier).resetPasswordWithCode(
            email: _email.text,
            code: _code.text,
            newPassword: _password.text,
          );
      await PendingReset.clear();
      TextInput.finishAutofillContext();
      AppNotify.success(l.authPasswordUpdated);
    } catch (error) {
      AppNotify.error(authFailureMessage(error, l));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// The code is already in the mailbox (sent earlier): go straight to the
  /// code step without emailing a new one.
  Future<void> _haveCode() async {
    if (!_emailForm.currentState!.validate()) return;
    await PendingReset.save(_email.text);
    if (!mounted) return;
    setState(() => _codeSent = true);
  }

  void _changeEmail() {
    PendingReset.clear();
    _timer?.cancel();
    setState(() {
      _codeSent = false;
      _cooldown = 0;
      _code.clear();
      _password.clear();
      _confirm.clear();
    });
  }

  /// Leaving on purpose: forget the pending code, or the sign-in screen
  /// would send the user straight back here.
  void _toLogin() {
    PendingReset.clear();
    ref.read(authEmailDraftProvider.notifier).state = _email.text.trim();
    context.go(keepingFrom('/login', widget.from));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);

    return AuthScaffold(
      // From the code step back to the address, then to signing in.
      onBack: _codeSent ? _changeEmail : _toLogin,
      title: _codeSent ? l.authCodeTitle : l.authForgotTitle,
      subtitle: _codeSent
          ? l.authCodeSubtitle(_email.text.trim())
          : l.authForgotSubtitle,
      children: <Widget>[
        if (!_codeSent) _emailStep(l) else _resetStep(l),
        const SizedBox(height: DsSpacing.md),
        Center(
          child: TextButton.icon(
            onPressed: _toLogin,
            icon: const Icon(Icons.arrow_back_rounded, size: 16),
            label: Text(l.authBackToLogin),
          ),
        ),
      ],
    );
  }

  Widget _emailStep(AppLocalizations l) {
    return Form(
      key: _emailForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DsTextField(
            label: l.authEmail,
            controller: _email,
            prefixIcon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const <String>[AutofillHints.email],
            validator: (String? v) => AuthValidators.email(v, l),
            onSubmitted: (_) => _sendCode(),
          ),
          const SizedBox(height: DsSpacing.xl),
          DsButton(
            label: l.authSendReset,
            expand: true,
            loading: _loading,
            onPressed: _loading ? null : _sendCode,
          ),
          const SizedBox(height: DsSpacing.sm),
          TextButton(
            key: const Key('auth-have-code'),
            onPressed: _loading ? null : _haveCode,
            child: Text(l.authHaveCode),
          ),
        ],
      ),
    );
  }

  Widget _resetStep(AppLocalizations l) {
    return Form(
      key: _resetForm,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            DsTextField(
              label: l.authCode,
              controller: _code,
              hintText: '••••••',
              prefixIcon: Icons.pin_outlined,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.oneTimeCode],
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              validator: (String? v) => AuthValidators.code(v, l),
              onPaste: () async {
                final String code = await CodeClipboard.digits(maxLength: 10);
                if (code.isNotEmpty && mounted) _code.text = code;
              },
            ),
            const SizedBox(height: DsSpacing.lg),
            DsTextField(
              label: l.authNewPassword,
              controller: _password,
              prefixIcon: Icons.lock_outline_rounded,
              obscure: true,
              textInputAction: TextInputAction.next,
              autofillHints: const <String>[AutofillHints.newPassword],
              validator: (String? v) => AuthValidators.newPassword(v, l),
            ),
            PasswordRequirements(controller: _password),
            const SizedBox(height: DsSpacing.lg),
            DsTextField(
              label: l.authConfirmPassword,
              controller: _confirm,
              prefixIcon: Icons.lock_reset_rounded,
              obscure: true,
              textInputAction: TextInputAction.done,
              autofillHints: const <String>[AutofillHints.newPassword],
              validator: (String? v) =>
                  AuthValidators.confirmPassword(v, _password.text, l),
              onSubmitted: (_) => _resetPassword(),
            ),
            const SizedBox(height: DsSpacing.xl),
            DsButton(
              label: l.authResetPassword,
              expand: true,
              loading: _loading,
              onPressed: _loading ? null : _resetPassword,
            ),
            const SizedBox(height: DsSpacing.sm),
            // Wraps to two lines when the two labels don't fit side by side
            // (a long translation, a wider font).
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                TextButton(
                  onPressed: (_loading || _cooldown > 0) ? null : _sendCode,
                  child: Text(_cooldown > 0
                      ? l.authResendIn(_cooldown)
                      : l.authResendCode),
                ),
                TextButton(
                  onPressed: _loading ? null : _changeEmail,
                  child: Text(l.authChangeEmail),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

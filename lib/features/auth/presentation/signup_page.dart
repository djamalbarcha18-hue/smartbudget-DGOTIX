import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/ds_text_field.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/features/referrals/application/referral_claim.dart';
import 'package:smartbudget/features/referrals/domain/referral_reward.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/auth/domain/auth_failure.dart';
import 'package:smartbudget/features/auth/presentation/auth_helpers.dart';
import 'package:smartbudget/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:smartbudget/features/auth/presentation/widgets/password_requirements.dart';
import 'package:smartbudget/features/auth/presentation/captcha/captcha.dart';
import 'package:smartbudget/features/auth/presentation/widgets/confirm_email_panel.dart';
import 'package:smartbudget/features/auth/presentation/widgets/google_account_hint.dart';
import 'package:smartbudget/features/auth/presentation/widgets/google_sign_in_button.dart';
import 'package:smartbudget/features/auth/presentation/widgets/pro_visitor_note.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';

class SignupPage extends ConsumerStatefulWidget {
  const SignupPage({super.key, this.from, this.forPro = false});

  /// The page asked for before signing in (`?from=`), opened afterwards.
  final String? from;

  /// Came to the website for Pro (dgotix.com/pro): says which account to use,
  /// with «Continue with Google» first (one tap, no password).
  final bool forPro;

  @override
  ConsumerState<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends ConsumerState<SignupPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _loading = false;

  /// The account is made; its confirmation link went to the address typed.
  bool _sent = false;

  /// The address already has an account.
  bool _inUse = false;

  @override
  void initState() {
    super.initState();
    _email.text = ref.read(authEmailDraftProvider);
  }

  void _toLogin() {
    ref.read(authEmailDraftProvider.notifier).state = _email.text.trim();
    context.go(keepingFrom('/login', widget.from));
  }

  /// From «Check your email», once the link was opened.
  Future<void> _signIn() async {
    final AppLocalizations l = AppLocalizations.of(context);
    setState(() => _loading = true);
    try {
      final String? captcha = await captchaToken(context, ref);
      await ref.read(authControllerProvider.notifier).signIn(
            email: _email.text,
            password: _password.text,
            captchaToken: captcha,
          );
    } catch (error) {
      if (!mounted || isAuthCancelled(error)) return;
      AppNotify.error(authFailureMessage(error, l),
          duration: const Duration(seconds: 6));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final AppLocalizations l = AppLocalizations.of(context);
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _inUse = false;
    });
    try {
      final String? captcha = await captchaToken(context, ref);
      final bool signedIn =
          await ref.read(authControllerProvider.notifier).signUp(
                email: _email.text,
                password: _password.text,
                displayName: _name.text,
                captchaToken: captcha,
              );
      // The account exists now: the phone may offer to save its password.
      TextInput.finishAutofillContext();
      if (!signedIn && mounted) setState(() => _sent = true);
    } catch (error) {
      if (!mounted || isAuthCancelled(error)) return;
      setState(() => _inUse = error is AuthFailure &&
          error.kind == AuthFailureKind.emailAlreadyInUse);
      AppNotify.error(authFailureMessage(error, l));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;

    if (_sent) {
      return AuthScaffold(
        onBack: _toLogin,
        title: l.authConfirmTitle,
        subtitle: l.authConfirmEmailSent(_email.text.trim()),
        children: <Widget>[
          ConfirmEmailPanel(
            email: _email.text.trim(),
            signingIn: _loading,
            onSignIn: _signIn,
          ),
          TextButton(
            onPressed: _loading ? null : () => setState(() => _sent = false),
            child: Text(l.authChangeEmail),
          ),
        ],
      );
    }

    return AuthScaffold(
      onBack: _toLogin,
      title: l.authSignUpTitle,
      subtitle: l.authSignUpSubtitle,
      children: <Widget>[
        // Came from a friend's link: say there is a gift waiting.
        if (ref.watch(pendingInviteProvider).valueOrNull == true) ...<Widget>[
          Container(
            padding: const EdgeInsets.all(DsSpacing.md),
            decoration: BoxDecoration(
              borderRadius: DsRadius.brMd,
              color: c.brand.withValues(alpha: 0.10),
              border: Border.all(color: c.brand.withValues(alpha: 0.6)),
            ),
            child: Row(
              children: <Widget>[
                Icon(Icons.card_giftcard_rounded, color: c.brand),
                const SizedBox(width: DsSpacing.md),
                Expanded(
                  child: Text(
                      l.inviteGiftSignup(ReferralRewards.welcomeGiftDays),
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
          const SizedBox(height: DsSpacing.lg),
        ],
        if (widget.forPro) ...<Widget>[
          const ProVisitorNote(),
          const GoogleSignInSection(first: true),
        ],
        Form(
          key: _formKey,
          child: AutofillGroup(
            onDisposeAction: AutofillContextAction.cancel,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                DsTextField(
                  label: l.authFullName,
                  controller: _name,
                  prefixIcon: Icons.person_outline_rounded,
                  textInputAction: TextInputAction.next,
                  autofillHints: const <String>[AutofillHints.name],
                  validator: (String? v) => AuthValidators.required(v, l),
                ),
                const SizedBox(height: DsSpacing.lg),
                DsTextField(
                  label: l.authEmail,
                  controller: _email,
                  prefixIcon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const <String>[
                    AutofillHints.username,
                    AutofillHints.email,
                  ],
                  validator: (String? v) => AuthValidators.email(v, l),
                ),
                const SizedBox(height: DsSpacing.lg),
                DsTextField(
                  label: l.authPassword,
                  controller: _password,
                  prefixIcon: Icons.lock_outline_rounded,
                  obscure: true,
                  textInputAction: TextInputAction.done,
                  autofillHints: const <String>[AutofillHints.newPassword],
                  validator: (String? v) => AuthValidators.newPassword(v, l),
                  onSubmitted: (_) => _submit(),
                ),
                PasswordRequirements(controller: _password),
                const SizedBox(height: DsSpacing.xl),
                DsButton(
                  label: l.authSignUp,
                  expand: true,
                  loading: _loading,
                  onPressed: _loading ? null : _submit,
                ),
              ],
            ),
          ),
        ),
        if (_inUse) GoogleAccountHint(email: _email, from: widget.from),
        if (!widget.forPro) const GoogleSignInSection(),
        const SizedBox(height: DsSpacing.lg),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(l.authHaveAccount, style: Theme.of(context).textTheme.bodySmall),
            TextButton(
              onPressed: _toLogin,
              child: Text(l.authSignInLink, style: TextStyle(color: c.brand)),
            ),
          ],
        ),
      ],
    );
  }
}

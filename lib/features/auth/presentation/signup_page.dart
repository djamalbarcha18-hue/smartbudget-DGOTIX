import 'package:flutter/material.dart';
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
import 'package:smartbudget/features/auth/presentation/auth_helpers.dart';
import 'package:smartbudget/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:smartbudget/features/auth/presentation/widgets/password_requirements.dart';
import 'package:smartbudget/features/auth/presentation/captcha/captcha.dart';
import 'package:smartbudget/features/auth/presentation/widgets/google_sign_in_button.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';

class SignupPage extends ConsumerStatefulWidget {
  const SignupPage({super.key});

  @override
  ConsumerState<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends ConsumerState<SignupPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final AppLocalizations l = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final String? captcha = await captchaToken(context, ref);
      final bool signedIn =
          await ref.read(authControllerProvider.notifier).signUp(
                email: _email.text,
                password: _password.text,
                displayName: _name.text,
                captchaToken: captcha,
              );
      if (!signedIn && mounted) {
        // A longer message (the address to check): stays longer.
        AppNotify.info(
          l.authConfirmEmailSent(_email.text.trim()),
          duration: const Duration(seconds: 10),
        );
        context.go('/login');
      }
    } catch (error) {
      if (!mounted) return;
      AppNotify.error(authFailureMessage(error, l));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;

    return AuthScaffold(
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
        Form(
          key: _formKey,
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
                autofillHints: const <String>[AutofillHints.email],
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
                onPressed: _loading ? null : _submit,
              ),
            ],
          ),
        ),
        const GoogleSignInSection(),
        const SizedBox(height: DsSpacing.lg),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(l.authHaveAccount, style: Theme.of(context).textTheme.bodySmall),
            TextButton(
              onPressed: () => context.go('/login'),
              child: Text(l.authSignInLink, style: TextStyle(color: c.brand)),
            ),
          ],
        ),
      ],
    );
  }
}

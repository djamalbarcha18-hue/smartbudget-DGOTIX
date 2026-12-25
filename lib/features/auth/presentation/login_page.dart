import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/design_system/brand/dgotix_owl.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/ds_text_field.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/auth/application/pending_reset.dart';
import 'package:smartbudget/features/auth/data/device_data_adoption.dart';
import 'package:smartbudget/features/auth/domain/auth_failure.dart';
import 'package:smartbudget/features/auth/presentation/auth_helpers.dart';
import 'package:smartbudget/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:smartbudget/features/auth/presentation/captcha/captcha.dart';
import 'package:smartbudget/features/auth/presentation/widgets/confirm_email_panel.dart';
import 'package:smartbudget/features/auth/presentation/widgets/google_account_hint.dart';
import 'package:smartbudget/features/auth/presentation/widgets/google_sign_in_button.dart';
import 'package:smartbudget/features/auth/presentation/widgets/pro_visitor_note.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key, this.from, this.forPro = false});

  /// The page asked for before signing in (`?from=`), opened afterwards.
  final String? from;

  /// Came to the website for Pro (dgotix.com/pro): says which account to use,
  /// with «Continue with Google» first (one tap, no password).
  final bool forPro;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _loading = false;

  /// The last try had a wrong password: maybe a Google account without one.
  bool _wrongLogin = false;

  /// The account exists but its e-mail isn't confirmed: offer the link again.
  bool _unconfirmed = false;

  // The owl beside the title: it reads along while the user types, dances
  // while signing in, and frowns at a wrong password (or tilts its head,
  // puzzled, at any other failure) until the user tries again.
  bool _typing = false;
  OwlMood? _upset;
  Timer? _upsetTimer;

  @override
  void initState() {
    super.initState();
    _email.text = ref.read(authEmailDraftProvider);
    _password.addListener(_calmDown);
    _resumeReset();
  }

  /// A reset code was emailed minutes ago and Android closed the app while
  /// the user fetched it: take them back to the code screen.
  Future<void> _resumeReset() async {
    if (await PendingReset.load() != null && mounted) {
      context.go(keepingFrom('/forgot', widget.from));
    }
  }

  /// Editing the password again calms the owl (cursor moves don't). Only
  /// the length is kept, never a copy of the password.
  int _lastLength = 0;
  void _calmDown() {
    final int length = _password.text.length;
    if (length == _lastLength) return;
    _lastLength = length;
    if (_upset != null) setState(() => _upset = null);
  }

  void _upsetFor(OwlMood mood) {
    _upsetTimer?.cancel();
    setState(() => _upset = mood);
    _upsetTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _upset = null);
    });
  }

  OwlMood get _owlMood {
    if (_loading) return OwlMood.dancing;
    if (_upset != null) return _upset!;
    if (_typing) return OwlMood.reading;
    return OwlMood.idle;
  }

  /// To the sign-up or reset screen, with the address already typed.
  void _leave(String to) {
    ref.read(authEmailDraftProvider.notifier).state = _email.text.trim();
    context.go(keepingFrom(to, widget.from));
  }

  @override
  void dispose() {
    _upsetTimer?.cancel();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    await _signIn();
  }

  /// From «Check your email»: the address and password are still here.
  void _submitAgain() => _signIn().ignore();

  Future<void> _signIn() async {
    final AppLocalizations l = AppLocalizations.of(context);
    _upsetTimer?.cancel();
    setState(() {
      _loading = true;
      _upset = null;
    });
    try {
      final String? captcha = await captchaToken(context, ref);
      await ref.read(authControllerProvider.notifier).signIn(
            email: _email.text,
            password: _password.text,
            captchaToken: captcha,
          );
      // Offer to save the password only now that it is the right one.
      TextInput.finishAutofillContext();
      // Navigation is handled by the router's auth guard.
    } catch (error) {
      if (isAuthCancelled(error)) return;
      final bool wrongLogin = error is AuthFailure &&
          error.kind == AuthFailureKind.invalidCredentials;
      // Accounts made before real sign-in lived on the device only: their
      // owners must create the real account once (their data follows).
      final bool deviceOnly = wrongLogin &&
          AppEnv.hasSupabase &&
          hasDeviceOnlyData(await SharedPreferences.getInstance(), _email.text);
      if (!mounted) return;
      _upsetFor(wrongLogin ? OwlMood.angry : OwlMood.confused);
      final bool wasUnconfirmed = _unconfirmed;
      setState(() {
        _wrongLogin = wrongLogin && !deviceOnly;
        _unconfirmed = error is AuthFailure &&
            error.kind == AuthFailureKind.emailNotConfirmed;
      });
      // «Check your email» replaces the form and says it all the first time.
      if (_unconfirmed && !wasUnconfirmed) return;
      final GoRouter? router = GoRouter.maybeOf(context);
      AppNotify.error(
        deviceOnly ? l.authDeviceAccountHint : authFailureMessage(error, l),
        duration: Duration(seconds: wrongLogin ? 10 : 4),
        action: wrongLogin && router != null
            ? NotifyAction(
                label: l.authCreateAccountAction,
                onPressed: () {
                  if (mounted) _leave('/signup');
                },
              )
            : null,
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;

    if (_unconfirmed) {
      return AuthScaffold(
        onBack: () => setState(() => _unconfirmed = false),
        title: l.authConfirmTitle,
        subtitle: l.authErrNotConfirmed,
        children: <Widget>[
          ConfirmEmailPanel(
            email: _email.text.trim(),
            justSent: false,
            signingIn: _loading,
            onSignIn: _submitAgain,
          ),
          TextButton(
            onPressed:
                _loading ? null : () => setState(() => _unconfirmed = false),
            child: Text(l.authBackToLogin),
          ),
        ],
      );
    }

    return AuthScaffold(
      title: l.authSignInTitle,
      subtitle: l.authSignInSubtitle,
      mascot: DgotixOwl(size: 84, interactive: true, mood: _owlMood),
      children: <Widget>[
        if (widget.forPro) ...<Widget>[
          const ProVisitorNote(),
          const GoogleSignInSection(first: true),
        ],
        Form(
          key: _formKey,
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onFocusChange: (bool f) => setState(() => _typing = f),
            child: AutofillGroup(
              onDisposeAction: AutofillContextAction.cancel,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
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
                    autofillHints: const <String>[AutofillHints.password],
                    validator: (String? v) => AuthValidators.password(v, l),
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: DsSpacing.sm),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: () => _leave('/forgot'),
                      child: Text(l.authForgotPassword),
                    ),
                  ),
                  const SizedBox(height: DsSpacing.md),
                  DsButton(
                    label: l.authSignIn,
                    expand: true,
                    loading: _loading,
                    onPressed: _loading ? null : _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_wrongLogin) GoogleAccountHint(email: _email, from: widget.from),
        if (!widget.forPro) const GoogleSignInSection(),
        const SizedBox(height: DsSpacing.lg),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Text(l.authNoAccount, style: Theme.of(context).textTheme.bodySmall),
            TextButton(
              onPressed: () => _leave('/signup'),
              child: Text(l.authCreateOne, style: TextStyle(color: c.brand)),
            ),
          ],
        ),
      ],
    );
  }
}

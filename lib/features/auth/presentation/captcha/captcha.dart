import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/features/auth/domain/auth_failure.dart';
import 'package:smartbudget/features/auth/presentation/captcha/turnstile_view.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// How the check ended: its token, or why there is none.
class CaptchaAnswer {
  const CaptchaAnswer.token(String this.token) : failure = null;
  const CaptchaAnswer.failed()
      : token = null,
        failure = AuthFailureKind.captchaFailed;

  /// The check never loaded: no connection, or Cloudflare out of reach.
  const CaptchaAnswer.unreachable()
      : token = null,
        failure = AuthFailureKind.network;
  const CaptchaAnswer.cancelled()
      : token = null,
        failure = AuthFailureKind.cancelled;

  /// From a message of the check page (web/turnstile.js).
  factory CaptchaAnswer.fromMessage(Map<Object?, Object?> data) {
    final Object? token = data['token'];
    if (data['type'] == 'token' && token is String && token.isNotEmpty) {
      return CaptchaAnswer.token(token);
    }
    return data['type'] == 'unreachable'
        ? const CaptchaAnswer.unreachable()
        : const CaptchaAnswer.failed();
  }

  final String? token;
  final AuthFailureKind? failure;
}

/// Proves a person is signing in, signing up or asking for a password reset,
/// so scripts can't make accounts in bulk: a Cloudflare Turnstile check whose
/// token goes with the request, and Supabase Auth verifies it (once CAPTCHA
/// protection is on in Authentication > Attack Protection). Off while
/// [AppEnv.turnstileSiteKey] is empty.
class CaptchaSolver {
  const CaptchaSolver();

  bool get enabled => AppEnv.turnstileSiteKey.isNotEmpty;

  /// The check's token, or null when it failed. Throws [AuthFailure] when it
  /// couldn't load ([AuthFailureKind.network]) or the user closed it
  /// ([AuthFailureKind.cancelled]).
  Future<String?> solve(BuildContext context) async {
    final CaptchaAnswer answer =
        await TurnstileDialog.show(context) ?? const CaptchaAnswer.cancelled();
    final AuthFailureKind? why = answer.failure;
    if (why != null) throw AuthFailure(why);
    return answer.token;
  }
}

final captchaSolverProvider =
    Provider<CaptchaSolver>((_) => const CaptchaSolver());

/// The token for the next sign-in, sign-up or reset request: null when no
/// check is configured. Throws [AuthFailureKind.captchaFailed] when the check
/// isn't passed.
Future<String?> captchaToken(BuildContext context, WidgetRef ref) async {
  final CaptchaSolver solver = ref.read(captchaSolverProvider);
  if (!solver.enabled) return null;
  final String? token = await solver.solve(context);
  if (token == null || token.isEmpty) {
    throw const AuthFailure(AuthFailureKind.captchaFailed);
  }
  return token;
}

/// A small dialog holding the Turnstile check; it closes on its own once the
/// check is passed (usually without a click).
class TurnstileDialog extends StatefulWidget {
  const TurnstileDialog({super.key});

  static Future<CaptchaAnswer?> show(BuildContext context) =>
      showDialog<CaptchaAnswer>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const TurnstileDialog(),
      );

  @override
  State<TurnstileDialog> createState() => _TurnstileDialogState();
}

class _TurnstileDialogState extends State<TurnstileDialog> {
  bool _closed = false;

  void _close(CaptchaAnswer answer) {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.of(context).pop(answer);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.captchaTitle),
      content: SizedBox(
        width: 320,
        height: 80,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            // Under the check, which covers it once it has loaded.
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            Positioned.fill(
              child: TurnstileView(
                query: <String, String>{
                  'sitekey': AppEnv.turnstileSiteKey,
                  'theme': Theme.of(context).brightness == Brightness.dark
                      ? 'dark'
                      : 'light',
                  'lang': Localizations.localeOf(context).languageCode,
                },
                onResult: _close,
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(onPressed: () => _close(const CaptchaAnswer.cancelled()), child: Text(l.cancel)),
      ],
    );
  }
}

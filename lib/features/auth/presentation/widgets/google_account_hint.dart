import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/auth/presentation/auth_helpers.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// For somebody who made their account on the website with Google and opens an
/// app without that button: they have no password yet, and the reset code gives
/// them one. Shown after a wrong password or an address already in use;
/// nothing where the Google button is on the page.
class GoogleAccountHint extends ConsumerWidget {
  const GoogleAccountHint({super.key, required this.email, this.from});

  /// The page asked for before signing in, kept through the reset.
  final String? from;

  /// Carried to the reset screen.
  final TextEditingController email;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(googleSignInEnabledProvider)) return const SizedBox.shrink();
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    return Container(
      margin: const EdgeInsets.only(top: DsSpacing.lg),
      padding: const EdgeInsets.fromLTRB(
          DsSpacing.md, DsSpacing.md, DsSpacing.md, DsSpacing.xs),
      decoration: BoxDecoration(
        borderRadius: DsRadius.brMd,
        color: c.brand.withValues(alpha: 0.08),
        border: Border.all(color: c.brand.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(l.authGoogleHint, style: Theme.of(context).textTheme.bodySmall),
          TextButton(
            key: const Key('auth-google-hint'),
            onPressed: () {
              ref.read(authEmailDraftProvider.notifier).state =
                  email.text.trim();
              context.go(keepingFrom('/forgot', from));
            },
            child: Text(l.authGoogleHintAction),
          ),
        ],
      ),
    );
  }
}

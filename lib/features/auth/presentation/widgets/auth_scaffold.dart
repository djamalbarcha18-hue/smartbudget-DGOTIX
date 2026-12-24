import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'package:smartbudget/design_system/brand/dgotix_brand_lockup.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/shell/brand_controls.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Shared, branded layout for auth screens: a centered glass card over the
/// premium background, with the DGOTIX lockup and theme/language toggles.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.mascot,
    this.onBack,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  /// Shown beside the title (the DGOTIX owl on the sign-in screen).
  final Widget? mascot;

  /// What the phone's back button does here: the sign-up and reset screens go
  /// back to signing in. Null (the sign-in screen): it leaves the app.
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLocalizations l = AppLocalizations.of(context);

    // The browser has its own back button and history.
    return PopScope(
      canPop: kIsWeb || onBack == null,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) onBack?.call();
      },
      child: Scaffold(
      backgroundColor: c.bgPage,
      body: SafeArea(
        // The language/theme toggles sit in their own fixed row above the
        // scrollable content (not floating over it), so the DGOTIX lockup can
        // never scroll underneath them and overlap on narrow phone screens.
        child: Column(
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.fromLTRB(
                  DsSpacing.md, DsSpacing.md, DsSpacing.md, 0),
              child: Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    LanguageToggleButton(),
                    ThemeToggleButton(),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                      DsSpacing.xl, DsSpacing.md, DsSpacing.xl, DsSpacing.xl),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const DgotixBrandLockup(logoHeight: 56),
                        const SizedBox(height: DsSpacing.xs),
                        Text(l.authTagline, style: t.labelMedium),
                        const SizedBox(height: DsSpacing.x3l),
                        GlassCard(
                          padding: const EdgeInsets.all(DsSpacing.xxl),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(title, style: t.titleLarge),
                                        const SizedBox(height: DsSpacing.xs),
                                        Text(subtitle, style: t.bodySmall),
                                      ],
                                    ),
                                  ),
                                  if (mascot != null) ...<Widget>[
                                    const SizedBox(width: DsSpacing.md),
                                    mascot!,
                                  ],
                                ],
                              ),
                              const SizedBox(height: DsSpacing.xl),
                              ...children,
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

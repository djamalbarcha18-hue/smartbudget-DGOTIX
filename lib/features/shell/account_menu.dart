import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_glass.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/auth/domain/auth_user.dart';
import 'package:smartbudget/features/shell/user_avatar.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The e-mail as the account menu shows it: the first letter or two of the
/// address, then dots, then the domain ("he•••@gmail.com"). The part before
/// the "@" is often the user's handle, so it is never shown whole.
String maskEmail(String email) {
  final String e = email.trim();
  final int at = e.lastIndexOf('@');
  if (at <= 0) return '•••';
  final Characters local = e.substring(0, at).characters;
  final String domain = e.substring(at + 1);
  // Short handles keep one letter, so most of them is still hidden.
  final int keep = local.length <= 3 ? 1 : 2;
  return '${local.take(keep)}•••@$domain';
}

/// Where the account menu's links go: pages that already exist.
const String accountSettingsRoute = '/settings';
const String accountSecurityRoute = '/settings?section=security';

enum _AccountAction { settings, security, signOut }

/// The avatar in the top bar and the small account menu under it: the
/// account (fixed title + masked e-mail), account settings, security and
/// sign-in, and sign out. Everything shown comes from the current session:
/// opening it asks the backend for nothing.
class AccountMenuButton extends ConsumerWidget {
  const AccountMenuButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final AuthUser? user = ref.watch(authControllerProvider).user;
    // As wide as it reads well, never wider than a small phone allows.
    final double width =
        math.min(280, MediaQuery.sizeOf(context).width - 2 * DsSpacing.md);

    return PopupMenuButton<_AccountAction>(
      // A fixed label: the name taken from the e-mail is never shown.
      tooltip: l.accountMenuTitle,
      position: PopupMenuPosition.under,
      // Just under the top bar, not over it.
      offset: const Offset(0, 18),
      constraints: BoxConstraints.tightFor(width: width),
      menuPadding: EdgeInsets.zero,
      // The glass panel paints itself; the menu adds only a soft shadow.
      color: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.35),
      shape: const RoundedRectangleBorder(borderRadius: DsRadius.brLg),
      clipBehavior: Clip.antiAlias,
      onSelected: (_AccountAction a) {
        switch (a) {
          case _AccountAction.settings:
            context.go(accountSettingsRoute);
          case _AccountAction.security:
            context.go(accountSecurityRoute);
          case _AccountAction.signOut:
            // The same sign-out as before.
            ref.read(authControllerProvider.notifier).signOut();
        }
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<_AccountAction>>[
        _AccountPanel(user: user),
      ],
      child: UserAvatar(name: user?.name, imageUrl: user?.avatarUrl),
    );
  }
}

/// The whole menu as one glass panel (so the blur and border run unbroken
/// around it). Rows close the menu with their action, as menu items do.
class _AccountPanel extends PopupMenuEntry<_AccountAction> {
  const _AccountPanel({required this.user});
  final AuthUser? user;

  @override
  double get height => 230;

  @override
  bool represents(_AccountAction? value) => false;

  @override
  State<_AccountPanel> createState() => _AccountPanelState();
}

class _AccountPanelState extends State<_AccountPanel> {
  void _pick(_AccountAction a) => Navigator.of(context).pop(a);

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final DsGlass g = context.dsGlass;
    final AppLocalizations l = AppLocalizations.of(context);
    final TextTheme t = Theme.of(context).textTheme;
    final AuthUser? user = widget.user;

    return ClipRRect(
      borderRadius: DsRadius.brLg,
      child: BackdropFilter(
        filter: g.blur,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: DsRadius.brLg,
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: <Color>[g.fillTop, g.fillStrong],
            ),
            border: Border.all(color: g.borderColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(DsSpacing.xs + 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // The account: the current avatar, a fixed title, the
                // masked e-mail.
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      DsSpacing.sm, DsSpacing.sm, DsSpacing.sm, DsSpacing.md),
                  child: Row(
                    children: <Widget>[
                      UserAvatar(
                          name: user?.name,
                          imageUrl: user?.avatarUrl,
                          radius: 19),
                      const SizedBox(width: DsSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              l.accountMenuTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.titleSmall?.copyWith(
                                  color: c.textPrimary,
                                  fontWeight: FontWeight.w700),
                            ),
                            if (user != null && user.email.isNotEmpty)
                              ...<Widget>[
                              const SizedBox(height: 2),
                              Text(
                                maskEmail(user.email),
                                // An address reads left to right, even
                                // in an Arabic layout.
                                textDirection: TextDirection.ltr,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.bodySmall
                                    ?.copyWith(color: c.textMuted),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                _Line(color: g.borderColor),
                const SizedBox(height: DsSpacing.xs),
                _Row(
                  icon: Icons.settings_outlined,
                  label: l.accountMenuSettings,
                  color: c.textPrimary,
                  iconColor: c.brand,
                  chevron: c.textFaint,
                  onTap: () => _pick(_AccountAction.settings),
                ),
                _Row(
                  icon: Icons.verified_user_outlined,
                  label: l.accountMenuSecurity,
                  color: c.textPrimary,
                  iconColor: c.brand,
                  chevron: c.textFaint,
                  onTap: () => _pick(_AccountAction.security),
                ),
                const SizedBox(height: DsSpacing.xs),
                _Line(color: g.borderColor),
                const SizedBox(height: DsSpacing.xs),
                // A calm red: softened toward the text colour.
                _Row(
                  icon: Icons.logout_rounded,
                  label: l.authSignOut,
                  color: Color.lerp(c.expense, c.textPrimary, 0.22)!,
                  iconColor: Color.lerp(c.expense, c.textPrimary, 0.22)!,
                  hover: c.expense.withValues(alpha: 0.08),
                  onTap: () => _pick(_AccountAction.signOut),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: DsSpacing.sm),
        child: SizedBox(height: 1, child: ColoredBox(color: color)),
      );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.label,
    required this.color,
    required this.iconColor,
    required this.onTap,
    this.chevron,
    this.hover,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

  /// The "opens a page" arrow's colour; none for an action.
  final Color? chevron;
  final Color? hover;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: DsRadius.brMd,
        hoverColor: hover,
        highlightColor: hover,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: DsSpacing.sm, vertical: DsSpacing.sm),
            child: Row(
              children: <Widget>[
                Icon(icon, size: 19, color: iconColor),
                const SizedBox(width: DsSpacing.md),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: color, fontWeight: FontWeight.w500),
                  ),
                ),
                if (chevron != null)
                  // Mirrors itself in right-to-left languages.
                  Icon(Icons.chevron_right_rounded, size: 18, color: chevron),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

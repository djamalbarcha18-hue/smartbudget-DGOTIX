import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartbudget/features/share/presentation/share_app_sheet.dart';
import 'package:smartbudget/design_system/components/press_scale.dart';
import 'package:smartbudget/design_system/motion/ds_active.dart';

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

enum _AccountAction { invite, signOut }

/// The avatar in the top bar and the small account menu under it: the
/// account (fixed title + masked e-mail) and sign out. Settings live in the
/// side menu, so they are not repeated here. Everything shown comes from the current session:
/// opening it asks the backend for nothing.
class AccountMenuButton extends ConsumerStatefulWidget {
  const AccountMenuButton({super.key});

  @override
  ConsumerState<AccountMenuButton> createState() => _AccountMenuButtonState();
}

class _AccountMenuButtonState extends ConsumerState<AccountMenuButton> {
  /// The account panel is open: the avatar keeps the soft glow.
  bool _open = false;

  void _set(bool open) {
    if (mounted && _open != open) setState(() => _open = open);
  }

  @override
  Widget build(BuildContext context) {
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
      // The panel opens itself with a fade and a small grow from the avatar
      // (see [_AccountPanelState]) and carries its own soft shadow, so the
      // menu's default unrolling and shadow are off.
      popUpAnimationStyle: AnimationStyle.noAnimation,
      elevation: 0,
      shape: const RoundedRectangleBorder(borderRadius: DsRadius.brLg),
      clipBehavior: Clip.none,
      onOpened: () => _set(true),
      onCanceled: () => _set(false),
      onSelected: (_AccountAction a) {
        _set(false);
        // The same sign-out as before.
        if (a == _AccountAction.signOut) {
          ref.read(authControllerProvider.notifier).signOut();
        }
        // Invite friends and the rewards (moved here from Settings).
        if (a == _AccountAction.invite) ShareAppSheet.show(context);
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<_AccountAction>>[
        _AccountPanel(user: user),
      ],
      child: PressScale(
          child: DsActiveRing(
              active: _open,
              radius: const BorderRadius.all(Radius.circular(999)),
              child:
                  UserAvatar(name: user?.name, imageUrl: user?.avatarUrl))),
    );
  }
}

/// The whole menu as one glass panel (so the blur and border run unbroken
/// around it). Rows close the menu with their action, as menu items do.
class _AccountPanel extends PopupMenuEntry<_AccountAction> {
  const _AccountPanel({required this.user});
  final AuthUser? user;

  @override
  double get height => 140;

  @override
  bool represents(_AccountAction? value) => false;

  @override
  State<_AccountPanel> createState() => _AccountPanelState();
}

class _AccountPanelState extends State<_AccountPanel>
    with SingleTickerProviderStateMixin {
  /// It grows out of the avatar on open and shrinks back into it on close
  /// (a pick, a tap outside or Back), before the menu goes away.
  late final AnimationController _grow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    reverseDuration: const Duration(milliseconds: 160),
  );
  late final CurvedAnimation _curve = CurvedAnimation(
      parent: _grow, curve: Curves.easeOutCubic, reverseCurve: Curves.easeIn);
  bool _closing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_grow.status == AnimationStatus.dismissed && !_closing) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _grow.value = 1;
      } else {
        _grow.forward();
      }
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _grow.dispose();
    super.dispose();
  }

  Future<void> _close([_AccountAction? a]) async {
    if (_closing) return;
    _closing = true;
    if (!MediaQuery.disableAnimationsOf(context)) {
      try {
        await _grow.reverse();
      } catch (_) {
        // Disposed mid-animation.
      }
    }
    if (mounted) Navigator.of(context).pop(a);
  }

  void _pick(_AccountAction a) => _close(a);

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final DsGlass g = context.dsGlass;
    final AppLocalizations l = AppLocalizations.of(context);
    final TextTheme t = Theme.of(context).textTheme;
    final AuthUser? user = widget.user;
    // It grows out of the avatar's corner: top-end in every language.
    final Alignment origin =
        AlignmentDirectional.topEnd.resolve(Directionality.of(context));

    return PopScope<Object?>(
      // A tap outside or Back first shrinks the panel, then closes it.
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) _close();
      },
      child: FadeTransition(
      opacity: _curve,
      child: ScaleTransition(
      scale: Tween<double>(begin: 0.82, end: 1).animate(_curve),
      alignment: origin,
      child: DecoratedBox(
      // The soft shadow the menu used to draw (elevation 3).
      decoration: BoxDecoration(
        borderRadius: DsRadius.brLg,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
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
                  icon: Icons.card_giftcard_rounded,
                  label: l.shareTabInvite,
                  color: c.textPrimary,
                  iconColor: c.brand,
                  hover: c.brand.withValues(alpha: 0.08),
                  onTap: () => _pick(_AccountAction.invite),
                ),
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
    this.hover,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

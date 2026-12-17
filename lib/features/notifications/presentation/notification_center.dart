import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/design_system/components/ds_badge.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/press_scale.dart';
import 'package:smartbudget/design_system/motion/ds_active.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/analytics/application/alerts_controller.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/analytics/presentation/alert_presentation.dart';
import 'package:smartbudget/features/billing/application/feature_gate_provider.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/notifications/application/notifications_controller.dart';
import 'package:smartbudget/features/notifications/domain/notification_feed.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// How the Notification Center groups alerts, most pressing first.
enum NotifGroup { urgent, warning, payments, info, smart }

/// The group of [a]: Smart Insights (the Pro analyses) and what is about to
/// be paid (subscriptions, recurring items, darets) apart, the rest by
/// severity. Pure, so it is tested on its own.
NotifGroup notifGroupOf(AppAlert a) {
  switch (a.kind) {
    case AlertKind.budgetForecast:
    case AlertKind.unusualExpense:
    case AlertKind.categorySpike:
    case AlertKind.weeklyDigest:
    case AlertKind.monthlyDigest:
      return NotifGroup.smart;
    case AlertKind.subscriptionRenewal:
    case AlertKind.subscriptionTrialEnd:
    case AlertKind.subscriptionEnds:
    case AlertKind.recurringUpcoming:
    case AlertKind.recurringConfirm:
    case AlertKind.daretPayment:
    case AlertKind.daretPayout:
    case AlertKind.goalSaving: // money to put aside this month
    case AlertKind.debtDue:
      return NotifGroup.payments;
    default:
      return switch (a.severity) {
        AlertSeverity.high => NotifGroup.urgent,
        AlertSeverity.medium => NotifGroup.warning,
        AlertSeverity.info || AlertSeverity.success => NotifGroup.info,
      };
  }
}

/// The top-bar bell and its Notification Center.
///
/// - The badge counts UNREAD notifications (read state is kept per account
///   on the device, see [SeenNotificationsController]; no server calls).
/// - A notification becomes read when it is opened, or with «Mark all as
///   read»; opening the panel alone no longer clears them.
/// - The panel stays inside the screen (both directions), grows with its
///   content up to a limit, then scrolls; a tap outside closes it.
class NotificationsBell extends ConsumerStatefulWidget {
  const NotificationsBell({super.key, this.inset = 6});

  /// Padding around the bell icon (matches the other top-bar buttons).
  final double inset;

  @override
  ConsumerState<NotificationsBell> createState() => _NotificationsBellState();
}

class _NotificationsBellState extends ConsumerState<NotificationsBell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    reverseDuration: const Duration(milliseconds: 160),
  );
  late final CurvedAnimation _curve = CurvedAnimation(
      parent: _anim, curve: Curves.easeOutCubic, reverseCurve: Curves.easeIn);
  OverlayEntry? _entry;

  /// The panel is open (and not on its way out): the bell keeps the glow.
  bool _shown = false;

  @override
  void dispose() {
    _entry?.remove();
    _entry = null;
    _curve.dispose();
    _anim.dispose();
    super.dispose();
  }

  void _toggle() => _entry == null ? _open() : _close();

  List<String> get _activeIds =>
      <String>[for (final FeedItem f in ref.read(notificationsProvider)) f.id];

  void _markRead(String id) => ref
      .read(seenNotificationsProvider.notifier)
      .markRead(id, _activeIds);

  void _markAllRead() =>
      ref.read(seenNotificationsProvider.notifier).markSeen(_activeIds);

  void _open() {
    _entry = OverlayEntry(builder: (_) => _overlay());
    Overlay.of(context).insert(_entry!);
    _anim.forward(from: 0);
    setState(() => _shown = true);
  }

  Future<void> _close() async {
    if (_entry == null) return;
    if (mounted) setState(() => _shown = false);
    try {
      await _anim.reverse();
    } catch (_) {
      // Disposed mid-animation.
    }
    _entry?.remove();
    _entry = null;
    if (mounted) setState(() {});
  }

  Future<void> _openDetail(FeedItem item) async {
    _markRead(item.id);
    await _close();
    if (mounted) {
      await AlertDetailDialog.show(context, item.alert, _goToAlert);
    }
  }

  Future<void> _goDirect(FeedItem item) async {
    _markRead(item.id);
    await _close();
    if (mounted) _goToAlert(item.alert);
  }

  Future<void> _goPlans() async {
    await _close();
    if (mounted) context.go('/plans');
  }

  void _goToAlert(AppAlert alert) {
    // A highlight target the destination page picks up.
    ref.read(alertFocusProvider.notifier).state =
        AlertFocus(route: alert.route, key: alert.focusKey);
    context.go(alert.route);
    Future<void>.delayed(const Duration(seconds: 4), () {
      if (mounted) ref.read(alertFocusProvider.notifier).state = null;
    });
  }

  /// Where the panel goes: under the bell, opening into the screen, and
  /// always fully inside it (12 px margins), whatever the language.
  Widget _overlay() {
    final RenderBox? bell = context.findRenderObject() as RenderBox?;
    final RenderBox? host =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    final Size screen = host?.size ?? MediaQuery.sizeOf(context);
    final Rect r = (bell != null && host != null && bell.attached)
        ? bell.localToGlobal(Offset.zero, ancestor: host) & bell.size
        : Rect.fromLTWH(screen.width - 60, 60, 40, 40);
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    const double margin = 12;
    final double width = math.min(380.0, screen.width - 2 * margin);
    final double wantedLeft = rtl ? r.left : r.right - width;
    final double left =
        wantedLeft.clamp(margin, screen.width - width - margin).toDouble();
    final double top = r.bottom + 6;
    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    final double maxHeight =
        math.max(220.0, math.min(560.0, screen.height - top - bottomInset - 16));

    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _close,
          ),
        ),
        Positioned(
          left: left,
          top: top,
          width: width,
          // It grows out of the bell (and shrinks back into it on close).
          child: FadeTransition(
            opacity: _curve,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.82, end: 1).animate(_curve),
              alignment: Alignment(
                  (((r.center.dx - left) / width) * 2 - 1)
                      .clamp(-1.0, 1.0)
                      .toDouble(),
                  -1),
              child: NotificationCenterPanel(
                maxHeight: maxHeight,
                onOpen: _openDetail,
                onGo: _goDirect,
                onMarkAllRead: _markAllRead,
                onPlans: _goPlans,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final int count = ref.watch(unreadNotificationsProvider).length;
    final String label =
        count > 0 ? '${l.alertsSection} ($count)' : l.alertsSection;

    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: l.alertsSection,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggle,
          child: PressScale(
           child: DsActiveRing(
            active: _shown,
            child: Padding(
            padding: EdgeInsets.all(widget.inset),
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Icon(
                  count > 0
                      ? Icons.notifications_rounded
                      : Icons.notifications_none_rounded,
                  color: c.brand,
                ),
                PositionedDirectional(
                  end: -5,
                  top: -5,
                  child: AnimatedScale(
                    scale: count > 0 ? 1 : 0,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutBack,
                    // A new count pops in over the old one.
                    child: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 260),
                      switchInCurve: Curves.easeOutBack,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder:
                          (Widget child, Animation<double> a) =>
                              ScaleTransition(scale: a, child: child),
                      child: CountBadge(
                        key: ValueKey<int>(count > 9 ? 10 : count),
                        count: count,
                        color: c.expense,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            ),
           ),
          ),
        ),
      ),
    );
  }
}

/// The Notification Center itself (live: it follows the feed and the read
/// state while open).
class NotificationCenterPanel extends ConsumerStatefulWidget {
  const NotificationCenterPanel({
    super.key,
    required this.maxHeight,
    required this.onOpen,
    required this.onGo,
    required this.onMarkAllRead,
    required this.onPlans,
  });

  final double maxHeight;
  final void Function(FeedItem item) onOpen;
  final void Function(FeedItem item) onGo;
  final VoidCallback onMarkAllRead;
  final VoidCallback onPlans;

  @override
  ConsumerState<NotificationCenterPanel> createState() =>
      _NotificationCenterPanelState();
}

class _NotificationCenterPanelState
    extends ConsumerState<NotificationCenterPanel> {
  bool _unreadOnly = false;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final TextTheme t = Theme.of(context).textTheme;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final List<FeedItem> items = ref.watch(notificationsProvider);
    final Set<String> unread = ref.watch(unreadNotificationsProvider);
    final bool smartLocked =
        !ref.watch(featureGateProvider(Feature.smartAlerts)).allowed;

    final List<FeedItem> shown = _unreadOnly
        ? items.where((FeedItem f) => unread.contains(f.id)).toList()
        : items;
    final Map<NotifGroup, List<FeedItem>> groups = <NotifGroup, List<FeedItem>>{
      for (final NotifGroup g in NotifGroup.values)
        g: <FeedItem>[
          for (final FeedItem f in shown)
            if (notifGroupOf(f.alert) == g) f,
        ],
    };

    final List<Widget> rows = <Widget>[
      for (final NotifGroup g in NotifGroup.values)
        if (groups[g]!.isNotEmpty) ...<Widget>[
          _GroupHeader(group: g),
          for (final FeedItem f in groups[g]!)
            Padding(
              padding: const EdgeInsets.only(bottom: DsSpacing.xs + 2),
              child: _NotificationRow(
                item: f,
                unread: unread.contains(f.id),
                onTap: () => widget.onOpen(f),
                onGo: () => widget.onGo(f),
              ),
            ),
        ],
    ];

    const BorderRadius radius = BorderRadius.all(Radius.circular(20));
    return Material(
      type: MaterialType.transparency,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? 0.35 : 0.12),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              constraints: BoxConstraints(maxHeight: widget.maxHeight),
              decoration: BoxDecoration(
                color: c.bgElevated.withValues(alpha: dark ? 0.90 : 0.94),
                borderRadius: radius,
                border: Border.all(color: c.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // ---- Header ----
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                        DsSpacing.lg, DsSpacing.md, DsSpacing.sm, 0),
                    child: Row(
                      children: <Widget>[
                        // The title takes the room it needs first; the
                        // button shrinks before the title is cut.
                        Expanded(
                          child: Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  l.alertsSection,
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.fade,
                                  style: t.titleSmall?.copyWith(
                                      color: c.textPrimary,
                                      fontWeight: FontWeight.w700),
                                ),
                              ),
                              if (unread.isNotEmpty) ...<Widget>[
                                const SizedBox(width: DsSpacing.sm),
                                _SoftPill(
                                  text: '${unread.length}',
                                  color: c.expense,
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (unread.isNotEmpty)
                          Flexible(
                            child: TextButton(
                            onPressed: widget.onMarkAllRead,
                            style: TextButton.styleFrom(
                              foregroundColor: c.brand,
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: DsSpacing.sm),
                              textStyle: t.labelMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            child: Text(l.notifMarkAllRead,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis),
                          ),
                          ),
                      ],
                    ),
                  ),
                  // ---- Tabs ----
                  if (items.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                          DsSpacing.md, DsSpacing.sm, DsSpacing.md, 0),
                      child: Row(
                        children: <Widget>[
                          Flexible(
                            child: _TabChip(
                              label: '${l.notifTabAll} (${items.length})',
                              selected: !_unreadOnly,
                              onTap: () =>
                                  setState(() => _unreadOnly = false),
                            ),
                          ),
                          const SizedBox(width: DsSpacing.sm),
                          Flexible(
                            child: _TabChip(
                              label:
                                  '${l.notifTabUnread} (${unread.length})',
                              selected: _unreadOnly,
                              onTap: () => setState(() => _unreadOnly = true),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: DsSpacing.sm),
                  Divider(height: 1, color: c.border),
                  // ---- Content ----
                  Flexible(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      child: rows.isEmpty
                          ? _EmptyState(
                              key: ValueKey<bool>(_unreadOnly),
                              caughtUp: _unreadOnly && items.isNotEmpty,
                            )
                          : ListView(
                              key: ValueKey<bool>(_unreadOnly),
                              shrinkWrap: true,
                              padding: const EdgeInsets.fromLTRB(DsSpacing.sm,
                                  DsSpacing.xs, DsSpacing.sm, DsSpacing.xs),
                              children: rows,
                            ),
                    ),
                  ),
                  // ---- Pro (an offer, not an alert) ----
                  if (smartLocked) _ProTeaser(onTap: widget.onPlans),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Colour, icon and title of a group.
(Color, IconData, String) _groupLook(
    BuildContext context, NotifGroup g, AppLocalizations l) {
  final DsColors c = context.dsColors;
  return switch (g) {
    NotifGroup.urgent => (c.expense, Icons.error_outline_rounded,
        l.notifGroupUrgent),
    NotifGroup.warning => (c.warning, Icons.warning_amber_rounded,
        l.notifGroupWarning),
    NotifGroup.payments => (c.saving, Icons.event_repeat_rounded,
        l.notifGroupPayments),
    NotifGroup.info => (c.brand, Icons.info_outline_rounded, l.notifGroupInfo),
    NotifGroup.smart => (c.net, Icons.auto_awesome_outlined,
        l.smartAlertsTitle),
  };
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.group});
  final NotifGroup group;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final (Color color, IconData icon, String title) =
        _groupLook(context, group, l);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
          DsSpacing.xs, DsSpacing.sm, DsSpacing.xs, DsSpacing.xs),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            title,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: color, fontWeight: FontWeight.w700, letterSpacing: 0.2),
          ),
        ],
      ),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.item,
    required this.unread,
    required this.onTap,
    required this.onGo,
  });

  final FeedItem item;
  final bool unread;

  /// The row body opens the detail view.
  final VoidCallback onTap;

  /// The arrow goes straight to the alert's page.
  final VoidCallback onGo;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AlertView v = describeAlert(context, item.alert);
    final Color accent = switch (notifGroupOf(item.alert)) {
      NotifGroup.smart => c.net,
      NotifGroup.payments when item.alert.severity == AlertSeverity.info =>
        c.saving,
      _ => v.color,
    };
    final BorderRadius radius = BorderRadius.circular(14);
    // Calm, neutral rows in every theme (a coloured wash turned pink on
    // light pink themes): the kind's colour stays on the icon, and an unread
    // row is a raised card with a soft edge in that colour.
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final Color neutral = dark
        ? Color.lerp(c.surface, Colors.white, 0.03)!
        : Color.lerp(c.surface, c.textPrimary, 0.035)!;
    return Material(
      color: unread ? c.surface : neutral,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: unread
            ? BorderSide(color: accent.withValues(alpha: 0.28))
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
              DsSpacing.md, DsSpacing.sm + 2, DsSpacing.xs, DsSpacing.sm + 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(v.icon, size: 17, color: accent),
              ),
              const SizedBox(width: DsSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            v.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.labelLarge?.copyWith(
                              color: c.textPrimary,
                              fontWeight:
                                  unread ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                        if (unread) ...<Widget>[
                          const SizedBox(width: 6),
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                                color: c.brand, shape: BoxShape.circle),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      v.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall
                          ?.copyWith(color: c.textMuted, height: 1.35),
                    ),
                  ],
                ),
              ),
              Tooltip(
                message: v.actionLabel,
                child: InkResponse(
                  onTap: onGo,
                  radius: 20,
                  child: Padding(
                    padding: const EdgeInsets.all(DsSpacing.sm),
                    // Mirrors itself in RTL.
                    child: Icon(Icons.arrow_forward_rounded,
                        size: 17, color: c.brand),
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

class _TabChip extends StatelessWidget {
  const _TabChip(
      {required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(
              horizontal: DsSpacing.md, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? c.brand.withValues(alpha: 0.14) : null,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
                color: selected ? c.brand.withValues(alpha: 0.35) : c.border),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: selected ? c.brand : c.textMuted,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500),
          ),
        ),
      ),
    );
  }
}

class _SoftPill extends StatelessWidget {
  const _SoftPill({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          text,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color, fontWeight: FontWeight.w700),
        ),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({super.key, required this.caughtUp});

  /// The «Unread» tab is empty but there are (read) notifications.
  final bool caughtUp;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final TextTheme t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: DsSpacing.xl, vertical: DsSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: c.income.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              caughtUp
                  ? Icons.done_all_rounded
                  : Icons.notifications_off_outlined,
              color: c.income,
              size: 24,
            ),
          ),
          const SizedBox(height: DsSpacing.md),
          Text(
            l.alertsAllClearTitle,
            textAlign: TextAlign.center,
            style: t.titleSmall?.copyWith(
                color: c.textPrimary, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: DsSpacing.xs),
          Text(
            caughtUp ? l.notifAllCaughtUp : l.alertsAllClear,
            textAlign: TextAlign.center,
            style: t.bodySmall?.copyWith(color: c.textMuted, height: 1.4),
          ),
        ],
      ),
    );
  }
}

/// The Pro smart insights offer: calm, separate from the alerts, never
/// counted on the bell.
class _ProTeaser extends StatelessWidget {
  const _ProTeaser({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final TextTheme t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          DsSpacing.sm, DsSpacing.xs, DsSpacing.sm, DsSpacing.sm),
      child: Material(
        color: c.brand.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(DsSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.auto_awesome_outlined, size: 18, color: c.brand),
                const SizedBox(width: DsSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Flexible(
                            child: Text(l.smartAlertsTitle,
                                style: t.labelLarge?.copyWith(
                                    color: c.textPrimary,
                                    fontWeight: FontWeight.w600)),
                          ),
                          const SizedBox(width: 6),
                          const DsBadge(label: 'Pro', tone: DsBadgeTone.brand),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(l.smartAlertsLocked,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall?.copyWith(color: c.textMuted)),
                      const SizedBox(height: 4),
                      Text(l.smartAlertsSeePlans,
                          style: t.labelMedium?.copyWith(
                              color: c.brand, fontWeight: FontWeight.w700)),
                    ],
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

/// A large, centered detail view for one alert.
class AlertDetailDialog extends StatelessWidget {
  const AlertDetailDialog({super.key, required this.alert, required this.onGo});
  final AppAlert alert;
  final void Function(AppAlert alert) onGo;

  static Future<void> show(
    BuildContext context,
    AppAlert alert,
    void Function(AppAlert alert) onGo,
  ) =>
      showDialog<void>(
        context: context,
        builder: (_) => AlertDetailDialog(alert: alert, onGo: onGo),
      );

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AlertView v = describeAlert(context, alert);
    final Color accent =
        notifGroupOf(alert) == NotifGroup.smart ? c.net : v.color;

    return Dialog(
      backgroundColor: c.bgElevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: c.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(DsSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(v.icon, color: accent, size: 24),
                  ),
                  const SizedBox(width: DsSpacing.md),
                  Expanded(child: Text(v.title, style: t.titleLarge)),
                  IconButton(
                    tooltip:
                        MaterialLocalizations.of(context).closeButtonTooltip,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: c.textMuted),
                  ),
                ],
              ),
              const SizedBox(height: DsSpacing.lg),
              Text(
                v.description,
                style:
                    t.bodyLarge?.copyWith(color: c.textPrimary, height: 1.55),
              ),
              const SizedBox(height: DsSpacing.xl),
              DsButton(
                label: v.actionLabel,
                icon: Icons.arrow_forward_rounded,
                expand: true,
                onPressed: () {
                  Navigator.of(context).pop();
                  onGo(alert);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The small red count on the bell.
class CountBadge extends StatelessWidget {
  const CountBadge({super.key, required this.count, required this.color});
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
      padding: EdgeInsets.symmetric(horizontal: count > 9 ? 4 : 0),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
            color: context.dsColors.bgElevated, width: 1.5),
      ),
      child: Text(
        count > 9 ? '9+' : '$count',
        style: const TextStyle(
            color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }
}

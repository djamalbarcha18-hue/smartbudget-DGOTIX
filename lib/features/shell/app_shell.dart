import 'package:flutter/material.dart';
import 'package:smartbudget/features/daret/presentation/daret_import_sheet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/design_system/components/ds_backdrop.dart';
import 'package:smartbudget/design_system/motion/ds_motion.dart';
import 'package:smartbudget/design_system/tokens/ds_breakpoints.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/features/search/app_search.dart';
import 'package:smartbudget/features/shell/app_footer.dart';
import 'package:smartbudget/features/shell/app_top_bar.dart';
import 'package:smartbudget/features/shell/back_steps.dart';
import 'package:smartbudget/features/shell/nav_destinations.dart';
import 'package:smartbudget/features/shell/nav_seen.dart';
import 'package:smartbudget/features/shell/nav_sidebar.dart';
import 'package:smartbudget/features/quick_entry/presentation/shared_text_listener.dart';
import 'package:smartbudget/features/reminders/presentation/reminder_section.dart';
import 'package:smartbudget/features/smart_guide/presentation/smart_guide_layer.dart';
import 'package:smartbudget/features/smart_guide/domain/smart_guide.dart';
import 'package:smartbudget/features/smart_guide/presentation/smart_guide_target.dart';

/// Responsive application shell: a floating glass sidebar on desktop/tablet,
/// a drawer on mobile, a floating glass top bar and a compact footer — all
/// over the ambient [DsBackdrop]. Every glass surface inside shares one
/// [BackdropGroup], so their blurs cost a single backdrop pass.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final String route = GoRouterState.of(context).uri.path;
    final bool isMobile = context.isMobile;

    void go(String r) {
      context.go(r);
      if (isMobile) Navigator.of(context).maybePop(); // close drawer
    }

    final double inset = isMobile ? 8 : 12;
    final Widget content = _BarSlimmer(
      enabled: isMobile,
      route: route,
      builder: (bool slim, Widget page) => Column(
      children: <Widget>[
        AnimatedPadding(
          duration: DsMotion.reduced(context) ? Duration.zero : DsMotion.panel,
          curve: DsMotion.ease,
          padding: EdgeInsetsDirectional.fromSTEB(
              isMobile ? inset : 0, slim ? 4 : inset, inset, 0),
          child: Builder(
            builder: (BuildContext ctx) => AppTopBar(
              compact: slim,
              onOpenMenu: () => Scaffold.of(ctx).openDrawer(),
            ),
          ),
        ),
        // A page's route silences, for screen readers, whatever was painted
        // before it. Its own semantics container keeps that inside the page;
        // without it the top bar and the side menu did not exist for them.
        Expanded(
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            child: page,
          ),
        ),
        _MarkSeen(route: route),
        // Phones keep the whole screen for the page; the legal and help
        // links are in Support, in the menu.
        if (!isMobile) const AppFooter(),
      ],
      ),
      page: child,
    );

    // A tap on the daily reminder opens quick entry here, and a bank
    // message shared with the app opens a filled-in transaction.
    Widget sceneOnly(Widget scaffold) => ReminderTapListener(
          child: SharedTextListener(
            // A daret a member shared by link is offered here.
            child: DaretImportListener(
                child: Stack(
              children: <Widget>[
                const Positioned.fill(child: DsBackdrop()),
                BackdropGroup(child: scaffold),
                // The guided tour (SmartGuide), over the menu and the page;
                // nothing at all while no tour runs.
                Positioned.fill(child: SmartGuideLayer(route: route)),
              ],
            )),
          ),
        );

    // The phone's back button goes back a page at a time.
    Widget scene(Widget scaffold) => BackSteps(
          location: GoRouterState.of(context).uri.toString(),
          child: sceneOnly(scaffold),
        );

    if (isMobile) {
      return _withSearchShortcut(
        context,
        scene(Scaffold(
          backgroundColor: Colors.transparent,
          drawer: Drawer(
            width: 288,
            backgroundColor: c.bgElevated,
            child: NavSidebar(currentRoute: route, onSelect: go, width: 288),
          ),
          // Android draws the app under the status and navigation bars
          // (edge to edge); the backdrop fills them, the content stays clear.
          body: SafeArea(child: content),
        )),
      );
    }

    return _withSearchShortcut(
      context,
      scene(Scaffold(
        backgroundColor: Colors.transparent,
        body: Row(
          children: <Widget>[
            Padding(
              padding: EdgeInsets.all(inset),
              child: SmartGuideTarget(
                anchor: GuideAnchor.navMenu,
                child: NavSidebar(
                  currentRoute: route,
                  onSelect: go,
                  floating: true,
                  // A collapsed icon-rail for tablet is a future enhancement;
                  // for now the full sidebar is shown on every non-mobile
                  // width.
                  width: 256,
                ),
              ),
            ),
            Expanded(child: content),
          ],
        ),
      )),
    );
  }

  /// Wraps the shell so Ctrl+K / ⌘+K opens the command palette from anywhere.
  Widget _withSearchShortcut(BuildContext context, Widget child) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
            AppSearchDialog.show(context),
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true): () =>
            AppSearchDialog.show(context),
      },
      child: Focus(autofocus: true, child: child),
    );
  }
}

/// Opening a page marked "new" in the menu takes its badge away.
class _MarkSeen extends ConsumerWidget {
  const _MarkSeen({required this.route});
  final String route;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool fresh = AppNav.destinations
            .any((NavDestination d) => d.isNew && d.route == route) &&
        !ref.watch(navSeenProvider).contains(route);
    if (fresh) {
      WidgetsBinding.instance.addPostFrameCallback(
          (_) => ref.read(navSeenProvider.notifier).markSeen(route));
    }
    return const SizedBox.shrink();
  }
}

/// Watches the page's vertical scrolling (phones only) and tells the top bar
/// when to slim: a deliberate scroll down slims it, any scroll up or reaching
/// the top brings it back to full size. Opening another page starts full.
class _BarSlimmer extends StatefulWidget {
  const _BarSlimmer({
    required this.enabled,
    required this.route,
    required this.page,
    required this.builder,
  });

  final bool enabled;
  final String route;
  final Widget page;
  final Widget Function(bool slim, Widget page) builder;

  @override
  State<_BarSlimmer> createState() => _BarSlimmerState();
}

class _BarSlimmerState extends State<_BarSlimmer> {
  bool _slim = false;

  /// How far the page must travel one way before the bar changes, so small
  /// finger jitters never make it flicker.
  static const double _down = 24;
  static const double _up = 12;
  double _run = 0;

  @override
  void didUpdateWidget(_BarSlimmer old) {
    super.didUpdateWidget(old);
    if (old.route != widget.route || !widget.enabled) {
      _run = 0;
      _slim = false;
    }
  }

  void _set(bool slim) {
    if (_slim != slim) setState(() => _slim = slim);
  }

  bool _onScroll(ScrollUpdateNotification n) {
    final ScrollMetrics m = n.metrics;
    final double? delta = n.scrollDelta;
    // Only the page going up and down: not carousels, tabs or charts.
    if (m.axis != Axis.vertical || delta == null) return false;
    // Pages too short to scroll much keep the full bar.
    if (m.maxScrollExtent < 120 || m.pixels <= 8) {
      _run = 0;
      _set(false);
      return false;
    }
    // A new direction starts a new run.
    if ((delta > 0) != (_run > 0)) _run = 0;
    _run += delta;
    if (_run > _down) _set(true);
    if (_run < -_up) _set(false);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.builder(false, widget.page);
    return widget.builder(
      _slim,
      NotificationListener<ScrollUpdateNotification>(
        onNotification: _onScroll,
        child: widget.page,
      ),
    );
  }
}

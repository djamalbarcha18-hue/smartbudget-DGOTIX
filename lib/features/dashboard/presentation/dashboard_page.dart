import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'package:smartbudget/core/settings/optional_features.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/sadaqah/presentation/sadaqah_promo_card.dart';
import 'package:smartbudget/features/transactions/domain/entry_date.dart';
import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/design_system/brand/dgotix_brand_lockup.dart';
import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/core/l10n/month_names.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/design_system/components/monthly_bars_chart.dart';
import 'package:smartbudget/design_system/components/ds_section_header.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/tokens/ds_breakpoints.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/design_system/tokens/ds_typography.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/backup/presentation/backup_reminder_card.dart';
import 'package:smartbudget/features/dashboard/application/dashboard_controller.dart';
import 'package:smartbudget/features/dashboard/presentation/dashboard_cards.dart';
import 'package:smartbudget/features/billing/application/feature_gate_provider.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/dashboard/presentation/home_basic_card.dart';
import 'package:smartbudget/features/dashboard/presentation/home_month_card.dart';
import 'package:smartbudget/features/dashboard/presentation/home_weeks_card.dart';
import 'package:smartbudget/features/dashboard/presentation/performance_tab.dart';
import 'package:smartbudget/features/month_story/presentation/month_story_page.dart';
import 'package:smartbudget/features/onboarding/presentation/welcome_card.dart';
import 'package:smartbudget/features/ramadan/presentation/season_home_card.dart';
import 'package:smartbudget/features/recurring/domain/recurrence_engine.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/install/presentation/install_widgets.dart';
import 'package:smartbudget/features/quick_entry/presentation/quick_entry_sheet.dart';
import 'package:smartbudget/features/transactions/presentation/transaction_editor_sheet.dart';
import 'package:smartbudget/features/trips/presentation/trip_home_card.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/design_system/components/ds_skeleton.dart';
import 'package:smartbudget/features/sync/application/data_loading.dart';
import 'package:smartbudget/features/sync/presentation/page_skeleton.dart';
import 'package:smartbudget/features/subscriptions/presentation/subscription_due.dart';
import 'package:smartbudget/features/smart_guide/domain/smart_guide.dart';
import 'package:smartbudget/features/smart_guide/presentation/smart_guide_target.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/design_system/components/money_privacy.dart';
import 'package:smartbudget/features/transactions/presentation/category_badge.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/analytics/presentation/alert_presentation.dart';
import 'package:smartbudget/features/notifications/application/notifications_controller.dart';
import 'package:smartbudget/features/notifications/domain/notification_feed.dart';
import 'package:smartbudget/features/dashboard/application/focus_hidden.dart';

/// Live dashboard: KPIs and breakdowns computed from the user's transactions
/// via [FinanceCalculator] (the SmartBudget rules). With no data, tiles show a
/// neutral empty state ("—") — never a fabricated number.
class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  /// Home and Performance side by side: a swipe moves between them (the
  /// direction follows the language), a tap on a tab slides there.
  late final PageController _pages =
      PageController(initialPage: ref.read(dashboardTabProvider));

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    // A real name only (typed at sign-up or from Google): never the part of
    // the email before "@", which reads like a username. No name: the
    // greeting stands alone.
    final String? name =
        ref.watch(authControllerProvider).user?.displayName;
    final DashboardScope scope = ref.watch(dashboardScopeProvider);
    final FinanceSummary summary = ref.watch(scopedSummaryProvider);
    // Nothing on the device yet but it is on its way (the device's copy being
    // read, or a new device waiting for the cloud copy): the figures and
    // panels show their skeletons instead of empty states.
    final bool waiting = awaitingData(ref.watch(transactionsProvider),
        cloudPending: ref.watch(firstCloudCopyPendingProvider));

    // Nothing recorded yet (and nothing on its way): only what helps to
    // start, not a page of empty charts.
    final bool nothingYet = !waiting &&
        (ref.watch(transactionsProvider).valueOrNull?.isEmpty ?? false);

    // "Welcome to SmartBudget" until something is recorded; then a greeting
    // for the time of day, which changes through the day instead of the same
    // "welcome back" every time.
    final String hello =
        nothingYet ? l.welcomeFirst : greetingFor(l, AppClock.now());

    const double gap = DsSpacing.gridGap;
    const EdgeInsets pad = EdgeInsets.fromLTRB(DsSpacing.pageGutter,
        DsSpacing.pageGutter, DsSpacing.pageGutter, 96);

    // Home: everything under the tabs (or the whole page before anything
    // is recorded).
    final List<Widget> home = <Widget>[
      const WelcomeCard(),
      // The one seasonal place: Ramadan, then the seasons after it.
      if (nothingYet) const SeasonHomeCard(),
      if (ref.watch(optionalFeaturesProvider).contains(OptionalFeature.giving))
        const SadaqahHomeCard(),
      const BackupReminderCard(),
      const InstallBanner(),
      if (waiting) ...<Widget>[
        const PageSkeleton(child: _HomeSkeleton()),
      ] else if (!nothingYet) ...<Widget>[
        // Last month's story, the first week of the month.
        const MonthStoryHomeCard(),
        // ① The home card: what can be spent today, the pace of the
        //    month, and income, expenses and the difference.
        SmartGuideTarget(
          anchor: GuideAnchor.dashboardKpis,
          // The premium card is PRO; FREE gets the plain one, same figures.
          child: ref.watch(featureGateProvider(Feature.luxuryHome)).allowed
              ? HomeMonthCard(scope: scope, summary: summary)
              : HomeBasicCard(scope: scope, summary: summary),
        ),
        const SizedBox(height: gap),
        const SeasonHomeCard(),
        // A subscription charge waiting for "was it charged?" (only then).
        const SubscriptionDueBanner(),
        // ② Smart Focus: the one financial event that matters now, from
        //    the same alerts as the bell; nothing at all when there is
        //    none.
        const _SmartFocus(),
        // ③ The month as four weeks of spending (a tap on one shows where
        //    it went). They add up to the month's expenses on the card.
        const HomeWeeksCard(),
        // ④ Goals and what is due soon, in quiet rows (the health score is
        //    on the Performance tab).
        const HomeStatusList(),
        const SizedBox(height: gap),
        // SmartTrip (hidden until it launches): the trip closest in time.
        if (AppEnv.smartTrip) ...const <Widget>[
          TripHomeCard(),
          SizedBox(height: gap),
        ],
        // ④ The last few entries, and the way to all of them.
        const _RecentTransactionsCard(),
        const SizedBox(height: gap),
        // ⑤ The features used most, one tap away (everything else is in
        //    the menu).
        const SmartGuideTarget(
          anchor: GuideAnchor.shortcuts,
          child: _Shortcuts(),
        ),
      ],
    ];

    final Widget page;
    if (nothingYet) {
      // The greeting only before anything is recorded: afterwards the top
      // bar already has the logo and the month, and the home card says the
      // rest. While the records load, the page already has its final shape
      // (tabs, then grey cards where the figures will be): nothing jumps
      // when they arrive.
      page = SingleChildScrollView(
        // Room under the last card for the floating add button.
        padding: pad,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SmartGuideTarget(
              anchor: GuideAnchor.dashboardHeader,
              child: _Header(
                  hello: hello,
                  name: firstNameOf(name),
                  scope: scope,
                  quiet: nothingYet),
            ),
            const SizedBox(height: DsSpacing.lg),
            ...home,
          ],
        ),
      );
    } else {
      // Home and Performance: the tabs stay at the top, the two pages slide
      // under them with the finger. Each page keeps its own scroll place,
      // and Performance is only built the first time it is opened.
      page = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Close under the top bar: the tabs are a thin strip, not a
          // section of their own.
          Padding(
            padding: const EdgeInsets.fromLTRB(DsSpacing.pageGutter,
                DsSpacing.xs, DsSpacing.pageGutter, 0),
            child: SmartGuideTarget(
                anchor: GuideAnchor.homeTabs,
                child: SmartGuideTarget(
                    anchor: GuideAnchor.dashboardHeader,
                    child: _Tabs(pages: _pages, enabled: !waiting))),
          ),
          Expanded(
            child: PageView(
              controller: _pages,
              // Nothing to compare yet while the records load.
              physics: waiting
                  ? const NeverScrollableScrollPhysics()
                  : const PageScrollPhysics(),
              onPageChanged: (int i) =>
                  ref.read(dashboardTabProvider.notifier).state = i,
              children: <Widget>[
                _KeepAlive(
                  child: SingleChildScrollView(
                    padding: pad.copyWith(top: DsSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: home,
                    ),
                  ),
                ),
                _KeepAlive(
                  child: SingleChildScrollView(
                    padding: pad.copyWith(top: DsSpacing.md),
                    child: const PerformanceTab(),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }
    return Stack(
      children: <Widget>[
        Positioned.fill(child: page),
        // Quick entry, always at hand.
        PositionedDirectional(
          end: DsSpacing.lg,
          bottom: DsSpacing.lg,
          child: SmartGuideTarget(
            anchor: GuideAnchor.addButton,
            child: FloatingActionButton(
            heroTag: 'dashboard-quick-entry',
            elevation: 2,
            shape: const CircleBorder(),
            tooltip: l.quickTitle,
            backgroundColor: c.brand,
            foregroundColor: c.onBrand,
            onPressed: () => QuickEntrySheet.show(context,
                date: _entryDate(ref, scope)),
            child: const Icon(Icons.add_rounded, size: 30),
          ),
          ),
        ),
      ],
    );
  }
}

/// The date a new entry gets: in the period the dashboard shows, not
/// necessarily today's month.
DateTime _entryDate(WidgetRef ref, DashboardScope scope) {
  final DateTime now = AppClock.now();
  final int y = ref.read(selectedYearProvider);
  final int m = scope == DashboardScope.month
      ? ref.read(selectedMonthProvider).clamp(1, 12)
      : now.month;
  return entryDateForMonth(now, y, m);
}

/// The two buttons that matter most, under the home card: income in green
/// with an arrow coming in, expense in red with an arrow going out (the same
/// colours and arrows as everywhere else money moves in the app).

/// ② Smart Focus: the most important current financial event (high, then
/// medium), taken from the bell's own feed so the two never disagree; "+N"
/// when there are more (they are all in the bell). Nothing is shown when
/// nothing needs attention.
class _SmartFocus extends ConsumerWidget {
  const _SmartFocus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Set<String> hidden =
        ref.watch(focusHiddenProvider) ?? const <String>{};
    final List<FeedItem> feed = <FeedItem>[
      for (final AlertSeverity level in const <AlertSeverity>[
        AlertSeverity.high,
        AlertSeverity.medium,
      ])
        for (final FeedItem f in ref.watch(notificationsProvider))
          if (f.alert.severity == level && !hidden.contains(f.id)) f,
      // Then good news worth seeing (a goal half way or reached), never
      // routine information.
      for (final FeedItem f in ref.watch(notificationsProvider))
        if (f.alert.kind == AlertKind.goalMilestone && !hidden.contains(f.id))
          f,
    ];
    if (feed.isEmpty) return const SizedBox.shrink();
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final FeedItem top = feed.first;
    final AlertView v = describeAlert(context, top.alert);
    return Padding(
      padding: const EdgeInsets.only(bottom: DsSpacing.gridGap),
      // Tinted by how serious it is (red, amber, green or blue), softly, so
      // the colour says the level without being louder than the home card.
      child: Material(
        color: Color.alphaBlend(v.color.withValues(alpha: 0.07), c.surface),
        shape: RoundedRectangleBorder(
          borderRadius: DsRadius.brLg,
          side: BorderSide(color: v.color.withValues(alpha: 0.30)),
        ),
        child: InkWell(
          borderRadius: DsRadius.brLg,
          onTap: () => context.go(v.route),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
                DsSpacing.md, DsSpacing.md, DsSpacing.xs, DsSpacing.md),
            child: Row(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                      color: v.color.withValues(alpha: 0.16),
                      shape: BoxShape.circle),
                  child: Icon(v.icon, color: v.color, size: 20),
                ),
                const SizedBox(width: DsSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(v.title,
                          style: t.titleSmall?.copyWith(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(v.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall?.copyWith(color: c.textMuted)),
                    ],
                  ),
                ),
                if (feed.length > 1) ...<Widget>[
                  const SizedBox(width: DsSpacing.sm),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: v.color.withValues(alpha: 0.14),
                      borderRadius: DsRadius.brPill,
                    ),
                    child: Text(ltr('+${feed.length - 1}'),
                        style: t.labelSmall?.copyWith(
                            color: v.color, fontWeight: FontWeight.w700)),
                  ),
                ],
                // Hide this one here: the next event (if any) takes its
                // place. It stays in the bell, and comes back when its
                // situation changes (a new date, a new month).
                IconButton(
                  tooltip: l.dashFocusHide,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.close_rounded, size: 18, color: c.textMuted),
                  onPressed: () =>
                      ref.read(focusHiddenProvider.notifier).hide(top.id),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ⑤ The features people use most, one tap away.
class _Shortcuts extends StatelessWidget {
  const _Shortcuts();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final List<(IconData, String, String)> items = <(IconData, String, String)>[
      // What people open day to day or week to week; everything else is one
      // tap away under "View all" (the menu). Performance (charts) is a
      // swipe away, so it is not repeated here.
      (Icons.calendar_month_outlined, l.navMonthlyBudget, '/budget'),
      (Icons.flag_outlined, l.navGoals, '/goals'),
      (Icons.currency_exchange_rounded, l.navMarkets, '/markets'),
      // The assistant under its brand name, in every language.
      (Icons.auto_awesome_outlined, 'DGOTIX AI', '/assistant'),
    ];
    final ScaffoldState? shell = Scaffold.maybeOf(context);
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    // Everything takes the theme's colour: a faint wash of it on the panel,
    // a soft tint of it on each tile (lighter than the panel), and the icon
    // in the colour itself.
    final Color panel = dark
        ? Color.alphaBlend(
            c.brand.withValues(alpha: 0.06), Color.lerp(c.surface, Colors.black, 0.18)!)
        : Color.alphaBlend(c.brand.withValues(alpha: 0.07), c.surface);
    final Color tile = dark
        ? Color.alphaBlend(c.brand.withValues(alpha: 0.16), c.surfaceMuted)
        : Color.alphaBlend(c.brand.withValues(alpha: 0.05), Colors.white);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DsSectionHeader(
            title: l.dashShortcuts,
            icon: Icons.bolt_rounded,
            // Every feature: the menu (on a phone, where it is a drawer).
            trailing: shell != null && shell.hasDrawer
                ? TextButton(
                    onPressed: shell.openDrawer,
                    child: Text(l.viewAll),
                  )
                : null,
          ),
          const SizedBox(height: DsSpacing.md),
          // A soft panel holding a tile per feature: a light rounded square
          // with one outline icon in the theme's colour, the name under it.
          Container(
            padding: const EdgeInsets.fromLTRB(
                DsSpacing.sm, DsSpacing.md, DsSpacing.sm, DsSpacing.sm),
            decoration: BoxDecoration(
              color: panel,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                for (final (IconData icon, String label, String route)
                    in items)
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => context.go(route),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 4),
                        child: Column(
                          children: <Widget>[
                            Container(
                              width: 60,
                              height: 60,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: tile,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                    color: c.brand.withValues(alpha: 0.18),
                                    width: 0.8),
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: c.shadow,
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Icon(icon, color: c.brand, size: 26),
                            ),
                            const SizedBox(height: 8),
                            Text(label,
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: t.labelMedium?.copyWith(
                                    color: c.textPrimary,
                                    fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}



/// The greeting for [now]: morning (5:00-11:59), afternoon (12:00-17:59),
/// evening (18:00-4:59).
String greetingFor(AppLocalizations l, DateTime now) => switch (now.hour) {
      >= 5 && < 12 => l.greetingMorning,
      >= 12 && < 18 => l.greetingAfternoon,
      _ => l.greetingEvening,
    };

/// The first name only ("Djamal" for "Djamal eddine"), so the line stays short.
String? firstNameOf(String? name) {
  final String n = (name ?? '').trim();
  if (n.isEmpty) return null;
  return n.split(RegExp(r'\s+')).first;
}

class _Header extends ConsumerWidget {
  const _Header(
      {required this.hello,
      required this.name,
      required this.scope,
      this.quiet = false});
  final String hello;
  final String? name;
  final DashboardScope scope;

  /// No period switch and no "add" buttons: the welcome card has them.
  final bool quiet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final bool isMobile = context.isMobile;
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final String year = '${ref.watch(selectedYearProvider)}';
    final int month = ref.watch(selectedMonthProvider).clamp(1, 12);
    // Which period the figures below cover.
    final String period = scope == DashboardScope.month
        ? l.dashSummaryMonth(
            MonthNames.full(lang: appLangOf(context))[month - 1], year)
        : l.dashSummaryYear(year);

    // The month/year switch lives under "More details"; the period itself
    // is picked in the top bar.
    const List<Widget> actions = <Widget>[];

    final Widget titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // On a phone the side menu that holds the logo is hidden: the full logo
        // sits above the greeting on the first screen (the top bar carries the
        // "DG" mark on every page). The desktop sidebar already shows it.
        if (isMobile) ...<Widget>[
          Semantics(
            label: AppConfig.parentBrand,
            image: true,
            child: SvgPicture.asset(
              // Emerald Night keeps the original colored logo (see the lockup).
              Theme.of(context).brightness == Brightness.dark &&
                      BrandAssets.keepsColoredLogo(context.dsColors)
                  ? BrandAssets.dgotixColored
                  : BrandAssets.dgotixFor(Theme.of(context).brightness),
              colorMapper: Theme.of(context).brightness == Brightness.dark &&
                      BrandAssets.keepsColoredLogo(context.dsColors)
                  ? OnDarkLogoColors(context.dsColors.textPrimary)
                  : null,
              height: 26,
              width: DgotixBrandLockup.logoWidthFor(26),
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: DsSpacing.sm),
        ],
        // One line: the name in the brand colour, isolated from the sentence
        // so a Latin name does not pull the comma across it in Arabic.
        Text.rich(
          TextSpan(
            style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            children: <InlineSpan>[
              if (name == null)
                TextSpan(text: hello)
              else ...<InlineSpan>[
                // The comma as the language writes it ("،" in Arabic).
                TextSpan(
                    text: Directionality.of(context) == TextDirection.rtl
                        ? '$hello، '
                        : '$hello, '),
                TextSpan(
                  text: '\u2068$name\u2069',
                  style: TextStyle(color: c.brand, fontWeight: FontWeight.w800),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.calendar_month_outlined, size: 15, color: c.brand),
            const SizedBox(width: 6),
            Flexible(
              child: Text(period,
                  style: t.bodyMedium?.copyWith(
                      color: c.textMuted, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ],
    );

    if (actions.isEmpty) return titleBlock;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(child: titleBlock),
        const SizedBox(width: DsSpacing.sm),
        ...actions,
      ],
    );
  }
}

/// Monthly income vs expense bars with a savings (net) line overlay.
class MonthlyComparisonCard extends ConsumerWidget {
  const MonthlyComparisonCard({super.key, this.besideExpand = false});

  /// An expand button sits over the top corner: keep the legend clear of it.
  final bool besideExpand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final List<MonthPoint> points = ref.watch(monthlyTrendProvider);
    final bool hasData = points.any((MonthPoint p) =>
        p.income.minorUnits > 0 || p.expense.minorUnits > 0);

    final AppLang lang = appLangOf(context);
    final DateTime now = AppClock.now();
    final int year = ref.watch(selectedYearProvider);
    final int? running = year == now.year ? now.month - 1 : null;
    final int last = year < now.year
        ? 11
        : (year == now.year ? now.month - 1 : -1);
    final Widget legend = Wrap(
      spacing: DsSpacing.lg,
      runSpacing: DsSpacing.xs,
      children: <Widget>[
        _LegendDot(color: c.income, label: l.legendIncome),
        _LegendDot(color: c.expense, label: l.legendExpenses),
        _LegendDot(color: c.chartAccent, label: l.legendNet),
      ],
    );
    final Widget header = DsSectionHeader(
        title: l.sectionMonthlyComparison, icon: Icons.bar_chart_rounded);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints cons) =>
                cons.maxWidth >= 560
                    ? Row(children: <Widget>[
                        Expanded(child: header),
                        const SizedBox(width: DsSpacing.md),
                        legend,
                        if (besideExpand) const SizedBox(width: 36),
                      ])
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          header,
                          const SizedBox(height: DsSpacing.sm),
                          legend,
                        ],
                      ),
          ),
          const SizedBox(height: DsSpacing.lg),
          Expanded(
            child: !hasData
                ? Center(
                    child: Text(l.emptyTransactionsMessage,
                        style: Theme.of(context).textTheme.bodySmall),
                  )
                : LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints cons) =>
                        MonthlyBarsChart(
                      points: points,
                      income: c.income,
                      expense: c.expense,
                      net: c.chartAccent,
                      loss: c.expense,
                      axis: c.textFaint,
                      grid: c.border,
                      height: cons.maxHeight,
                      monthLabels: MonthNames.short(lang: lang),
                      monthNames: MonthNames.full(lang: lang),
                      seriesLabels: <String>[
                        l.legendIncome,
                        l.legendExpenses,
                        l.legendNet,
                      ],
                      // This year: the month still running is "to date",
                      // the months after it have no figures yet.
                      partialIndex: running,
                      lastIndex: last,
                      toDateLabel: l.chartToDate,
                      masked: MoneyPrivacy.maybeOf(context)?.masked ?? false,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 10,
          height: 10,
          decoration:
              BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _RecentTransactionsCard extends ConsumerWidget {
  const _RecentTransactionsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final List<Transaction> all =
        ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[];
    final List<Transaction> recent = all.take(3).toList();

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DsSectionHeader(
            title: l.recentTransactions,
            icon: Icons.receipt_long_outlined,
            trailing: recent.isEmpty
                ? null
                : TextButton(
                    onPressed: () => context.go('/transactions'),
                    style: TextButton.styleFrom(foregroundColor: c.brand),
                    child: Text(l.viewAll),
                  ),
          ),
          const SizedBox(height: DsSpacing.md),
          // Sized to its few rows: no fixed height, no inner scrolling.
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints cons) {
              // Wide: a proper table. Narrow: the compact tiles.
              if (cons.maxWidth >= 640) {
                return _TransactionsTable(txns: recent);
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (int i = 0; i < recent.length; i++) ...<Widget>[
                    if (i > 0) Divider(height: 1, color: c.border),
                    _RecentRow(txn: recent[i]),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Recent transactions as a table: date, type, category, description and
/// amount. Rows open the editor, like everywhere else transactions appear.
class _TransactionsTable extends StatelessWidget {
  const _TransactionsTable({required this.txns});
  final List<Transaction> txns;

  static const List<int> _flex = <int>[2, 2, 2, 4, 2];

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final TextStyle? head =
        t.labelMedium?.copyWith(color: c.textFaint, fontWeight: FontWeight.w700);

    Widget cell(int i, Widget child, {bool end = false}) => Expanded(
          flex: _flex[i],
          child: Align(
            alignment: end
                ? AlignmentDirectional.centerEnd
                : AlignmentDirectional.centerStart,
            child: child,
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          padding: const EdgeInsets.symmetric(
              horizontal: DsSpacing.md, vertical: DsSpacing.sm),
          decoration: BoxDecoration(
            color: c.surfaceMuted,
            borderRadius: DsRadius.brMd,
          ),
          child: Row(
            children: <Widget>[
              cell(0, Text(l.fieldDate, style: head)),
              cell(1, Text(l.fieldType, style: head)),
              cell(2, Text(l.fieldCategory, style: head)),
              cell(3, Text(l.fieldDescription, style: head)),
              cell(4, Text(l.fieldAmount, style: head), end: true),
              const SizedBox(width: 28),
            ],
          ),
        ),
        for (int i = 0; i < txns.length; i++) ...<Widget>[
          if (i > 0) Divider(height: 1, color: c.border),
          _TableRow(txn: txns[i], cell: cell),
        ],
      ],
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({required this.txn, required this.cell});
  final Transaction txn;
  final Widget Function(int i, Widget child, {bool end}) cell;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLang lang = appLangOf(context);
    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    final Color tone = txn.isIncome ? c.income : c.expense;
    final String category = Catalog.label(txn.category, lang: lang);

    return InkWell(
      borderRadius: DsRadius.brMd,
      hoverColor: c.textPrimary.withValues(alpha: 0.04),
      onTap: () =>
          TransactionEditorSheet.show(context, type: txn.type, existing: txn),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: DsSpacing.md, vertical: DsSpacing.md),
        child: Row(
          children: <Widget>[
            cell(
              0,
              Text(DateFormat('yyyy-MM-dd').format(txn.date),
                  style: DsTypography.mono(t.bodySmall ?? const TextStyle())),
            ),
            cell(
              1,
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: 0.12),
                  borderRadius: DsRadius.brPill,
                  border: Border.all(color: tone.withValues(alpha: 0.28)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                        txn.isIncome
                            ? Icons.south_west_rounded
                            : Icons.north_east_rounded,
                        size: 12,
                        color: tone),
                    const SizedBox(width: 4),
                    Text(txn.isIncome ? l.txnTypeIncome : l.txnTypeExpense,
                        style: t.labelSmall?.copyWith(
                            color: tone, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
            cell(
              2,
              Text(category,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodySmall?.copyWith(color: c.textPrimary)),
            ),
            cell(
              3,
              Row(
                children: <Widget>[
                  if (RecurrenceEngine.isRecurring(txn)) ...<Widget>[
                    Tooltip(
                      message: l.recurringBadge,
                      child: Icon(Icons.event_repeat_outlined,
                          size: 14, color: c.textFaint),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                        txn.description.isEmpty ? '—' : txn.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall),
                  ),
                ],
              ),
            ),
            cell(
              4,
              Text(
                ltr('${txn.isIncome ? '+' : '−'} ${MoneyFormatter.format(txn.amount)}'),
                style: DsTypography.mono(t.titleSmall ?? const TextStyle())
                    .copyWith(color: tone, fontWeight: FontWeight.w700),
              ),
              end: true,
            ),
            SizedBox(
              width: 28,
              child: Icon(
                  rtl
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  size: 18,
                  color: c.textFaint),
            ),
          ],
        ),
      ),
    );
  }
}



/// One recent entry on a phone: its category badge, name and date, and the
/// amount. A tap opens it, as everywhere else entries appear (the full
/// actions are on the transactions page).
class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.txn});
  final Transaction txn;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLang lang = appLangOf(context);
    final Color tone = txn.isIncome ? c.income : c.expense;
    final String category = Catalog.label(txn.category, lang: lang);
    final bool masked = MoneyPrivacy.maybeOf(context)?.masked ?? false;
    return InkWell(
      borderRadius: DsRadius.brMd,
      onTap: () =>
          TransactionEditorSheet.show(context, type: txn.type, existing: txn),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: DsSpacing.sm + 2),
        child: Row(
          children: <Widget>[
            CategoryBadge(category: txn.category, type: txn.type, size: 40),
            const SizedBox(width: DsSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(txn.description.isEmpty ? category : txn.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  Text(shortDayText(Localizations.localeOf(context), txn.date),
                      style: t.bodySmall?.copyWith(color: c.textMuted)),
                ],
              ),
            ),
            const SizedBox(width: DsSpacing.sm),
            Text(
              ltr(masked
                  ? MoneyPrivacy.mask
                  : '${txn.isIncome ? '+' : '−'} ${MoneyFormatter.format(txn.amount)}'),
              style: DsTypography.mono(t.titleSmall ?? const TextStyle())
                  .copyWith(color: tone, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

/// Which dashboard tab is open: 0 Home, 1 Performance (per session).
final dashboardTabProvider = StateProvider<int>((ref) => 0);

/// Home | Performance, underlined like the tabs people know. The line
/// slides with the finger while the pages are swiped.
class _Tabs extends ConsumerWidget {
  const _Tabs({required this.pages, this.enabled = true});

  final PageController pages;

  /// Off while the records load.
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final int tab = ref.watch(dashboardTabProvider);

    void go(int i) {
      ref.read(dashboardTabProvider.notifier).state = i;
      if (pages.hasClients) {
        pages.animateToPage(i,
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic);
      }
    }

    Widget item(int i, String label) => Expanded(
          child: InkWell(
            onTap: enabled ? () => go(i) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Center(
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 180),
                  style: (Theme.of(context).textTheme.titleSmall ??
                          const TextStyle())
                      .copyWith(
                          fontWeight: FontWeight.w700,
                          color: tab == i ? c.onPageAccent : c.onPageMuted),
                  child: Text(label),
                ),
              ),
            ),
          ),
        );

    return DecoratedBox(
      decoration: BoxDecoration(
          border: Border(
              bottom: BorderSide(
                  color: c.darkPage
                      ? c.onPageMuted.withValues(alpha: 0.2)
                      : c.border))),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              item(0, l.navDashboard),
              item(1, l.dashTabPerformance),
            ],
          ),
          // The line, where the pages are (between the two while swiping).
          AnimatedBuilder(
            animation: pages,
            builder: (BuildContext context, _) {
              final double at = pages.hasClients &&
                      pages.position.hasContentDimensions
                  ? (pages.page ?? tab.toDouble()).clamp(0.0, 1.0)
                  : tab.toDouble();
              return Align(
                alignment: AlignmentDirectional(at * 2 - 1, 0),
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      color: c.onPageAccent,
                      borderRadius: DsRadius.brPill,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Keeps a swiped-away page (and its scroll place) alive.
class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});
  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin<_KeepAlive> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

/// The home page while the records load, in the shape it will have: the
/// home card, the status rows, the last entries.
class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    const double gap = DsSpacing.gridGap;
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(height: 260, child: DsSkeletonCard(lines: 3)),
        SizedBox(height: gap),
        SizedBox(height: 150, child: DsSkeletonCard(lines: 3)),
        SizedBox(height: gap),
        GlassCard(hoverable: false, child: DsSkeletonList(count: 4)),
      ],
    );
  }
}

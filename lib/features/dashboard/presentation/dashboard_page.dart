import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/sadaqah/presentation/sadaqah_promo_card.dart';
import 'package:smartbudget/features/transactions/domain/entry_date.dart';
import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/design_system/brand/dgotix_brand_lockup.dart';
import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/core/l10n/month_names.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/monthly_bars_chart.dart';
import 'package:smartbudget/design_system/icons/sb_icons.dart';
import 'package:smartbudget/design_system/components/ds_section_header.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/motion/ds_counting_text.dart';
import 'package:smartbudget/design_system/components/kpi_card.dart';
import 'package:smartbudget/design_system/components/kpi_grid.dart';
import 'package:smartbudget/design_system/tokens/ds_breakpoints.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/design_system/tokens/ds_typography.dart';
import 'package:smartbudget/features/analytics/domain/kpi_math.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/backup/presentation/backup_reminder_card.dart';
import 'package:smartbudget/features/dashboard/application/dashboard_controller.dart';
import 'package:smartbudget/features/dashboard/presentation/dashboard_cards.dart';
import 'package:smartbudget/features/dashboard/presentation/dgotix_insights_section.dart';
import 'package:smartbudget/features/dashboard/presentation/income_expense_card.dart';
import 'package:smartbudget/features/dashboard/presentation/global_markets_section.dart';
import 'package:smartbudget/features/onboarding/presentation/welcome_card.dart';
import 'package:smartbudget/features/recurring/domain/recurrence_engine.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/install/presentation/install_widgets.dart';
import 'package:smartbudget/features/metals/presentation/metals_home_card.dart';
import 'package:smartbudget/features/crypto_wallet/presentation/crypto_home_card.dart';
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
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/analytics/presentation/alert_presentation.dart';
import 'package:smartbudget/features/budget/application/budget_controller.dart';
import 'package:smartbudget/features/notifications/application/notifications_controller.dart';
import 'package:smartbudget/features/notifications/domain/notification_feed.dart';
import 'package:smartbudget/features/dashboard/application/focus_hidden.dart';
import 'package:smartbudget/features/wallets/application/wallets_controller.dart';
import 'package:smartbudget/features/wallets/domain/wallet.dart';

/// Live dashboard: KPIs and breakdowns computed from the user's transactions
/// via [FinanceCalculator] (the SmartBudget rules). With no data, tiles show a
/// neutral empty state ("—") — never a fabricated number.
class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    // A real name only (typed at sign-up or from Google): never the part of
    // the email before "@", which reads like a username. No name: the
    // greeting stands alone.
    final String? name =
        ref.watch(authControllerProvider).user?.displayName;
    final DashboardScope scope = ref.watch(dashboardScopeProvider);
    final FinanceSummary summary = ref.watch(scopedSummaryProvider);
    final bool hasData = summary.count > 0;
    // Nothing on the device yet but it is on its way (the device's copy being
    // read, or a new device waiting for the cloud copy): the figures and
    // panels show their skeletons instead of empty states.
    final bool waiting = awaitingData(ref.watch(transactionsProvider),
        cloudPending: ref.watch(firstCloudCopyPendingProvider));

    // Period-over-period comparison (previous month, or previous year).
    final FinanceSummary prev = ref.watch(scopedPreviousSummaryProvider);
    final bool hasPrev = prev.count > 0;
    final KpiChange incomeChange = KpiChange.of(
        current: summary.income.minorUnits,
        previous: prev.income.minorUnits,
        hasPrevious: hasPrev);
    final KpiChange expenseChange = KpiChange.of(
        current: summary.expense.minorUnits,
        previous: prev.expense.minorUnits,
        hasPrevious: hasPrev);
    final KpiChange netChange = KpiChange.of(
        current: summary.net.minorUnits,
        previous: prev.net.minorUnits,
        hasPrevious: hasPrev);
    final String? vsPrev = hasPrev
        ? (scope == DashboardScope.month ? l.vsPreviousMonth : l.vsPreviousYear)
        : null;

    // Nothing recorded yet (and nothing on its way): only what helps to
    // start, not a page of empty charts.
    final bool nothingYet = !waiting &&
        (ref.watch(transactionsProvider).valueOrNull?.isEmpty ?? false);

    // "Welcome to SmartBudget" until something is recorded; then a greeting
    // for the time of day, which changes through the day instead of the same
    // "welcome back" every time.
    final String hello =
        nothingYet ? l.welcomeFirst : greetingFor(l, AppClock.now());

    // KPI cards: income and expenses side by side first, then what's left
    // (net) and the savings rate under them (two pairs on a phone).
    final List<Widget> kpis = <Widget>[
      KpiCard(
        label: l.kpiTotalIncome,
        value: hasData ? MoneyFormatter.format(summary.income) : null,
        count: hasData ? DsCount.money(summary.income) : null,
        icon: Icons.south_west_outlined,
        accent: c.income,
        delta: hasData
            ? _pctDelta(context, incomeChange, positiveWhenUp: true)
            : null,
        caption: hasData ? vsPrev : null,
        loading: waiting,
      ),
      KpiCard(
        label: l.kpiTotalExpenses,
        value: hasData ? MoneyFormatter.format(summary.expense) : null,
        count: hasData ? DsCount.money(summary.expense) : null,
        icon: Icons.north_east_outlined,
        accent: c.expense,
        delta: hasData
            ? _pctDelta(context, expenseChange, positiveWhenUp: false)
            : null,
        caption: hasData ? vsPrev : null,
        loading: waiting,
      ),
      KpiCard(
        label: l.kpiNetProfit,
        value: hasData ? MoneyFormatter.format(summary.net) : null,
        count: hasData ? DsCount.money(summary.net) : null,
        iconChild: const Icon(SbIcons.moneyBox),
        delta: hasData
            ? _pctDelta(context, netChange, positiveWhenUp: true)
            : null,
        caption: hasData ? vsPrev : null,
        loading: waiting,
      ),
      KpiCard(
        label: l.kpiSavingsRate,
        value: hasData ? MoneyFormatter.percent(summary.savingsRate) : null,
        count: hasData ? DsCount.percent(summary.savingsRate) : null,
        iconChild: const Icon(SbIcons.moneyBox),
        delta: hasData
            ? _pointsDelta(
                context, summary.savingsRate, prev.savingsRate, hasPrev)
            : null,
        caption: hasData ? vsPrev : null,
        loading: waiting,
      ),
    ];

    const double gap = DsSpacing.gridGap;
    final Widget page = SingleChildScrollView(
      // Room under the last card for the floating add button.
      padding: const EdgeInsets.fromLTRB(DsSpacing.pageGutter,
          DsSpacing.pageGutter, DsSpacing.pageGutter, 96),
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
          const SizedBox(height: DsSpacing.xl),
          const WelcomeCard(),
          const SadaqahHomeCard(),
          const BackupReminderCard(),
          const InstallBanner(),

          if (waiting) ...<Widget>[
            const PageSkeleton(child: _LoadingPanels()),
          ] else if (!nothingYet) ...<Widget>[
            // ① Where you stand: the balance, the month's four figures and
            //    the two buttons that matter most.
            SmartGuideTarget(
              anchor: GuideAnchor.dashboardKpis,
              child: _OverviewCard(scope: scope, summary: summary),
            ),
            const SizedBox(height: gap),
            // A subscription charge waiting for "was it charged?" (only then).
            const SubscriptionDueBanner(),
            // ② Smart Focus: the one financial event that matters now, from
            //    the same alerts as the bell; nothing at all when there is
            //    none.
            const _SmartFocus(),
            // ③ The month in four small figures.
            const _SnapshotGrid(),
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
            const _Shortcuts(),
            const SizedBox(height: gap),
            // ⑥ Everything the dashboard showed before, folded: comparisons,
            //    breakdowns, charts, plans, metals, crypto and markets. Built
            //    only once opened, so nothing there loads or fetches before.
            _MoreDetails(kpis: kpis, scope: scope),
          ],
        ],
      ),
    );
    return Stack(
      children: <Widget>[
        Positioned.fill(child: page),
        // Quick entry, always at hand.
        PositionedDirectional(
          end: DsSpacing.lg,
          bottom: DsSpacing.lg,
          child: FloatingActionButton(
            heroTag: 'dashboard-quick-entry',
            elevation: 2,
            shape: const CircleBorder(),
            tooltip: l.quickTitle,
            backgroundColor: c.brand,
            foregroundColor: c.onBrand,
            onPressed: () => QuickEntrySheet.show(context),
            child: const Icon(Icons.add_rounded, size: 30),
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

/// ① The overview: the real balance when the user keeps one (a wallet of
/// their own, or an opening balance), otherwise the period's net under its
/// own name — never a running total that only looks like a balance. Below
/// it income, expenses, budget left and savings rate, then add buttons.
class _OverviewCard extends ConsumerWidget {
  const _OverviewCard({required this.scope, required this.summary});
  final DashboardScope scope;
  final FinanceSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final String currency = ref.watch(baseCurrencyProvider);
    // The eye on the card (the app's privacy mode) hides every figure here.
    final bool masked = MoneyPrivacy.maybeOf(context)?.masked ?? false;
    String money(Money m) => masked ? MoneyPrivacy.mask : MoneyFormatter.format(m);

    final List<Wallet> wallets = ref.watch(walletsProvider);
    final bool keepsBalance = ref.watch(hasWalletsProvider) ||
        wallets.any((Wallet w) => w.opening.minorUnits != 0);
    final String headLabel = keepsBalance ? l.dashBalance : l.dashNetMonth;
    final Money head = keepsBalance
        ? Money(ref.watch(walletTotalProvider).total, currency)
        : summary.net;

    // Budget left: planned minus spent, counting only the categories that
    // have a budget (as on the budget page).
    final Map<String, Money> planned = ref.watch(monthPlannedByCategoryProvider);
    int plannedMinor = 0;
    final Set<String> budgeted = <String>{};
    for (final MapEntry<String, Money> e in planned.entries) {
      if (e.value.currencyCode != currency) continue;
      plannedMinor += e.value.minorUnits;
      budgeted.add(e.key);
    }
    int spent = 0;
    for (final CategoryTotal ct
        in ref.watch(monthExpenseCategoryTotalsProvider)) {
      if (budgeted.contains(ct.category)) spent += ct.amount.minorUnits;
    }
    final Money? budgetLeft =
        plannedMinor > 0 ? Money(plannedMinor - spent, currency) : null;

    Widget mini(String label, String value, {Color? color, String? route}) {
      final Widget box = Container(
        padding: const EdgeInsets.symmetric(
            horizontal: DsSpacing.md, vertical: DsSpacing.sm),
        decoration: BoxDecoration(
          color: c.surfaceMuted,
          borderRadius: DsRadius.brMd,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.labelSmall?.copyWith(color: c.textMuted)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(ltr(value),
                  style: DsTypography.mono(t.titleSmall ?? const TextStyle())
                      .copyWith(color: color, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );
      if (route == null) return box;
      return InkWell(
          borderRadius: DsRadius.brMd,
          onTap: () => context.go(route),
          child: box);
    }

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.account_balance_wallet_outlined,
                  size: 18, color: c.brand),
              const SizedBox(width: DsSpacing.sm),
              Expanded(
                child: Text(headLabel,
                    style: t.bodyMedium?.copyWith(color: c.textMuted)),
              ),
              PrivacyEyeButton.of(context),
            ],
          ),
          const SizedBox(height: DsSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: masked
                ? Text(MoneyPrivacy.mask,
                    style: DsTypography.mono(
                            t.headlineMedium ?? const TextStyle())
                        .copyWith(fontWeight: FontWeight.w800))
                : DsCountingText(
              count: DsCount.money(head),
              text: MoneyFormatter.format(head),
              style: DsTypography.mono(t.headlineMedium ?? const TextStyle())
                  .copyWith(
                      fontWeight: FontWeight.w800,
                      color: head.minorUnits < 0 ? c.expense : null),
            ),
          ),
          if (!keepsBalance)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                    foregroundColor: c.brand,
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact),
                onPressed: () => context.go('/wallets'),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: Text(l.dashAddBalance),
              ),
            ),
          const SizedBox(height: DsSpacing.md),
          Row(
            children: <Widget>[
              Expanded(
                  child: mini(l.kpiTotalIncome, money(summary.income),
                      color: c.income, route: '/income')),
              const SizedBox(width: DsSpacing.sm),
              Expanded(
                  child: mini(l.kpiTotalExpenses, money(summary.expense),
                      color: c.expense, route: '/expenses')),
            ],
          ),
          const SizedBox(height: DsSpacing.sm),
          Row(
            children: <Widget>[
              Expanded(
                  child: mini(
                      l.dashBudgetLeft,
                      budgetLeft == null ? '—' : money(budgetLeft),
                      color: (budgetLeft?.minorUnits ?? 0) < 0
                          ? c.expense
                          : null,
                      route: '/budget')),
              const SizedBox(width: DsSpacing.sm),
              Expanded(
                  child: mini(l.kpiSavingsRate,
                      MoneyFormatter.percent(summary.savingsRate))),
            ],
          ),
          const SizedBox(height: DsSpacing.md),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: DsButton(
                    // Short ("+ Expense"): one line in every language.
                    label: l.txnTypeExpense,
                    icon: Icons.add_rounded,
                    expand: true,
                    onPressed: () => TransactionEditorSheet.show(context,
                        type: TransactionType.expense,
                        initialDate: _entryDate(ref, scope)),
                  ),
                ),
                const SizedBox(width: DsSpacing.sm),
                Expanded(
                  child: DsButton(
                    label: l.txnTypeIncome,
                    icon: Icons.add_rounded,
                    variant: DsButtonVariant.secondary,
                    expand: true,
                    onPressed: () => TransactionEditorSheet.show(context,
                        type: TransactionType.income,
                        initialDate: _entryDate(ref, scope)),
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
      child: Material(
        color: v.color.withValues(alpha: 0.10),
        shape: RoundedRectangleBorder(
          borderRadius: DsRadius.brLg,
          side: BorderSide(color: v.color.withValues(alpha: 0.35)),
        ),
        child: InkWell(
          borderRadius: DsRadius.brLg,
          onTap: () => context.go(v.route),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
                DsSpacing.md, DsSpacing.md, DsSpacing.xs, DsSpacing.md),
            child: Row(
              children: <Widget>[
                Icon(v.icon, color: v.color, size: 26),
                const SizedBox(width: DsSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(v.title,
                          style: t.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700)),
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
                      color: v.color,
                      borderRadius: DsRadius.brPill,
                    ),
                    child: Text(ltr('+${feed.length - 1}'),
                        style: t.labelSmall?.copyWith(
                            color: Colors.white, fontWeight: FontWeight.w700)),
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

/// ③ The month in four small figures: what can be spent today, the health
/// score, goals and what is due soon. Two by two on a phone, one row of
/// four on a wide screen.
class _SnapshotGrid extends StatelessWidget {
  const _SnapshotGrid();

  @override
  Widget build(BuildContext context) {
    const double gap = DsSpacing.gridGap;
    const List<Widget> cards = <Widget>[
      BudgetPulseCard(),
      HealthPulseCard(),
      GoalsPulseCard(),
      UpcomingPulseCard(),
    ];
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints cons) {
        if (cons.maxWidth >= 900) {
          return const _EqualRow(height: 150, children: cards);
        }
        return Column(
          children: <Widget>[
            _EqualRow(
                height: 160, minRowWidth: 0, children: cards.sublist(0, 2)),
            const SizedBox(height: gap),
            _EqualRow(
                height: 160, minRowWidth: 0, children: cards.sublist(2, 4)),
          ],
        );
      },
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
      (Icons.calendar_month_outlined, l.navMonthlyBudget, '/budget'),
      (Icons.flag_outlined, l.navGoals, '/goals'),
      (Icons.insights_outlined, l.navReports, '/reports'),
      (Icons.auto_awesome_outlined, l.navAiAssistant, '/assistant'),
    ];
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DsSectionHeader(
              title: l.dashShortcuts, icon: Icons.bolt_rounded),
          const SizedBox(height: DsSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              for (final (IconData icon, String label, String route) in items)
                Expanded(
                  child: InkWell(
                    borderRadius: DsRadius.brMd,
                    onTap: () => context.go(route),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        children: <Widget>[
                          Container(
                            width: 48,
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: c.brand.withValues(alpha: 0.12),
                              borderRadius: DsRadius.brMd,
                            ),
                            child: Icon(icon, color: c.brand, size: 24),
                          ),
                          const SizedBox(height: 6),
                          Text(label,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: t.labelSmall
                                  ?.copyWith(fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// ⑥ The rest of what the dashboard used to show, folded until asked for:
/// month-over-month figures, where the money came from and went, the
/// 12-month chart, alerts, plans (goals, debts, zakat), metals, crypto,
/// insights and live markets. Nothing is removed; it is simply not built
/// (nor fetched) until opened.
class _MoreDetails extends StatefulWidget {
  const _MoreDetails({required this.kpis, required this.scope});
  final List<Widget> kpis;
  final DashboardScope scope;

  @override
  State<_MoreDetails> createState() => _MoreDetailsState();
}

class _MoreDetailsState extends State<_MoreDetails> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    const double gap = DsSpacing.gridGap;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Center(
          child: TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: c.brand),
            onPressed: () => setState(() => _open = !_open),
            icon: Icon(_open
                ? Icons.keyboard_arrow_up_rounded
                : Icons.keyboard_arrow_down_rounded),
            label: Text(_open ? l.dashLess : l.dashMore),
          ),
        ),
        if (_open) ...<Widget>[
          const SizedBox(height: DsSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _ScopeToggle(scope: widget.scope),
          ),
          const SizedBox(height: DsSpacing.md),
          KpiGrid(children: widget.kpis),
          const SizedBox(height: gap),
          const IncomeExpenseCard(),
          const SizedBox(height: gap),
          const _PanelRow(
            height: 380,
            main: _MonthlyComparisonCard(),
            side: AlertsPanel(),
            sideNarrowHeight: 300,
          ),
          const SizedBox(height: gap),
          const SizedBox(height: 300, child: PlansCard()),
          const SizedBox(height: gap),
          const MetalsHomeCard(),
          const CryptoHomeCard(),
          const DgotixInsightsSection(),
          const SizedBox(height: gap),
          const GlobalMarketsSection(),
        ],
      ],
    );
  }
}

/// Compact month/year period switcher for the dashboard overview.
/// ②–④ while the data is on its way: each panel row at its real height,
/// with skeleton cards.
class _LoadingPanels extends StatelessWidget {
  const _LoadingPanels();

  @override
  Widget build(BuildContext context) {
    const double gap = DsSpacing.gridGap;
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _EqualRow(
          height: 150,
          children: <Widget>[
            DsSkeletonCard(lines: 2),
            DsSkeletonCard(lines: 2),
            DsSkeletonCard(lines: 2),
          ],
        ),
        SizedBox(height: gap),
        _EqualRow(
          height: 360,
          narrowHeight: 420,
          minRowWidth: 880,
          children: <Widget>[
            DsSkeletonChart(height: 360, bars: 6),
            DsSkeletonChart(height: 360, bars: 6),
          ],
        ),
        SizedBox(height: gap),
        _PanelRow(
          height: 380,
          main: DsSkeletonChart(height: 380, bars: 12),
          side: DsSkeletonCard(lines: 4),
          sideNarrowHeight: 300,
        ),
        SizedBox(height: gap),
        _PanelRow(
          height: 392,
          main: GlassCard(hoverable: false, child: DsSkeletonList(count: 5)),
          side: DsSkeletonCard(lines: 4, progress: true),
          sideNarrowHeight: 300,
        ),
        SizedBox(height: gap),
      ],
    );
  }
}

class _ScopeToggle extends ConsumerWidget {
  const _ScopeToggle({required this.scope});
  final DashboardScope scope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;

    Widget seg(String label, DashboardScope value) {
      final bool sel = scope == value;
      return GestureDetector(
        onTap: () =>
            ref.read(dashboardScopeProvider.notifier).state = value,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(
              horizontal: DsSpacing.md, vertical: 6),
          decoration: BoxDecoration(
            color: sel ? c.brand : Colors.transparent,
            borderRadius: DsRadius.brPill,
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: sel ? c.onBrand : c.textMuted,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: DsRadius.brPill,
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          seg(l.scopeMonth, DashboardScope.month),
          seg(l.scopeYear, DashboardScope.year),
        ],
      ),
    );
  }
}

/// Formats a [KpiChange] as a semantic delta pill for a KPI card. Color comes
/// from the metric's meaning (positiveWhenUp), not the arrow.
KpiDelta _pctDelta(BuildContext context, KpiChange ch,
    {required bool positiveWhenUp}) {
  if (!ch.comparable) {
    return KpiDelta.noComparison(AppLocalizations.of(context).noComparison);
  }
  return KpiDelta(
    label: _signedPct(ch.percentage! * 100),
    trend: _trendOf(ch.direction),
    tone: _toneOf(ch.sentiment(positiveWhenUp: positiveWhenUp)),
  );
}

/// Savings-rate style delta: the change is in percentage POINTS (up is good).
KpiDelta _pointsDelta(
    BuildContext context, double current, double previous, bool hasPrev) {
  if (!hasPrev) {
    return KpiDelta.noComparison(AppLocalizations.of(context).noComparison);
  }
  final double pts = (current - previous) * 100;
  return KpiDelta(
    label: _signedPct(pts),
    trend: pts > 0 ? KpiTrend.up : (pts < 0 ? KpiTrend.down : KpiTrend.flat),
    tone: pts > 0 ? KpiTone.good : (pts < 0 ? KpiTone.bad : KpiTone.neutral),
  );
}

String _signedPct(double v) {
  final String sign = v > 0 ? '+' : (v < 0 ? '−' : '');
  return '$sign${v.abs().toStringAsFixed(1)}%';
}

KpiTrend _trendOf(KpiDirection d) => switch (d) {
      KpiDirection.up => KpiTrend.up,
      KpiDirection.down => KpiTrend.down,
      KpiDirection.flat => KpiTrend.flat,
    };

KpiTone _toneOf(KpiSentiment s) => switch (s) {
      KpiSentiment.good => KpiTone.good,
      KpiSentiment.bad => KpiTone.bad,
      KpiSentiment.neutral => KpiTone.neutral,
    };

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
              // Black Gold keeps the original colored logo (see the lockup).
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
class _MonthlyComparisonCard extends ConsumerWidget {
  const _MonthlyComparisonCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final List<MonthPoint> points = ref.watch(monthlyTrendProvider);
    final bool hasData = points.any((MonthPoint p) =>
        p.income.minorUnits > 0 || p.expense.minorUnits > 0);

    final AppLang lang = appLangOf(context);
    final Widget legend = Wrap(
      spacing: DsSpacing.lg,
      runSpacing: DsSpacing.xs,
      children: <Widget>[
        _LegendDot(color: c.income, label: l.legendIncome),
        _LegendDot(color: c.expense, label: l.legendExpenses),
        _LegendDot(color: c.brand, label: l.legendNet),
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
                      net: c.brand,
                      axis: c.textFaint,
                      grid: c.border,
                      height: cons.maxHeight,
                      monthLabels: MonthNames.short(lang: lang),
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

/// A row of equal cards at a fixed height (wide screens); stacked below
/// [minRowWidth], each card [narrowHeight] tall (default: [height]).
class _EqualRow extends StatelessWidget {
  const _EqualRow({
    required this.children,
    required this.height,
    this.narrowHeight,
    this.minRowWidth = 700,
  });
  final List<Widget> children;
  final double height;
  final double? narrowHeight;
  final double minRowWidth;

  @override
  Widget build(BuildContext context) {
    const double gap = DsSpacing.gridGap;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints cons) {
        if (cons.maxWidth < minRowWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < children.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: gap),
                SizedBox(height: narrowHeight ?? height, child: children[i]),
              ],
            ],
          );
        }
        return SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < children.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: gap),
                Expanded(child: children[i]),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// The dashboard's analysis row: a main panel (8/12) beside a companion
/// (4/12) at one shared height on wide screens; stacked full-width below.
class _PanelRow extends StatelessWidget {
  const _PanelRow({
    required this.main,
    required this.side,
    required this.height,
    this.sideNarrowHeight,
  });

  final Widget main;
  final Widget side;
  final double height;
  final double? sideNarrowHeight;

  @override
  Widget build(BuildContext context) {
    const double gap = DsSpacing.gridGap;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints cons) {
        if (cons.maxWidth >= 1000) {
          return SizedBox(
            height: height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(flex: 8, child: main),
                const SizedBox(width: gap),
                Expanded(flex: 4, child: side),
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(height: height, child: main),
            const SizedBox(height: gap),
            SizedBox(height: sideNarrowHeight ?? height, child: side),
          ],
        );
      },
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

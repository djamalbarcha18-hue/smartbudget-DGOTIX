import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/design_system/icons/sb_icons.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/kpi_card.dart';
import 'package:smartbudget/design_system/components/centimes_hint.dart';
import 'package:smartbudget/design_system/components/money_privacy.dart';
import 'package:smartbudget/design_system/motion/ds_counting_text.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/design_system/tokens/ds_typography.dart';
import 'package:smartbudget/features/budget/application/budget_month_view.dart';
import 'package:smartbudget/features/budget/domain/daily_allowance.dart';
import 'package:smartbudget/features/dashboard/application/dashboard_controller.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/dashboard/application/focus_hidden.dart';
import 'package:smartbudget/features/dashboard/application/home_card_prefs.dart';
import 'package:smartbudget/features/dashboard/presentation/home_card_palette.dart';
import 'package:smartbudget/features/dashboard/presentation/home_card_sheet.dart';
import 'package:smartbudget/features/notifications/application/notifications_controller.dart';
import 'package:smartbudget/features/notifications/domain/notification_feed.dart';
import 'package:smartbudget/features/budget/domain/safe_to_spend.dart';
import 'package:smartbudget/features/goals/application/goals_controller.dart';
import 'package:smartbudget/features/dashboard/presentation/home_income_line.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/features/recurring/application/recurring_controller.dart';
import 'package:smartbudget/features/recurring/domain/recurring_rule.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/wallets/application/wallets_controller.dart';
import 'package:smartbudget/features/wallets/domain/wallet.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Where the month's spending stands against the budget and the calendar.
enum MonthPace { under, onPace, slightlyFast, fast, over }

/// The pace of a month: the share of the budget spent, the share of the
/// month gone, and how far spending is from where the plan would be today
/// ([gap], minor units; positive = ahead of the plan). Within 5 points of the
/// calendar is on pace; 5 to 15 points ahead is a little fast; more is fast.
class PaceReading {
  const PaceReading(this.pace, this.spentShare, this.dayShare, this.gap);
  final MonthPace pace;
  final double spentShare;
  final double dayShare;
  final int gap;

  static PaceReading of(int spent, int planned, double dayShare) {
    final double share = spent / planned;
    final int gap = (spent - planned * dayShare).round();
    final double lead = share - dayShare;
    final MonthPace pace = spent > planned
        ? MonthPace.over
        : lead > 0.15
            ? MonthPace.fast
            : lead > 0.05
                ? MonthPace.slightlyFast
                : lead < -0.05
                    ? MonthPace.under
                    : MonthPace.onPace;
    return PaceReading(pace, share, dayShare, gap);
  }
}

/// The home page's one card: a dark card in the theme's own colour, like a
/// bank card. One big figure (what can be spent today; without a budget the
/// balance or the month's net), a thin pace line (spent against the days
/// gone), and income, expenses and the difference in one quiet row. Only
/// figures the app already works out; nothing new is stored or fetched.
class HomeMonthCard extends ConsumerWidget {
  const HomeMonthCard(
      {super.key, required this.scope, required this.summary, this.preview});
  final DashboardScope scope;
  final FinanceSummary summary;

  /// Choices to show instead of the saved ones (the customise sheet's
  /// live preview).
  final HomeCardPrefs? preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final String currency = ref.watch(baseCurrencyProvider);
    final bool masked = MoneyPrivacy.maybeOf(context)?.masked ?? false;
    String money(Money m) =>
        masked ? MoneyPrivacy.mask : MoneyFormatter.format(m);

    final HomeCardPrefs prefs = preview ?? ref.watch(homeCardPrefsProvider);

    // The card's colours: the app's own colour made deep, or the one the
    // user picked; lines and labels are lighter shades of the same colour.
    final HomeCardPalette p = HomeCardPalette.of(prefs.color, c.brand);
    final Color line = p.line;
    final Color soft = p.soft;
    final Color softer = p.softer;
    final Color green = p.good;
    const Color amber = HomeCardPalette.amber;
    const Color red = HomeCardPalette.red;
    // The ring and figures cards are the app's plain cards until a colour is
    // picked for them.
    final bool tinted = prefs.color != HomeCardColor.theme;
    final DsColors on = tinted ? p.colors : c;

    final DateTime now = AppClock.now();
    final int year = ref.watch(selectedYearProvider);
    final int month = ref.watch(selectedMonthProvider).clamp(1, 12);
    final bool monthly = scope == DashboardScope.month;
    final bool current = monthly && year == now.year && month == now.month;
    final bool past = monthly &&
        (year < now.year || (year == now.year && month < now.month));

    // The budget, as on the budget page: only the categories that have one.
    int planned = 0;
    final Set<String> budgeted = <String>{};
    for (final MapEntry<String, Money> e
        in ref.watch(budgetPlannedViewProvider).entries) {
      if (e.value.currencyCode != currency) continue;
      planned += e.value.minorUnits;
      budgeted.add(e.key);
    }
    final Map<String, Money> plannedBy = ref.watch(budgetPlannedViewProvider);
    int spent = 0;
    // Categories past their own budget, so the card never says "on pace"
    // without a word while an alert under it says a budget is exceeded.
    int categoriesOver = 0;
    for (final CategoryTotal ct in ref.watch(budgetActualViewProvider)) {
      if (!budgeted.contains(ct.category)) continue;
      spent += ct.amount.minorUnits;
      final Money? cap = plannedBy[ct.category];
      if (cap != null && ct.amount.minorUnits > cap.minorUnits) {
        categoriesOver++;
      }
    }
    final bool budget = monthly && planned > 0;

    final List<Wallet> wallets = ref.watch(walletsProvider);
    final bool keepsBalance = ref.watch(hasWalletsProvider) ||
        wallets.any((Wallet w) => w.opening.minorUnits != 0);

    // Safe to spend today (this month only): from the budget, or for
    // someone without one, from the income so far. Today's entries come off
    // today's share; bills still to come are set aside, fixed recurring
    // income still to come is counted.
    SafeToSpend? safe;
    int? todayExpense;
    if (current) {
      final DateTime day = DateTime(now.year, now.month, now.day);
      final List<Transaction> todays = <Transaction>[
        for (final Transaction x in ref.watch(monthTransactionsProvider))
          if (DateTime(x.date.year, x.date.month, x.date.day) == day) x,
      ];
      todayExpense =
          FinanceCalculator.summarize(todays, currency).expense.minorUnits;
      final List<RecurringRule> rules =
          ref.watch(recurringRulesProvider).valueOrNull ??
              const <RecurringRule>[];
      final int daysLeft = DailyAllowance.daysLeftInMonth(now);
      if (budget) {
        int spentToday = 0;
        for (final CategoryTotal ct in BudgetLines.totals(
            todays, currency, ref.watch(budgetRamadanIdsProvider))) {
          if (budgeted.contains(ct.category)) {
            spentToday += ct.amount.minorUnits;
          }
        }
        safe = SafeToSpend.of(
          source: SafeSource.budget,
          pool: planned - (spent - spentToday),
          spentToday: spentToday,
          daysLeft: daysLeft,
          billsAhead: SafeToSpend.recurringAhead(
              rules, TransactionType.expense, currency, now,
              include: budgeted.contains),
        );
      } else if (summary.income.minorUnits > 0) {
        final int spentToday =
            FinanceCalculator.summarize(todays, currency).expense.minorUnits;
        safe = SafeToSpend.of(
          source: SafeSource.income,
          pool: summary.income.minorUnits -
              (summary.expense.minorUnits - spentToday),
          spentToday: spentToday,
          daysLeft: daysLeft,
          billsAhead: SafeToSpend.recurringAhead(
              rules, TransactionType.expense, currency, now),
          incomeAhead: SafeToSpend.recurringAhead(
              rules, TransactionType.income, currency, now),
        );
      }
    }

    // The big figure: the user's choice, or the nearest that has a value
    // (no budget, no balance kept, not this month).
    final bool balanceOk = keepsBalance && (current || !monthly);
    HomeHead shown = prefs.head;
    if (shown == HomeHead.safeToday && safe == null) {
      shown = balanceOk ? HomeHead.balance : HomeHead.net;
    }
    if (shown == HomeHead.balance && !balanceOk) shown = HomeHead.net;
    if (shown == HomeHead.budgetLeft && !budget) shown = HomeHead.net;
    final String headLabel = switch (shown) {
      HomeHead.safeToday => l.budgetDailyTitle,
      HomeHead.balance => l.dashBalance,
      HomeHead.budgetLeft => l.dashBudgetLeft,
      HomeHead.net => l.dashNetMonth,
    };
    final Money head = switch (shown) {
      HomeHead.safeToday => Money(safe!.today, currency),
      HomeHead.balance => Money(ref.watch(walletTotalProvider).total, currency),
      HomeHead.budgetLeft => Money(planned - spent, currency),
      HomeHead.net => summary.net,
    };
    final bool headIsNet = shown == HomeHead.net;

    // The pace line.
    final int daysInMonth = DateTime(year, month + 1, 0).day;
    final double dayShare =
        current ? now.day / daysInMonth : (past ? 1 : 0);
    final PaceReading? pace =
        budget ? PaceReading.of(spent, planned, dayShare) : null;
    // On pace (or under) overall, but some category is past its budget:
    // say both, in amber.
    final bool mixed = pace != null &&
        categoriesOver > 0 &&
        (pace.pace == MonthPace.onPace || pace.pace == MonthPace.under);
    final Color paceColor = switch (pace?.pace) {
      MonthPace.over => red,
      MonthPace.fast || MonthPace.slightlyFast => amber,
      _ => mixed ? amber : green,
    };
    // The premium card says one thing: under or on plan reads green even
    // when a category is past its budget (the alerts tell that one).
    final Color calmColor = mixed ? green : paceColor;
    String pct(double v) => ltr('${(v * 100).round()}%');
    String gapMoney(int minor) => masked
        ? MoneyPrivacy.mask
        : ltr(MoneyFormatter.format(Money(minor.abs(), currency)));
    final String? paceMessage = pace == null
        ? null
        : switch (pace.pace) {
            MonthPace.over => l.budgetOverBy(gapMoney(spent - planned)),
            MonthPace.fast => l.dashPaceFastBy(gapMoney(pace.gap)),
            MonthPace.slightlyFast => l.dashPaceSlightBy(gapMoney(pace.gap)),
            MonthPace.under => l.dashPaceUnderBy(gapMoney(pace.gap)),
            MonthPace.onPace => l.dashPaceOn,
          };
    // Said once on the page: when the alert line under the card already
    // tells of a category over its budget, the card keeps its amber colour
    // but not the words.
    final Set<String> hidden = ref.watch(focusHiddenProvider) ?? const <String>{};
    final bool alertSaysIt = ref.watch(notificationsProvider).any(
        (FeedItem f) =>
            f.alert.kind == AlertKind.budgetOver && !hidden.contains(f.id));
    final String? paceNote = mixed && !alertSaysIt
        ? l.dashPaceCategoriesOver(categoriesOver)
        : null;

    final String whole =
        masked ? MoneyPrivacy.mask : MoneyFormatter.format(head);
    final TextStyle bigStyle =
        DsTypography.mono(t.displaySmall ?? const TextStyle()).copyWith(
            color: head.minorUnits < 0 ? red : Colors.white,
            fontWeight: FontWeight.w300,
            letterSpacing: -1);


    final Money diff = summary.net;

    // The line under the big figure: where it comes from and today.
    final String? safeLine = safe == null || shown != HomeHead.safeToday
        ? null
        : <String>[
            if (safe.source == SafeSource.budget)
              l.safeFromBudget
            else
              l.safeFromIncome,
            if (safe.spentToday > safe.perDay)
              l.safeOverToday(
                  money(Money(safe.spentToday - safe.perDay, currency)))
            else if (safe.spentToday > 0)
              l.safeSpentToday(money(Money(safe.spentToday, currency))),
            if (safe.incomeAhead > 0)
              l.safeIncomeAhead(money(Money(safe.incomeAhead, currency))),
            if (safe.billsAhead > 0)
              l.safeBillsAhead(money(Money(safe.billsAhead, currency))),
          ].join(' · ');
    final String? message = pace != null
        ? (paceNote == null ? paceMessage! : '${paceMessage!} · $paceNote')
        : (safe != null && safe.over > 0
            ? l.safeOverIncome(money(Money(safe.over, currency)))
            : null);
    void customise() => HomeCardSheet.show(context, scope, summary);

    // The small figures the user chose, in order, without one that is the
    // big figure, one a row under the card already shows, or one with no
    // value here (no budget, not this month...). Last month (or year) for
    // the change on the figures card.
    final List<Transaction> all =
        ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[];
    // Under the big figure: the month's extra income and days to payday.
    final String? incomeLine = homeIncomeLine(ref, l,
        scope: scope, currency: currency, masked: masked);
    final FinanceSummary? before = monthly
        ? FinanceCalculator.summarize(
            FinanceCalculator.forMonth(all, month == 1 ? year - 1 : year,
                month == 1 ? 12 : month - 1),
            currency)
        : null;
    double? change(int now, int then) =>
        then == 0 ? null : (now - then) / then.abs();
    final List<Goal> goals =
        ref.watch(goalsProvider).valueOrNull ?? const <Goal>[];
    int goalSaved = 0;
    int goalTarget = 0;
    for (final Goal g in goals) {
      if (g.target.currencyCode != currency) continue;
      goalSaved += g.saved.minorUnits;
      goalTarget += g.target.minorUnits;
    }
    final List<CategoryTotal> cats =
        ref.watch(monthExpenseCategoryTotalsProvider);
    CategoryTotal? top;
    for (final CategoryTotal ct in cats) {
      if (top == null || ct.amount.minorUnits > top.amount.minorUnits) {
        top = ct;
      }
    }
    final int daysGone = current ? now.day : (past ? daysInMonth : 0);
    String signed(Money m) => masked
        ? MoneyPrivacy.mask
        : '${m.minorUnits > 0 ? '+' : ''}${MoneyFormatter.format(m)}';
    final List<_Slot> slots = <_Slot>[];
    for (final HomeFigure f in prefs.figures.take(prefs.slots)) {
      if (f.sameAs(shown)) continue;
      if (f.row != null && !prefs.hiddenRows.contains(f.row)) continue;
      final _Slot? slot = switch (f) {
        HomeFigure.income => _Slot(
            l.kpiTotalIncome, money(summary.income), _Kind.income,
            icon: Icons.south_west_rounded,
            route: '/income',
            change: before == null
                ? null
                : change(summary.income.minorUnits, before.income.minorUnits)),
        HomeFigure.expense => _Slot(
            l.kpiTotalExpenses, money(summary.expense), _Kind.expense,
            icon: Icons.north_east_rounded,
            route: '/expenses',
            upIsGood: false,
            change: before == null
                ? null
                : change(
                    summary.expense.minorUnits, before.expense.minorUnits)),
        HomeFigure.net => _Slot(l.dashDifference, signed(diff),
            diff.minorUnits < 0 ? _Kind.expense : _Kind.plain,
            icon: Icons.account_balance_wallet_outlined,
            change: before == null
                ? null
                : change(diff.minorUnits, before.net.minorUnits)),
        HomeFigure.savingsRate => _Slot(l.kpiSavingsRate,
            MoneyFormatter.percent(summary.savingsRate), _Kind.plain,
            icon: SbIcons.moneyBox,
            points: true,
            // In points: 40% to 45% is +5, not +12.5%.
            change: before == null || before.income.minorUnits == 0
                ? null
                : summary.savingsRate - before.savingsRate),
        HomeFigure.spentToday => todayExpense == null
            ? null
            : _Slot(l.homeFigSpentToday, money(Money(todayExpense, currency)),
                _Kind.plain,
                icon: Icons.today_outlined, route: '/expenses'),
        HomeFigure.dailyAverage => daysGone == 0
            ? null
            : _Slot(
                l.homeFigDailyAverage,
                money(Money(summary.expense.minorUnits ~/ daysGone, currency)),
                _Kind.plain,
                icon: Icons.av_timer_rounded),
        HomeFigure.topCategory => top == null
            ? null
            : _Slot(Catalog.label(top.category, lang: appLangOf(context)),
                money(top.amount), _Kind.plain,
                icon: Icons.leaderboard_outlined, route: '/expenses'),
        HomeFigure.goals => goalTarget <= 0
            ? null
            : _Slot(l.sectionGoals,
                ltr('${(goalSaved / goalTarget * 100).round()}%'), _Kind.plain,
                icon: Icons.flag_outlined, route: '/goals'),
        HomeFigure.balance => !keepsBalance
            ? null
            : _Slot(
                l.dashBalance,
                money(Money(ref.watch(walletTotalProvider).total, currency)),
                _Kind.plain,
                icon: Icons.account_balance_outlined,
                route: '/wallets'),
        HomeFigure.budgetLeft => !budget
            ? null
            : _Slot(l.dashBudgetLeft, money(Money(planned - spent, currency)),
                planned - spent < 0 ? _Kind.expense : _Kind.plain,
                icon: Icons.account_balance_wallet_outlined,
                route: '/budget'),
      };
      if (slot != null) slots.add(slot);
    }

    // Ring and figures cards say one thing too, as the premium card does:
    // one status (categories past their budget are told by the alerts), and
    // where the big figure comes from shows on a tap.
    final String? status = pace != null
        ? paceMessage
        : (safe != null && safe.over > 0
            ? l.safeOverIncome(money(Money(safe.over, currency)))
            : null);
    final Color statusTone = switch (pace?.pace) {
      MonthPace.over => on.expense,
      MonthPace.fast || MonthPace.slightlyFast => on.warning,
      null => on.expense,
      _ => on.income,
    };
    final String details = <String>[
      if (safeLine != null) safeLine,
      if (incomeLine != null) incomeLine,
    ].join('\n');

    if (prefs.style == HomeCardStyle.ring) {
      final Widget card = _RingCard(
        headLabel: headLabel,
        head: whole,
        headNegative: head.minorUnits < 0,
        details: details,
        spentShare: pace?.spentShare ??
            (summary.income.minorUnits > 0
                ? summary.expense.minorUnits / summary.income.minorUnits
                : null),
        dayShare: monthly ? dayShare : null,
        tone: pace == null ? on.income : statusTone,
        spentLabel: pace != null
            ? l.dashPaceSpent(pct(pace.spentShare))
            : (summary.income.minorUnits > 0
                ? l.dashPaceSpent(pct(summary.expense.minorUnits /
                    summary.income.minorUnits))
                : null),
        monthLabel: monthly ? l.dashPaceMonth(pct(dayShare)) : null,
        message: status,
        messageColor: statusTone,
        setBudget: pace == null && monthly,
        slots: slots,
        onCustomise: customise,
      );
      return tinted ? p.wrap(context, card, clear: true) : card;
    }
    if (prefs.style == HomeCardStyle.tiles) {
      final Widget card = _TilesCard(
        headLabel: headIsNet ? null : headLabel,
        head: headIsNet ? null : whole,
        details: details,
        message: status,
        messageColor: statusTone,
        slots: slots,
        onCustomise: customise,
      );
      return tinted ? p.wrap(context, Padding(
              padding: const EdgeInsets.all(DsSpacing.lg), child: card)) : card;
    }

    return DecoratedBox(
      decoration: p.decoration(),
      child: DecoratedBox(
        decoration: p.light(),
        child: Material(
      type: MaterialType.transparency,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/budget'),
        onLongPress: customise,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  // The brand at the top, small, like a bank card's (the
                  // month is already in the top bar).
                  const Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: BrandMark(onDark: true),
                    ),
                  ),
                  PrivacyEyeButton.of(context, color: softer),
                  _CustomiseButton(color: softer, onTap: customise),
                ],
              ),
              const SizedBox(height: DsSpacing.sm),
              Text(headLabel, style: t.bodyMedium?.copyWith(color: soft)),
              const SizedBox(height: 2),
              // One big figure. Where it comes from (budget or income, extra
              // income, bills ahead...) shows on a tap, not as more lines.
              _FigureDetails(
                details: <String>[
                  if (safeLine != null) safeLine,
                  if (incomeLine != null) incomeLine,
                ].join('\n'),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  // Left to right like every other figure on the card: in an
                  // Arabic line the symbol would lose its space and change
                  // sides.
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: masked
                        ? Text(whole, style: bigStyle)
                        : DsCountingText(
                            count: DsCount.money(head),
                            text: whole,
                            style: bigStyle),
                  ),
                ),
              ),
              CentimesHint(head,
                  style: t.labelMedium?.copyWith(color: soft)),
              if (pace != null) ...<Widget>[
                const SizedBox(height: 6),
                // One status, in the colour of what it says. Categories
                // past their budget are told by the alerts, not here.
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _StatusPill(
                      text: paceMessage!, color: calmColor, style: t.bodySmall),
                ),
                const SizedBox(height: DsSpacing.md),
                _PaceLine(
                  spentShare: pace.spentShare.clamp(0.0, 1.0),
                  dayShare: dayShare,
                  color: calmColor,
                  track: line,
                  tick: softer,
                ),
                const SizedBox(height: 6),
                // What the line shows, quietly: spent share and month share.
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(l.dashPaceSpent(pct(pace.spentShare)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.labelSmall?.copyWith(color: softer)),
                    ),
                    Text(l.dashPaceMonth(pct(dayShare)),
                        maxLines: 1,
                        style: t.labelSmall?.copyWith(color: softer)),
                  ],
                ),
              ] else if (safe != null && safe.over > 0) ...<Widget>[
                Text(message!,
                    style: t.bodySmall?.copyWith(
                        color: red, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(l.dashSetBudget,
                    style: t.labelMedium?.copyWith(
                        color: soft,
                        decoration: TextDecoration.underline,
                        decorationColor: soft)),
              ] else if (monthly)
                Text(l.dashSetBudget,
                    style: t.labelMedium?.copyWith(
                        color: soft,
                        decoration: TextDecoration.underline,
                        decorationColor: soft)),
              const SizedBox(height: DsSpacing.md),
              Container(height: 0.6, color: line),
              const SizedBox(height: DsSpacing.sm),
              _SlotsRow(
                slots: slots,
                label: softer,
                income: green,
                expense: red,
                plain: soft,
                line: line,
                calm: true,
              ),
            ],
          ),
        ),
      ),
    ),
      ),
    );
  }
}

/// The premium card's status: a soft pill in the colour of what it says.
class _StatusPill extends StatelessWidget {
  const _StatusPill(
      {required this.text,
      required this.color,
      required this.style,
      this.maxLines = 2});
  final String text;
  final int maxLines;
  final Color color;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(text,
                maxLines: maxLines,
                style: style?.copyWith(
                    color: color, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

/// The big figure; a tap shows where it comes from, when there is more to
/// say (nothing happens otherwise).
class _FigureDetails extends StatelessWidget {
  const _FigureDetails({required this.details, required this.child});
  final String details;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (details.isEmpty) return child;
    return Tooltip(
      message: details,
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 4),
      child: child,
    );
  }
}

/// A thin line: how much of the budget is spent, and a mark for today.
class _PaceLine extends StatelessWidget {
  const _PaceLine({
    required this.spentShare,
    required this.dayShare,
    required this.color,
    required this.track,
    this.tick = Colors.white,
  });

  final double spentShare;
  final double dayShare;
  final Color color;
  final Color track;

  /// The mark of today on the line.
  final Color tick;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 14,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          final double w = box.maxWidth;
          return Stack(
            alignment: AlignmentDirectional.centerStart,
            children: <Widget>[
              Container(
                height: 6,
                decoration: BoxDecoration(
                    color: track, borderRadius: BorderRadius.circular(3)),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: spentShare),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (BuildContext context, double v, _) => Container(
                  width: w * v,
                  height: 6,
                  decoration: BoxDecoration(
                      color: color, borderRadius: BorderRadius.circular(3)),
                ),
              ),
              if (dayShare > 0 && dayShare < 1)
                PositionedDirectional(
                  start: (w * dayShare - 1).clamp(0.0, w - 2),
                  child: Container(
                    width: 2,
                    height: 12,
                    decoration: BoxDecoration(
                        color: tick,
                        borderRadius: BorderRadius.circular(1)),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// One key beside the rings: a coloured dot and its words.
class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text, required this.style});
  final Color color;
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(4)),
        ),
        const SizedBox(width: 6),
        Text(text, style: style),
      ],
    );
  }
}

/// DGOTIX · SmartBudget, small, at the top of the home card: the official
/// logo in its own colours (its dark letters lightened on a dark card), and
/// "SmartBudget" in the logo's blue.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, required this.onDark});
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SvgPicture.asset(
            BrandAssets.dgotixColored,
            height: 12,
            width: 12 * 708 / 189,
            colorMapper: onDark ? const _LightLetters() : null,
          ),
          Container(
            width: 0.8,
            height: 10,
            margin: const EdgeInsets.symmetric(horizontal: 7),
            color: BrandAssets.logoBlue.withValues(alpha: 0.5),
          ),
          Text('SmartBudget',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: BrandAssets.logoBlue,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3)),
        ],
      ),
    );
  }
}

/// The small pencil that opens the card's customise sheet.
class _CustomiseButton extends StatelessWidget {
  const _CustomiseButton({required this.color, required this.onTap});
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      visualDensity: VisualDensity.compact,
      tooltip: AppLocalizations.of(context).homeCustomize,
      icon: Icon(Icons.tune_rounded, size: 19, color: color),
      onPressed: onTap,
    );
  }
}

/// The ring style: a light card with two rings (spent share outside, month
/// share inside) around the big figure, then income, expenses and net.
class _RingCard extends StatelessWidget {
  const _RingCard({
    required this.headLabel,
    required this.head,
    required this.headNegative,
    required this.details,
    required this.spentShare,
    required this.dayShare,
    required this.tone,
    required this.spentLabel,
    required this.monthLabel,
    required this.message,
    required this.messageColor,
    required this.setBudget,
    required this.slots,
    required this.onCustomise,
  });

  final String headLabel;
  final String head;
  final bool headNegative;
  final String details;
  final double? spentShare;
  final double? dayShare;
  final Color tone;
  final String? spentLabel;
  final String? monthLabel;
  final String? message;
  final Color messageColor;
  final bool setBudget;
  final List<_Slot> slots;
  final VoidCallback onCustomise;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLocalizations l = AppLocalizations.of(context);
    return GlassCard(
      onTap: () => context.go('/budget'),
      child: GestureDetector(
        onLongPress: onCustomise,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: BrandMark(
                        onDark:
                            Theme.of(context).brightness == Brightness.dark),
                  ),
                ),
                PrivacyEyeButton.of(context),
                _CustomiseButton(color: c.textMuted, onTap: onCustomise),
              ],
            ),
            const SizedBox(height: DsSpacing.sm),
            Row(
              children: <Widget>[
                SizedBox(
                  width: 150,
                  height: 150,
                  child: CustomPaint(
                    painter: _RingsPainter(
                      outer: spentShare,
                      inner: dayShare,
                      outerColor: tone,
                      innerColor: c.brand,
                      track: c.surfaceMuted,
                    ),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(headLabel,
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                style: t.labelMedium
                                    ?.copyWith(color: c.textMuted)),
                            _FigureDetails(
                              details: details,
                              child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(ltr(head),
                                  style: DsTypography.mono(
                                          t.headlineMedium ?? const TextStyle())
                                      .copyWith(
                                          color: headNegative
                                              ? c.expense
                                              : c.textPrimary,
                                          fontWeight: FontWeight.w700)),
                            ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: DsSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (message != null) ...<Widget>[
                        _StatusPill(
                            text: message!,
                            color: messageColor,
                            style: t.bodySmall,
                            maxLines: 4),
                        const SizedBox(height: DsSpacing.md),
                      ],
                      // What the rings show, quietly.
                      if (spentLabel != null)
                        _Legend(
                            color: tone,
                            text: spentLabel!,
                            style: t.labelSmall
                                ?.copyWith(color: c.textMuted)),
                      if (monthLabel != null) ...<Widget>[
                        const SizedBox(height: 4),
                        _Legend(
                            color: c.brand,
                            text: monthLabel!,
                            style: t.labelSmall
                                ?.copyWith(color: c.textMuted)),
                      ],
                      if (message == null && setBudget) ...<Widget>[
                        const SizedBox(height: DsSpacing.sm),
                        Text(l.dashSetBudget,
                            style: t.labelMedium?.copyWith(
                                color: c.brand,
                                decoration: TextDecoration.underline,
                                decorationColor: c.brand)),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: DsSpacing.md),
            Divider(height: 1, color: c.border),
            const SizedBox(height: DsSpacing.sm),
            _SlotsRow(
              slots: slots,
              label: c.textMuted,
              income: c.income,
              expense: c.expense,
              plain: c.textMuted,
              line: c.border,
              calm: true,
            ),
          ],
        ),
      ),
    );
  }
}

/// Two arcs from the top: [outer] (spent share) and [inner] (month share).
class _RingsPainter extends CustomPainter {
  _RingsPainter({
    required this.outer,
    required this.inner,
    required this.outerColor,
    required this.innerColor,
    required this.track,
  });

  final double? outer;
  final double? inner;
  final Color outerColor;
  final Color innerColor;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const double outerW = 11;
    const double innerW = 5;
    final Offset c = size.center(Offset.zero);
    final double r1 = size.shortestSide / 2 - outerW / 2;
    final double r2 = r1 - outerW / 2 - 6 - innerW / 2;
    void ring(double r, double w, double? share, Color color) {
      final Paint base = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..color = track;
      canvas.drawCircle(c, r, base);
      if (share == null || share <= 0) return;
      final Paint arc = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..color = color;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), -1.5708,
          6.2832 * share.clamp(0.0, 1.0), false, arc);
    }

    ring(r1, outerW, outer, outerColor);
    if (inner != null) ring(r2, innerW, inner, innerColor);
  }

  @override
  bool shouldRepaint(_RingsPainter old) =>
      old.outer != outer ||
      old.inner != inner ||
      old.outerColor != outerColor ||
      old.track != track;
}

enum _Kind { income, expense, plain }

/// One small figure on the card.
class _Slot {
  const _Slot(this.label, this.value, this.kind,
      {this.icon,
      this.route,
      this.change,
      this.upIsGood = true,
      this.points = false});
  final String label;
  final String value;
  final _Kind kind;
  final IconData? icon;
  final String? route;

  /// Change from last month (figures card): a share (0.12 = +12%), or
  /// points for a rate.
  final double? change;
  final bool upIsGood;
  final bool points;
}

/// The small figures side by side, with thin lines between them.
class _SlotsRow extends StatelessWidget {
  const _SlotsRow({
    required this.slots,
    required this.label,
    required this.income,
    required this.expense,
    required this.plain,
    required this.line,
    this.calm = false,
  });

  /// Quieter figures (the premium card): smaller, no icons, so the big
  /// figure above stays the one that stands out.
  final bool calm;

  final List<_Slot> slots;
  final Color label;
  final Color income;
  final Color expense;
  final Color plain;
  final Color line;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    Widget cell(_Slot x) {
      final Color color = switch (x.kind) {
        _Kind.income => income,
        _Kind.expense => expense,
        _Kind.plain => plain,
      };
      final Widget w = Padding(
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
        child: Column(
          children: <Widget>[
            // The whole label, made smaller when the column is narrow.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (!calm && x.icon != null && x.kind != _Kind.plain) ...<Widget>[
                    Icon(x.icon, size: 15, color: color),
                    const SizedBox(width: 3),
                  ],
                  Text(x.label,
                      maxLines: 1,
                      style: (calm ? t.labelSmall : t.bodySmall)
                          ?.copyWith(color: label)),
                ],
              ),
            ),
            SizedBox(height: calm ? 4 : 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(ltr(x.value),
                  style: DsTypography.mono(
                          (calm ? t.titleSmall : t.titleMedium) ??
                              const TextStyle())
                      .copyWith(
                          color: color,
                          fontWeight:
                              calm ? FontWeight.w600 : FontWeight.w700)),
            ),
          ],
        ),
      );
      if (x.route == null) return w;
      return InkWell(onTap: () => context.go(x.route!), child: w);
    }

    if (slots.isEmpty) return const SizedBox.shrink();
    return Row(
      children: <Widget>[
        for (int i = 0; i < slots.length; i++) ...<Widget>[
          if (i > 0) Container(width: 0.6, height: 40, color: line),
          Expanded(child: cell(slots[i])),
        ],
      ],
    );
  }
}

/// The tiles style: the four figures of the month, each with its change from
/// last month (green when it is good news, red when not).
class _TilesCard extends StatelessWidget {
  const _TilesCard({
    required this.headLabel,
    required this.head,
    required this.details,
    required this.message,
    required this.messageColor,
    required this.slots,
    required this.onCustomise,
  });

  final String? headLabel;
  final String? head;
  final String details;
  final String? message;
  final Color messageColor;
  final List<_Slot> slots;
  final VoidCallback onCustomise;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLocalizations l = AppLocalizations.of(context);

    // The big figure and its line sit on the page, not on a card: on a dark
    // page with white cards (Emerald Night) they take the light tones.
    final bool darkPage = c.bgPage.computeLuminance() < 0.18;
    final bool lightCards = c.surface.computeLuminance() > 0.5;
    final Color tone = darkPage && lightCards
        ? (messageColor == c.income
            ? const Color(0xFF5DCAA5)
            : messageColor == c.warning
                ? HomeCardPalette.amber
                : HomeCardPalette.red)
        : messageColor;

    // Each figure is its own card, as the first home page had it: a big
    // figure, an icon chip and a border in the figure's colour (green for
    // income, red for expenses, blue for the rest). One eye, at the top.
    Widget tile(_Slot x) {
      final double? ch = x.change;
      final String chText = ch == null
          ? ''
          : x.points
              ? '${ch > 0 ? '+' : ''}${(ch * 100).toStringAsFixed(1)}'
              : '${ch > 0 ? '+' : ''}${(ch * 100).toStringAsFixed(1)}%';
      final KpiDelta? delta = ch == null
          ? null
          : KpiDelta(
              label: ltr(chText),
              trend: ch > 0
                  ? KpiTrend.up
                  : (ch < 0 ? KpiTrend.down : KpiTrend.flat),
              tone: ch == 0
                  ? KpiTone.neutral
                  : ((ch > 0) == x.upIsGood ? KpiTone.good : KpiTone.bad),
            );
      final Widget card = KpiCard(
        label: x.label,
        value: ltr(x.value),
        icon: x.icon,
        accent: switch (x.kind) {
          _Kind.income => c.income,
          _Kind.expense => c.expense,
          _Kind.plain => null,
        },
        delta: delta,
        caption: ch == null ? null : l.vsPreviousMonth,
        large: true,
        showEye: false,
      );
      if (x.route == null) return card;
      return GestureDetector(
          onTap: () => context.go(x.route!), child: card);
    }

    return GestureDetector(
        onLongPress: onCustomise,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: BrandMark(onDark: darkPage),
                  ),
                ),
                PrivacyEyeButton.of(context, color: c.onPageMuted),
                _CustomiseButton(color: c.onPageMuted, onTap: onCustomise),
              ],
            ),
            if (head != null) ...<Widget>[
              const SizedBox(height: DsSpacing.xs),
              InkWell(
                onTap: () => context.go('/budget'),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: <Widget>[
                    Text(headLabel!,
                        style: t.bodyMedium?.copyWith(color: c.onPageMuted)),
                    const SizedBox(width: DsSpacing.sm),
                    Flexible(
                      child: _FigureDetails(
                        details: details,
                        child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(ltr(head!),
                            style: DsTypography.mono(
                                    t.headlineSmall ?? const TextStyle())
                                .copyWith(
                                    color: c.onPage,
                                    fontWeight: FontWeight.w800)),
                      ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (message != null) ...<Widget>[
              const SizedBox(height: DsSpacing.sm),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: _StatusPill(
                    text: message!, color: tone, style: t.bodySmall),
              ),
            ],
            const SizedBox(height: DsSpacing.md),
            // Two by two; an odd last one keeps half the width.
            for (int i = 0; i < slots.length; i += 2) ...<Widget>[
              if (i > 0) const SizedBox(height: DsSpacing.sm),
              Row(
                children: <Widget>[
                  Expanded(child: tile(slots[i])),
                  const SizedBox(width: DsSpacing.sm),
                  Expanded(
                      child: i + 1 < slots.length
                          ? tile(slots[i + 1])
                          : const SizedBox.shrink()),
                ],
              ),
            ],
          ],
        ),
    );
  }
}


/// On a dark card: the logo's dark letters in white; its blue stays as is.
class _LightLetters extends ColorMapper {
  const _LightLetters();

  @override
  Color substitute(
          String? id, String elementName, String attributeName, Color color) =>
      color.computeLuminance() < 0.08 ? Colors.white : color;
}

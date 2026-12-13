import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/l10n/month_names.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/kpi_card.dart';
import 'package:smartbudget/design_system/components/money_privacy.dart';
import 'package:smartbudget/design_system/motion/ds_counting_text.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/design_system/tokens/ds_typography.dart';
import 'package:smartbudget/features/budget/application/budget_controller.dart';
import 'package:smartbudget/features/budget/domain/daily_allowance.dart';
import 'package:smartbudget/features/dashboard/application/dashboard_controller.dart';
import 'package:smartbudget/features/budget/domain/safe_to_spend.dart';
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
  const HomeMonthCard({super.key, required this.scope, required this.summary});
  final DashboardScope scope;
  final FinanceSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final String currency = ref.watch(baseCurrencyProvider);
    final bool masked = MoneyPrivacy.maybeOf(context)?.masked ?? false;
    String money(Money m) =>
        masked ? MoneyPrivacy.mask : MoneyFormatter.format(m);

    // The card's colours come from the theme's brand colour, made deep.
    final Color bg = Color.lerp(c.brand, Colors.black, 0.62)!;
    final Color line = Color.lerp(c.brand, Colors.black, 0.35)!;
    final Color soft = Color.lerp(c.brand, Colors.white, 0.62)!;
    final Color softer = Color.lerp(c.brand, Colors.white, 0.42)!;
    const Color green = Color(0xFF5DCAA5);
    const Color amber = Color(0xFFF2B35B);
    const Color red = Color(0xFFF09595);

    final DateTime now = AppClock.now();
    final int year = ref.watch(selectedYearProvider);
    final int month = ref.watch(selectedMonthProvider).clamp(1, 12);
    final bool monthly = scope == DashboardScope.month;
    final bool current = monthly && year == now.year && month == now.month;
    final bool past = monthly &&
        (year < now.year || (year == now.year && month < now.month));
    final String period = monthly
        ? '${MonthNames.full(lang: appLangOf(context))[month - 1]} $year'
        : '$year';

    // The budget, as on the budget page: only the categories that have one.
    int planned = 0;
    final Set<String> budgeted = <String>{};
    for (final MapEntry<String, Money> e
        in ref.watch(monthPlannedByCategoryProvider).entries) {
      if (e.value.currencyCode != currency) continue;
      planned += e.value.minorUnits;
      budgeted.add(e.key);
    }
    final Map<String, Money> plannedBy =
        ref.watch(monthPlannedByCategoryProvider);
    int spent = 0;
    // Categories past their own budget, so the card never says "on pace"
    // without a word while an alert under it says a budget is exceeded.
    int categoriesOver = 0;
    for (final CategoryTotal ct
        in ref.watch(monthExpenseCategoryTotalsProvider)) {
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
    if (current) {
      final DateTime day = DateTime(now.year, now.month, now.day);
      final List<Transaction> todays = <Transaction>[
        for (final Transaction x in ref.watch(monthTransactionsProvider))
          if (DateTime(x.date.year, x.date.month, x.date.day) == day) x,
      ];
      final List<RecurringRule> rules =
          ref.watch(recurringRulesProvider).valueOrNull ??
              const <RecurringRule>[];
      final int daysLeft = DailyAllowance.daysLeftInMonth(now);
      if (budget) {
        int spentToday = 0;
        for (final CategoryTotal ct in FinanceCalculator.categoryTotals(
            todays, TransactionType.expense, currency)) {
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

    // The big figure.
    final String headLabel;
    final Money head;
    final bool headIsNet;
    if (safe != null) {
      headLabel = l.budgetDailyTitle;
      head = Money(safe.today, currency);
      headIsNet = false;
    } else if (keepsBalance && (current || !monthly)) {
      headLabel = l.dashBalance;
      head = Money(ref.watch(walletTotalProvider).total, currency);
      headIsNet = false;
    } else {
      headLabel = l.dashNetMonth;
      head = summary.net;
      headIsNet = true;
    }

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
    String pct(double v) => ltr('${(v * 100).round()}%');
    String gapMoney(int minor) => masked
        ? MoneyPrivacy.mask
        : MoneyFormatter.format(Money(minor.abs(), currency));
    final String? paceMessage = pace == null
        ? null
        : switch (pace.pace) {
            MonthPace.over => l.budgetOverBy(gapMoney(spent - planned)),
            MonthPace.fast => l.dashPaceFastBy(gapMoney(pace.gap)),
            MonthPace.slightlyFast => l.dashPaceSlightBy(gapMoney(pace.gap)),
            MonthPace.under => l.dashPaceUnderBy(gapMoney(pace.gap)),
            MonthPace.onPace => l.dashPaceOn,
          };
    final String? paceNote =
        mixed ? l.dashPaceCategoriesOver(categoriesOver) : null;

    final String whole =
        masked ? MoneyPrivacy.mask : MoneyFormatter.format(head);
    final TextStyle bigStyle =
        DsTypography.mono(t.displaySmall ?? const TextStyle()).copyWith(
            color: head.minorUnits < 0 ? red : Colors.white,
            fontWeight: FontWeight.w300,
            letterSpacing: -1);

    Widget total(String label, String value, Color color,
        {IconData? icon, String? route}) {
      final Widget cell = Padding(
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
        child: Column(
          children: <Widget>[
            // The whole label, made smaller when the column is narrow.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(icon, size: 13, color: color),
                    const SizedBox(width: 3),
                  ],
                  Text(label,
                      maxLines: 1,
                      style: t.labelSmall?.copyWith(color: softer)),
                ],
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(ltr(value),
                  style: DsTypography.mono(t.titleSmall ?? const TextStyle())
                      .copyWith(color: color, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
      if (route == null) return cell;
      return InkWell(onTap: () => context.go(route), child: cell);
    }

    Widget divider() => Container(width: 0.6, height: 30, color: line);

    final Money diff = summary.net;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/budget'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(period,
                        style: t.labelMedium?.copyWith(
                            color: softer, fontWeight: FontWeight.w600)),
                  ),
                  PrivacyEyeButton.of(context, color: softer),
                ],
              ),
              const SizedBox(height: DsSpacing.sm),
              Text(headLabel, style: t.bodyMedium?.copyWith(color: soft)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: masked
                    ? Text(whole, style: bigStyle)
                    : DsCountingText(
                        count: DsCount.money(head),
                        text: whole,
                        style: bigStyle),
              ),
              if (safe != null) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                    <String>[
                      if (safe.source == SafeSource.budget)
                        l.safeFromBudget
                      else
                        l.safeFromIncome,
                      // Past today's share: by how much, since 0 alone
                      // does not say it.
                      if (safe.spentToday > safe.perDay)
                        l.safeOverToday(money(Money(
                            safe.spentToday - safe.perDay, currency)))
                      else if (safe.spentToday > 0)
                        l.safeSpentToday(
                            money(Money(safe.spentToday, currency))),
                      if (safe.incomeAhead > 0)
                        l.safeIncomeAhead(
                            money(Money(safe.incomeAhead, currency))),
                      if (safe.billsAhead > 0)
                        l.safeBillsAhead(
                            money(Money(safe.billsAhead, currency))),
                    ].join(' · '),
                    maxLines: 2,
                    style: t.labelSmall?.copyWith(color: softer)),
              ],
              const SizedBox(height: DsSpacing.md),
              if (pace != null) ...<Widget>[
                _PaceLine(
                  spentShare: pace.spentShare.clamp(0.0, 1.0),
                  dayShare: dayShare,
                  color: paceColor,
                  track: line,
                ),
                const SizedBox(height: DsSpacing.sm),
                // What the line shows, in words: spent share and month share.
                Row(
                  children: <Widget>[
                    _Legend(
                        mark: _LegendMark.dot,
                        color: paceColor,
                        text: l.dashPaceSpent(pct(pace.spentShare)),
                        style: t.labelSmall?.copyWith(color: soft)),
                    const SizedBox(width: DsSpacing.lg),
                    _Legend(
                        mark: _LegendMark.tick,
                        color: Colors.white,
                        text: l.dashPaceMonth(pct(dayShare)),
                        style: t.labelSmall?.copyWith(color: soft)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                    paceNote == null
                        ? paceMessage!
                        : '${paceMessage!} · $paceNote',
                    maxLines: 2,
                    style: t.bodySmall?.copyWith(
                        color: paceColor, fontWeight: FontWeight.w600)),
              ] else if (safe != null && safe.over > 0) ...<Widget>[
                Text(l.safeOverIncome(money(Money(safe.over, currency))),
                    style: t.bodySmall?.copyWith(
                        color: red, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(l.dashSetBudget,
                    style: t.labelSmall?.copyWith(
                        color: soft,
                        decoration: TextDecoration.underline,
                        decorationColor: soft)),
              ] else if (monthly)
                Text(l.dashSetBudget,
                    style: t.labelSmall?.copyWith(
                        color: soft,
                        decoration: TextDecoration.underline,
                        decorationColor: soft)),
              const SizedBox(height: DsSpacing.md),
              Container(height: 0.6, color: line),
              const SizedBox(height: DsSpacing.sm),
              Row(
                children: <Widget>[
                  Expanded(
                      child: total(
                          l.kpiTotalIncome, money(summary.income), green,
                          icon: Icons.south_west_rounded, route: '/income')),
                  divider(),
                  Expanded(
                      child: total(
                          l.kpiTotalExpenses, money(summary.expense), red,
                          icon: Icons.north_east_rounded, route: '/expenses')),
                  if (!headIsNet) ...<Widget>[
                    divider(),
                    Expanded(
                        child: total(
                            l.dashDifference,
                            masked
                                ? MoneyPrivacy.mask
                                : '${diff.minorUnits > 0 ? '+' : ''}'
                                    '${MoneyFormatter.format(diff)}',
                            diff.minorUnits < 0 ? red : Colors.white)),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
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
  });

  final double spentShare;
  final double dayShare;
  final Color color;
  final Color track;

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
                    width: 2.5,
                    height: 14,
                    decoration: BoxDecoration(
                        color: Colors.white,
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

enum _LegendMark { dot, tick }

/// One key under the pace line: a dot (spent) or a tick (today).
class _Legend extends StatelessWidget {
  const _Legend(
      {required this.mark,
      required this.color,
      required this.text,
      required this.style});
  final _LegendMark mark;
  final Color color;
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: mark == _LegendMark.dot ? 8 : 2.5,
          height: mark == _LegendMark.dot ? 8 : 12,
          decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(
                  mark == _LegendMark.dot ? 4 : 1)),
        ),
        const SizedBox(width: 6),
        Text(text, style: style),
      ],
    );
  }
}

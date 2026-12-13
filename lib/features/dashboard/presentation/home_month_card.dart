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
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/wallets/application/wallets_controller.dart';
import 'package:smartbudget/features/wallets/domain/wallet.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Where the month's spending stands against the budget and the calendar.
enum MonthPace { onPace, fast, over }

/// [spent] and [planned] in minor units; [dayShare] is how much of the month
/// has gone (1 for a past month). Spending a little ahead of the calendar
/// (5 points) is still on pace.
MonthPace monthPace(int spent, int planned, double dayShare) {
  if (spent > planned) return MonthPace.over;
  if (spent / planned > dayShare + 0.05) return MonthPace.fast;
  return MonthPace.onPace;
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
    int spent = 0;
    for (final CategoryTotal ct
        in ref.watch(monthExpenseCategoryTotalsProvider)) {
      if (budgeted.contains(ct.category)) spent += ct.amount.minorUnits;
    }
    final bool budget = monthly && planned > 0;

    final List<Wallet> wallets = ref.watch(walletsProvider);
    final bool keepsBalance = ref.watch(hasWalletsProvider) ||
        wallets.any((Wallet w) => w.opening.minorUnits != 0);

    // The big figure.
    final String headLabel;
    final Money head;
    final bool headIsNet;
    if (budget && current) {
      headLabel = l.budgetDailyTitle;
      head = DailyAllowance.perDay(
          Money(planned, currency), Money(spent, currency), now)!;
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
    final MonthPace? pace =
        budget ? monthPace(spent, planned, dayShare) : null;
    final Color paceColor = switch (pace) {
      MonthPace.over => red,
      MonthPace.fast => amber,
      _ => green,
    };
    final int spentPct = budget ? (spent / planned * 100).round() : 0;

    final String whole =
        masked ? MoneyPrivacy.mask : MoneyFormatter.format(head);
    final TextStyle bigStyle =
        DsTypography.mono(t.displaySmall ?? const TextStyle()).copyWith(
            color: head.minorUnits < 0 ? red : Colors.white,
            fontWeight: FontWeight.w300,
            letterSpacing: -1);

    Widget total(String label, String value, Color color, {String? route}) {
      final Widget cell = Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          children: <Widget>[
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.labelSmall?.copyWith(color: softer)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(ltr(value),
                  style: DsTypography.mono(t.titleSmall ?? const TextStyle())
                      .copyWith(color: color, fontWeight: FontWeight.w500)),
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
                        style: t.labelMedium
                            ?.copyWith(color: softer, letterSpacing: 1)),
                  ),
                  PrivacyEyeButton.of(context, color: softer),
                ],
              ),
              const SizedBox(height: DsSpacing.sm),
              Text(headLabel, style: t.bodySmall?.copyWith(color: soft)),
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
              const SizedBox(height: DsSpacing.md),
              if (budget) ...<Widget>[
                _PaceLine(
                  spentShare: (spent / planned).clamp(0.0, 1.0),
                  dayShare: dayShare,
                  color: paceColor,
                  track: line,
                ),
                const SizedBox(height: 6),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                          l.dashPaceLine('$spentPct%',
                              current ? now.day : daysInMonth, daysInMonth),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.labelSmall?.copyWith(color: softer)),
                    ),
                    Text(
                        switch (pace!) {
                          MonthPace.over => l.dashPaceOver,
                          MonthPace.fast => l.dashPaceFast,
                          MonthPace.onPace => l.dashPaceOn,
                        },
                        style: t.labelSmall?.copyWith(
                            color: paceColor, fontWeight: FontWeight.w700)),
                  ],
                ),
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
                      child: total(l.txnTypeIncome, money(summary.income),
                          Colors.white,
                          route: '/income')),
                  divider(),
                  Expanded(
                      child: total(l.txnTypeExpense, money(summary.expense),
                          Colors.white,
                          route: '/expenses')),
                  if (!headIsNet) ...<Widget>[
                    divider(),
                    Expanded(
                        child: total(
                            l.dashDifference,
                            masked
                                ? MoneyPrivacy.mask
                                : '${diff.minorUnits > 0 ? '+' : ''}'
                                    '${MoneyFormatter.format(diff)}',
                            diff.minorUnits < 0 ? red : green)),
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
      height: 12,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          final double w = box.maxWidth;
          return Stack(
            alignment: AlignmentDirectional.centerStart,
            children: <Widget>[
              Container(
                height: 4,
                decoration: BoxDecoration(
                    color: track, borderRadius: BorderRadius.circular(2)),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: spentShare),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (BuildContext context, double v, _) => Container(
                  width: w * v,
                  height: 4,
                  decoration: BoxDecoration(
                      color: color, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              if (dayShare > 0 && dayShare < 1)
                PositionedDirectional(
                  start: (w * dayShare - 1).clamp(0.0, w - 2),
                  child: Container(
                    width: 2,
                    height: 12,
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

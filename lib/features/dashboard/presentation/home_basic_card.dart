import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/kpi_card.dart';
import 'package:smartbudget/design_system/motion/ds_counting_text.dart';
import 'package:smartbudget/design_system/components/centimes_hint.dart';
import 'package:smartbudget/design_system/components/money_privacy.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/design_system/tokens/ds_typography.dart';
import 'package:smartbudget/features/dashboard/application/dashboard_controller.dart';
import 'package:smartbudget/features/dashboard/presentation/home_card_sheet.dart';
import 'package:smartbudget/features/dashboard/presentation/home_income_line.dart';
import 'package:smartbudget/features/dashboard/presentation/home_month_card.dart'
    show BrandMark;
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The FREE plan's home card: a bright card in the app's own colour (the
/// premium one is dark, bank-card style). The period's net, how much of the
/// income is spent, then income, expenses and today's spending. What can be
/// spent today, the pace, the comparison and the user's own choice of style
/// and figures are PRO; the PRO mark opens them to try.
class HomeBasicCard extends ConsumerWidget {
  const HomeBasicCard({super.key, required this.scope, required this.summary});
  final DashboardScope scope;
  final FinanceSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final bool masked = MoneyPrivacy.maybeOf(context)?.masked ?? false;
    String money(Money m) =>
        ltr(masked ? MoneyPrivacy.mask : MoneyFormatter.format(m));
    final Money net = summary.net;
    final String currency = net.currencyCode;
    // The month's extra income and days to payday, as on the premium card.
    final String? incomeLine = homeIncomeLine(ref, l,
        scope: scope, currency: currency, masked: masked);

    // Today's spending, in the month that is running.
    final DateTime now = AppClock.now();
    Money? today;
    if (scope == DashboardScope.month &&
        ref.watch(selectedYearProvider) == now.year &&
        ref.watch(selectedMonthProvider).clamp(1, 12) == now.month) {
      today = FinanceCalculator.summarize(<Transaction>[
        for (final Transaction x in ref.watch(monthTransactionsProvider))
          if (x.date.year == now.year &&
              x.date.month == now.month &&
              x.date.day == now.day)
            x,
      ], currency)
          .expense;
    }

    final int income = summary.income.minorUnits;
    final double? spentShare =
        income > 0 ? summary.expense.minorUnits / income : null;
    final TextStyle bigStyle =
        DsTypography.mono(t.headlineLarge ?? const TextStyle()).copyWith(
            fontSize: 36,
            height: 1.15,
            color: net.minorUnits < 0 ? c.expense : c.textPrimary,
            fontWeight: FontWeight.w600);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart.resolve(Directionality.of(context)),
          end: AlignmentDirectional.bottomEnd.resolve(Directionality.of(context)),
          colors: <Color>[
            Color.alphaBlend(
                c.brand.withValues(alpha: dark ? 0.06 : 0.02), c.surface),
            Color.alphaBlend(
                c.brand.withValues(alpha: dark ? 0.26 : 0.17), c.surface),
          ],
        ),
        border: Border.all(color: c.brand.withValues(alpha: 0.22)),
        boxShadow: <BoxShadow>[
          BoxShadow(
              color: c.brand.withValues(alpha: dark ? 0.10 : 0.14),
              blurRadius: 24,
              offset: const Offset(0, 10)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: BrandMark(onDark: dark),
                  ),
                ),
                PrivacyEyeButton.of(context, color: c.textMuted),
                const SizedBox(width: DsSpacing.xs),
                _ProMark(scope: scope, summary: summary),
              ],
            ),
            const SizedBox(height: DsSpacing.md),
            Text(l.dashNetMonth,
                style: t.bodyMedium?.copyWith(color: c.textMuted)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: masked
                    ? Text(MoneyPrivacy.mask, style: bigStyle)
                    : DsCountingText(
                        count: DsCount.money(net),
                        text: MoneyFormatter.format(net),
                        style: bigStyle),
              ),
            ),
            CentimesHint(net,
                style: t.labelMedium?.copyWith(color: c.textMuted)),
            if (incomeLine != null)
              Text(incomeLine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.labelMedium?.copyWith(color: c.textMuted)),
            // How much of the income is spent, and what is kept.
            if (spentShare != null && !masked) ...<Widget>[
              const SizedBox(height: DsSpacing.md),
              _ShareBar(
                  share: spentShare,
                  color: spentShare > 1 ? c.expense : c.brand,
                  track: c.brand.withValues(alpha: 0.16)),
              const SizedBox(height: 6),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                        '${l.kpiTotalExpenses} '
                        '${ltr('${(spentShare * 100).round()}%')}',
                        style: t.labelSmall?.copyWith(color: c.textMuted)),
                  ),
                  if (spentShare <= 1)
                    Text(
                        '${l.kpiSavingsRate} '
                        '${ltr('${100 - (spentShare * 100).round()}%')}',
                        style: t.labelSmall?.copyWith(
                            color: c.income, fontWeight: FontWeight.w700)),
                ],
              ),
            ],
            const SizedBox(height: DsSpacing.lg),
            IntrinsicHeight(
                child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _Figure(
                    icon: Icons.south_west_rounded,
                    label: l.kpiTotalIncome,
                    value: money(summary.income),
                    color: c.income,
                    route: '/income'),
                const SizedBox(width: DsSpacing.sm),
                _Figure(
                    icon: Icons.north_east_rounded,
                    label: l.kpiTotalExpenses,
                    value: money(summary.expense),
                    color: c.expense,
                    route: '/expenses'),
                if (today != null) ...<Widget>[
                  const SizedBox(width: DsSpacing.sm),
                  _Figure(
                      icon: Icons.today_outlined,
                      label: l.homeFigSpentToday,
                      value: money(today),
                      color: c.brand,
                      route: '/expenses'),
                ],
              ],
            )),
          ],
        ),
      ),
    );
  }
}

/// The small PRO mark: opens the customise sheet, to try the PRO card's
/// styles and colours on one's own figures (keeping them is PRO).
class _ProMark extends StatelessWidget {
  const _ProMark({required this.scope, required this.summary});
  final DashboardScope scope;
  final FinanceSummary summary;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => HomeCardSheet.show(context, scope, summary),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            // The PRO badge stays in the logo blue in every theme.
            color: BrandAssets.logoBlue,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // "Make it yours" is what is PRO, not this card.
              const Icon(Icons.tune_rounded, size: 13, color: Colors.white),
              const SizedBox(width: 4),
              Text('PRO',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Colors.white, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      );
}

/// A thin rounded bar: the part of the income that is spent.
class _ShareBar extends StatelessWidget {
  const _ShareBar(
      {required this.share, required this.color, required this.track});

  final double share;
  final Color color;
  final Color track;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          height: 8,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              ColoredBox(color: track),
              FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: share.clamp(0.0, 1.0),
                child: DecoratedBox(
                    decoration: BoxDecoration(
                        color: color, borderRadius: BorderRadius.circular(4))),
              ),
            ],
          ),
        ),
      );
}

/// One figure in its own soft tile, in its colour.
class _Figure extends StatelessWidget {
  const _Figure({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.route,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final String route;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return Expanded(
      child: Material(
        color: c.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.go(route),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: color),
                ),
                const SizedBox(height: 8),
                // One line height in every tile, however much a long label or
                // amount has to shrink.
                SizedBox(
                  height: MediaQuery.textScalerOf(context).scale(16),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(label,
                        maxLines: 1,
                        style: t.labelSmall?.copyWith(color: c.textMuted)),
                  ),
                ),
                const SizedBox(height: 2),
                SizedBox(
                  height: MediaQuery.textScalerOf(context).scale(20),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(value,
                        style:
                            DsTypography.mono(t.titleSmall ?? const TextStyle())
                                .copyWith(
                                    color: color,
                                    fontWeight: FontWeight.w700)),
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

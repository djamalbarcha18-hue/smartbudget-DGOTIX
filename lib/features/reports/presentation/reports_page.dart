import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/design_system/motion/ds_motion.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/brand/branded_title.dart';
import 'package:smartbudget/design_system/components/ds_states.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/motion/ds_counting_text.dart';
import 'package:smartbudget/design_system/components/kpi_card.dart';
import 'package:smartbudget/design_system/components/kpi_grid.dart';
import 'package:smartbudget/design_system/icons/sb_icons.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/reports/application/reports_controller.dart';
import 'package:smartbudget/features/reports/domain/report_period.dart';
import 'package:smartbudget/features/reports/presentation/export_pdf_button.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/transactions/presentation/first_entry_buttons.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/features/billing/application/feature_gate_provider.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/l10n/month_names.dart';
import 'package:smartbudget/features/smart_guide/domain/smart_guide.dart';
import 'package:smartbudget/features/smart_guide/presentation/smart_guide_target.dart';

class ReportsPage extends ConsumerWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final ReportPeriod period = ref.watch(effectiveReportPeriodProvider);
    final int sub = ref.watch(effectiveReportSubProvider);
    final int year = ref.watch(selectedYearProvider);
    // Without full reports: monthly only, this month and the one before.
    final bool full = ref.watch(reportsFullProvider);
    final DateTime now = AppClock.now();
    final List<int> freeMonths = freeReportMonths(now);
    bool open(ReportPeriod p, int s) =>
        full || (p == ReportPeriod.monthly && freeMonths.contains(s));
    final ReportResult report = ref.watch(reportResultProvider);
    final bool hasData = report.summary.count > 0;
    final bool nothingYet =
        ref.watch(transactionsProvider).valueOrNull?.isEmpty ?? false;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(DsSpacing.pageGutter),
      // The guided tour lights up the top of the page (title and controls).
      child: SmartGuideTarget(
        anchor: GuideAnchor.reportsBody,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Named as in the menu, so the page is recognised.
          BrandedTitle(l.navReports,
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: DsSpacing.lg),
          // Nothing recorded yet: one way to start, not a page of empty cards.
          if (nothingYet)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DsSpacing.x5l),
              child: DsEmpty(
                title: l.emptyTransactionsTitle,
                message: l.emptyTransactionsMessage,
                icon: Icons.insights_outlined,
                action: const FirstEntryButtons(),
              ),
            )
          else ...<Widget>[

          // Controls.
          Wrap(
            spacing: DsSpacing.sm,
            runSpacing: DsSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              _Box(
                child: DropdownButton<ReportPeriod>(
                  value: period,
                  underline: const SizedBox.shrink(),
                  dropdownColor: c.bgElevated,
                  items: <DropdownMenuItem<ReportPeriod>>[
                    for (final ReportPeriod p in ReportPeriod.values)
                      DropdownMenuItem<ReportPeriod>(
                          value: p,
                          child: _Lockable(
                              locked: !full && p != ReportPeriod.monthly,
                              child: Text(_periodLabel(p, l)))),
                  ],
                  onChanged: (ReportPeriod? p) {
                    if (p == null) return;
                    if (!full && p != ReportPeriod.monthly) {
                      PlanLimits.allow(context, Feature.advancedReports);
                      return;
                    }
                    ref.read(selectedReportPeriodProvider.notifier).state = p;
                    ref.read(selectedReportSubProvider.notifier).state =
                        ReportPeriods.defaultSub(p, AppClock.now());
                  },
                ),
              ),
              if (period != ReportPeriod.yearly)
                _Box(
                  child: DropdownButton<int>(
                    value: sub,
                    underline: const SizedBox.shrink(),
                    dropdownColor: c.bgElevated,
                    items: <DropdownMenuItem<int>>[
                      for (int s = 1; s <= ReportPeriods.subCount(period); s++)
                        DropdownMenuItem<int>(
                            value: s,
                            child: _Lockable(
                                locked: !open(period, s),
                                child: Text(_subLabel(context, period, s, l)))),
                    ],
                    onChanged: (int? s) {
                      if (s == null) return;
                      if (!open(period, s)) {
                        PlanLimits.allow(context, Feature.advancedReports);
                        return;
                      }
                      ref.read(selectedReportSubProvider.notifier).state = s;
                    },
                  ),
                ),
              _Box(
                child: DropdownButton<int>(
                  value: year,
                  underline: const SizedBox.shrink(),
                  dropdownColor: c.bgElevated,
                  items: <DropdownMenuItem<int>>[
                    // Back to the oldest year with data, and nine ahead.
                    for (final int y in ref.watch(selectableYearsProvider))
                      DropdownMenuItem<int>(
                          value: y,
                          child: _Lockable(
                              locked: !full && y != now.year,
                              child: Text('$y'))),
                  ],
                  onChanged: (int? y) {
                    if (y == null) return;
                    if (!full && y != now.year) {
                      PlanLimits.allow(context, Feature.advancedReports);
                      return;
                    }
                    ref.read(selectedYearProvider.notifier).state = y;
                  },
                ),
              ),
              const ExportPdfButton(),
            ],
          ),
          if (!full) ...<Widget>[
            const SizedBox(height: DsSpacing.sm),
            Text(l.reportsFreeHint,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: c.textMuted)),
          ],
          const SizedBox(height: DsSpacing.xl),

          KpiGrid(
            children: <Widget>[
              _kpi(l.kpiTotalIncome, hasData ? MoneyFormatter.format(report.summary.income) : null, c.income, Icons.south_west_outlined, count: hasData ? DsCount.money(report.summary.income) : null),
              _kpi(l.kpiTotalExpenses, hasData ? MoneyFormatter.format(report.summary.expense) : null, c.expense, Icons.north_east_outlined, count: hasData ? DsCount.money(report.summary.expense) : null),
              _kpi(l.kpiNetProfit, hasData ? MoneyFormatter.format(report.summary.net) : null, c.net, null, iconChild: const Icon(SbIcons.moneyBox), count: hasData ? DsCount.money(report.summary.net) : null),
              _kpi(l.kpiSavingsRate, hasData ? MoneyFormatter.percent(report.summary.savingsRate) : null, c.saving, null, iconChild: const Icon(SbIcons.moneyBox), count: hasData ? DsCount.percent(report.summary.savingsRate) : null),
            ],
          ),
          const SizedBox(height: DsSpacing.xxl),

          if (ref.watch(featureGateProvider(Feature.reportTrends)).allowed)
            _MonthlyTrendCard(points: ref.watch(reportMonthlyTrendProvider))
          else
            const LockedFeatureCard(feature: Feature.reportTrends),
          const SizedBox(height: DsSpacing.lg),

          _CategoryCard(
            title: l.reportIncomeByCategory,
            totals: report.incomeCategories,
            color: c.income,
          ),
          const SizedBox(height: DsSpacing.lg),
          _CategoryCard(
            title: l.reportExpenseByCategory,
            totals: report.expenseCategories,
            color: c.expense,
          ),
          ],
        ],
      ),
      ),
    );
  }

  Widget _kpi(String label, String? value, Color accent, IconData? icon,
          {Widget? iconChild, DsCount? count}) =>
      KpiCard(
          label: label,
          count: count,
          value: value,
          accent: accent,
          icon: icon,
          iconChild: iconChild);

  String _periodLabel(ReportPeriod p, AppLocalizations l) => switch (p) {
        ReportPeriod.monthly => l.periodMonthly,
        ReportPeriod.quarterly => l.periodQuarterly,
        ReportPeriod.halfYearly => l.periodHalfYearly,
        ReportPeriod.yearly => l.periodYearly,
      };

  String _subLabel(
      BuildContext context, ReportPeriod p, int s, AppLocalizations l) {
    final AppLang lang = appLangOf(context);
    switch (p) {
      case ReportPeriod.monthly:
        return MonthNames.full(lang: lang)[s - 1];
      case ReportPeriod.quarterly:
        return lang.pick('الربع $s', 'Q$s',
            fr: 'T$s', id: 'K$s', es: 'T$s', tr: '$s. Çeyrek', ms: 'Suku $s', ur: 'سہ ماہی $s',
            de: 'Q$s', pt: '$sº tri',
            it: 'T$s', nl: 'K$s', bs: 'K$s', sq: 'T$s', ru: '$s кв.', sw: 'Robo $s', ha: 'Kwata $s',
            af: 'K$s', fa: 'فصل $s', hi: 'तिमाही $s', zh: '第$s季度', ja: '第$s四半期', ko: '$s분기');
      case ReportPeriod.halfYearly:
        return s == 2 ? l.half2 : l.half1;
      case ReportPeriod.yearly:
        return '';
    }
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.title,
    required this.totals,
    required this.color,
  });

  final String title;
  final List<CategoryTotal> totals;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final int max = totals.isEmpty ? 0 : totals.first.amount.minorUnits;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: DsSpacing.lg),
          if (totals.isEmpty)
            Text(l.emptyTransactionsMessage,
                style: Theme.of(context).textTheme.bodySmall)
          else
            for (final CategoryTotal t in totals)
              Padding(
                padding: const EdgeInsets.only(bottom: DsSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                              Catalog.label(t.category,
                                  lang: appLangOf(context)),
                              style: Theme.of(context).textTheme.bodySmall,
                              overflow: TextOverflow.ellipsis),
                        ),
                        Text(MoneyFormatter.format(t.amount),
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(color: c.textPrimary)),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: DsEased(
                        // Fills smoothly to where it stands (once on screen, then from
                        // the last value); the bar always ends on the real figure.
                        value: max == 0
                            ? 0
                            : (t.amount.minorUnits / max).clamp(0.02, 1.0),
                        builder: (_, double v) => LinearProgressIndicator(
                          value: v,
                          minHeight: 7,
                          backgroundColor: c.surfaceMuted,
                          valueColor: AlwaysStoppedAnimation<Color>(color),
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

/// Grouped income-vs-expense bars across the 12 months of the selected year.
class _MonthlyTrendCard extends StatelessWidget {
  const _MonthlyTrendCard({required this.points});

  final List<MonthPoint> points;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final int maxMinor = points.fold<int>(0, (int m, MonthPoint p) {
      final int hi = p.income.minorUnits > p.expense.minorUnits
          ? p.income.minorUnits
          : p.expense.minorUnits;
      return hi > m ? hi : m;
    });

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(l.reportMonthlyTrend,
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              _LegendDot(color: c.income, label: l.legendIncome),
              const SizedBox(width: DsSpacing.md),
              _LegendDot(color: c.expense, label: l.legendExpenses),
            ],
          ),
          const SizedBox(height: DsSpacing.lg),
          if (maxMinor == 0)
            Text(l.emptyTransactionsMessage,
                style: Theme.of(context).textTheme.bodySmall)
          else
            SizedBox(
              height: 180,
              child: CustomPaint(
                size: Size.infinite,
                painter: _TrendPainter(
                  points: points,
                  maxMinor: maxMinor,
                  income: c.income,
                  expense: c.expense,
                  axis: c.textFaint,
                  grid: c.border,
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

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.points,
    required this.maxMinor,
    required this.income,
    required this.expense,
    required this.axis,
    required this.grid,
  });

  final List<MonthPoint> points;
  final int maxMinor;
  final Color income;
  final Color expense;
  final Color axis;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    const double labelBand = 18; // room for month numbers under the baseline
    final double chartH = size.height - labelBand;
    final double baseY = chartH;
    final double groupW = size.width / points.length;
    final double barW = (groupW * 0.30).clamp(3.0, 14.0);
    const double gap = 2;

    // Baseline.
    final Paint base = Paint()
      ..color = grid
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, baseY), Offset(size.width, baseY), base);

    final Paint incPaint = Paint()..color = income;
    final Paint expPaint = Paint()..color = expense;

    for (int i = 0; i < points.length; i++) {
      final MonthPoint p = points[i];
      final double centre = groupW * i + groupW / 2;
      final double incH =
          maxMinor == 0 ? 0 : (p.income.minorUnits / maxMinor) * (chartH - 4);
      final double expH =
          maxMinor == 0 ? 0 : (p.expense.minorUnits / maxMinor) * (chartH - 4);

      final double incLeft = centre - barW - gap / 2;
      final double expLeft = centre + gap / 2;
      const Radius r = Radius.circular(2);

      if (incH > 0) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(incLeft, baseY - incH, barW, incH),
            topLeft: r,
            topRight: r,
          ),
          incPaint,
        );
      }
      if (expH > 0) {
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(expLeft, baseY - expH, barW, expH),
            topLeft: r,
            topRight: r,
          ),
          expPaint,
        );
      }

      // Month number label.
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: TextStyle(color: axis, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(centre - tp.width / 2, baseY + 4),
      );
    }
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.points != points ||
      old.maxMinor != maxMinor ||
      old.income != income ||
      old.expense != expense;
}

class _Box extends StatelessWidget {
  const _Box({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: DsSpacing.md),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: DsRadius.brMd,
        border: Border.all(color: c.border),
      ),
      child: child,
    );
  }
}

/// A dropdown entry with a small lock when the plan doesn't include it.
class _Lockable extends StatelessWidget {
  const _Lockable({required this.locked, required this.child});
  final bool locked;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!locked) return child;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Opacity(opacity: 0.55, child: child),
        const SizedBox(width: 6),
        Icon(Icons.lock_outline_rounded,
            size: 14, color: context.dsColors.textMuted),
      ],
    );
  }
}

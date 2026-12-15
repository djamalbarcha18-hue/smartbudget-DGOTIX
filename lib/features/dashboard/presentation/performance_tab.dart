import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/core/l10n/month_names.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/ds_section_header.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/components/money_privacy.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/design_system/tokens/ds_typography.dart';
import 'package:smartbudget/features/billing/application/feature_gate_provider.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/dashboard/presentation/dashboard_page.dart';
import 'package:smartbudget/features/dashboard/presentation/income_expense_card.dart';
import 'package:smartbudget/features/dashboard/presentation/perf_notes.dart';
import 'package:smartbudget/features/month_story/presentation/month_story_page.dart';
import 'package:smartbudget/features/reports/application/reports_controller.dart';
import 'package:smartbudget/features/reports/domain/report_period.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/transactions/presentation/transactions_list.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The period the Performance tab looks at. Its own choice, apart from the
/// month picked in the top bar: "this month" or a rolling window to today.
enum PerfPeriod { month, days30, months3, months6, months12, custom }

/// The figure the curve follows.
enum PerfMetric { expense, income, net }

final perfPeriodProvider = StateProvider<PerfPeriod>((ref) => PerfPeriod.month);
/// The dates chosen for [PerfPeriod.custom] (both days included).
final perfRangeProvider = StateProvider<DateTimeRange?>((ref) => null);

final perfMetricProvider =
    StateProvider<PerfMetric>((ref) => PerfMetric.expense);

/// A period cut into buckets (days, weeks or months), with the period just
/// before it of the same length for the comparison. Pure.
class PerfWindow {
  PerfWindow._(this.period, this.start, this.end, this.bucketStarts,
      this.prevStart, this.prevEnd, {this.monthly = false});

  /// Buckets are calendar months (axis labels are month names).
  final bool monthly;

  final PerfPeriod period;

  /// [start] inclusive, [end] exclusive (the end of the period, possibly
  /// after today for "this month").
  final DateTime start;
  final DateTime end;
  final List<DateTime> bucketStarts;
  final DateTime prevStart;
  final DateTime prevEnd;

  /// Days in "this month" are summed up (a curve that climbs), so the pace
  /// to the month's end can be read off it; the other periods show each
  /// bucket's own amount.
  bool get cumulative => period == PerfPeriod.month;

  static PerfWindow of(PerfPeriod p, DateTime now, {DateTimeRange? range}) {
    final DateTime today = DateTime(now.year, now.month, now.day);
    if (p == PerfPeriod.custom && range != null) {
      final DateTime s =
          DateTime(range.start.year, range.start.month, range.start.day);
      final DateTime e =
          DateTime(range.end.year, range.end.month, range.end.day + 1);
      final int n = e.difference(s).inDays;
      final DateTime ps = DateTime(s.year, s.month, s.day - n);
      // Days for up to two months, weeks up to about half a year, then
      // calendar months.
      if (n <= 62) {
        return PerfWindow._(p, s, e,
            <DateTime>[for (int i = 0; i < n; i++) DateTime(s.year, s.month, s.day + i)],
            ps, s);
      }
      if (n <= 200) {
        return PerfWindow._(p, s, e, <DateTime>[
          for (int i = 0; i * 7 < n; i++) DateTime(s.year, s.month, s.day + i * 7)
        ], ps, s);
      }
      final List<DateTime> months = <DateTime>[];
      for (DateTime m = DateTime(s.year, s.month);
          m.isBefore(e);
          m = DateTime(m.year, m.month + 1)) {
        months.add(m.isBefore(s) ? s : m);
      }
      return PerfWindow._(p, s, e, months, ps, s, monthly: true);
    }
    switch (p) {
      case PerfPeriod.custom:
      case PerfPeriod.month:
      // (custom without dates: this month)
        final DateTime s = DateTime(now.year, now.month);
        final DateTime e = DateTime(now.year, now.month + 1);
        final int days = e.difference(s).inDays;
        // The same days of the month before, up to today's date.
        final DateTime ps = DateTime(now.year, now.month - 1);
        final DateTime pe = DateTime(now.year, now.month - 1, now.day + 1);
        return PerfWindow._(p, s, e,
            <DateTime>[for (int i = 0; i < days; i++) DateTime(s.year, s.month, i + 1)],
            ps, pe.isAfter(s) ? s : pe);
      case PerfPeriod.days30:
        final DateTime s = DateTime(today.year, today.month, today.day - 29);
        final DateTime e = DateTime(today.year, today.month, today.day + 1);
        return PerfWindow._(
            p,
            s,
            e,
            <DateTime>[for (int i = 0; i < 30; i++) DateTime(s.year, s.month, s.day + i)],
            DateTime(s.year, s.month, s.day - 30),
            s);
      case PerfPeriod.months3:
        // Thirteen weeks to today.
        final DateTime s = DateTime(today.year, today.month, today.day - 90);
        final DateTime e = DateTime(today.year, today.month, today.day + 1);
        return PerfWindow._(
            p,
            s,
            e,
            <DateTime>[for (int i = 0; i < 13; i++) DateTime(s.year, s.month, s.day + i * 7)],
            DateTime(s.year, s.month, s.day - 91),
            s);
      case PerfPeriod.months6:
        final DateTime s6 = DateTime(now.year, now.month - 5);
        return PerfWindow._(
            p,
            s6,
            DateTime(now.year, now.month + 1),
            <DateTime>[for (int i = 0; i < 6; i++) DateTime(s6.year, s6.month + i)],
            DateTime(s6.year, s6.month - 6),
            s6,
            monthly: true);
      case PerfPeriod.months12:
        final DateTime s = DateTime(now.year, now.month - 11);
        final DateTime e = DateTime(now.year, now.month + 1);
        return PerfWindow._(
            p,
            s,
            e,
            <DateTime>[for (int i = 0; i < 12; i++) DateTime(s.year, s.month + i)],
            DateTime(s.year - 1, s.month),
            s,
            monthly: true);
    }
  }

  bool contains(DateTime d) => !d.isBefore(start) && d.isBefore(end);

  int bucketOf(DateTime d) {
    for (int i = bucketStarts.length - 1; i >= 0; i--) {
      if (!d.isBefore(bucketStarts[i])) return i;
    }
    return 0;
  }
}

/// What the Performance tab shows for a period: totals, the previous
/// period's totals, per-bucket values of each metric, category totals.
class PerfData {
  const PerfData({
    required this.window,
    required this.summary,
    required this.previous,
    required this.income,
    required this.expense,
    required this.expenseByCategory,
    required this.incomeByCategory,
    this.previousExpenseByCategory = const <CategoryTotal>[],
    required this.currency,
    required this.todayIndex,
  });

  final PerfWindow window;
  final FinanceSummary summary;
  final FinanceSummary previous;
  final List<int> income;
  final List<int> expense;
  final List<CategoryTotal> expenseByCategory;
  final List<CategoryTotal> incomeByCategory;

  /// The period before's spending by category (for the notes).
  final List<CategoryTotal> previousExpenseByCategory;
  final String currency;

  /// The bucket holding today (the curve stops there).
  final int todayIndex;

  List<int> series(PerfMetric m) {
    final List<int> raw = switch (m) {
      PerfMetric.expense => expense,
      PerfMetric.income => income,
      PerfMetric.net => <int>[
          for (int i = 0; i < income.length; i++) income[i] - expense[i]
        ],
    };
    if (!window.cumulative) return raw.sublist(0, todayIndex + 1);
    int run = 0;
    return <int>[
      for (int i = 0; i <= todayIndex; i++) run += raw[i],
    ];
  }

  static PerfData build(
      List<Transaction> all, PerfPeriod p, String currency, DateTime now,
      {DateTimeRange? range}) {
    final PerfWindow w = PerfWindow.of(p, now, range: range);
    final DateTime tomorrow = DateTime(now.year, now.month, now.day + 1);
    final List<Transaction> inWindow = <Transaction>[];
    final List<Transaction> inPrev = <Transaction>[];
    final List<int> inc = List<int>.filled(w.bucketStarts.length, 0);
    final List<int> exp = List<int>.filled(w.bucketStarts.length, 0);
    for (final Transaction t in all) {
      final DateTime d = DateTime(t.date.year, t.date.month, t.date.day);
      if (w.contains(d) && d.isBefore(tomorrow)) {
        inWindow.add(t);
        final Transaction? b = t.inCurrency(currency);
        if (b == null) continue;
        final int i = w.bucketOf(d);
        if (b.isIncome) {
          inc[i] += b.amount.minorUnits;
        } else {
          exp[i] += b.amount.minorUnits;
        }
      } else if (!d.isBefore(w.prevStart) && d.isBefore(w.prevEnd)) {
        inPrev.add(t);
      }
    }
    final DateTime today = DateTime(now.year, now.month, now.day);
    return PerfData(
      window: w,
      summary: FinanceCalculator.summarize(inWindow, currency),
      previous: FinanceCalculator.summarize(inPrev, currency),
      income: inc,
      expense: exp,
      expenseByCategory: FinanceCalculator.categoryTotals(
          inWindow, TransactionType.expense, currency),
      incomeByCategory: FinanceCalculator.categoryTotals(
          inWindow, TransactionType.income, currency),
      previousExpenseByCategory: FinanceCalculator.categoryTotals(
          inPrev, TransactionType.expense, currency),
      currency: currency,
      // The curve stops at today (or at the end of a past period).
      todayIndex: w.bucketOf(
          today.isBefore(w.end) ? today : w.end.subtract(const Duration(days: 1))),
    );
  }
}

final perfDataProvider = Provider<PerfData>((ref) {
  return PerfData.build(
    ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[],
    ref.watch(perfPeriodProvider),
    ref.watch(baseCurrencyProvider),
    AppClock.now(),
    range: ref.watch(perfRangeProvider),
  );
});

/// The dashboard's Performance tab: how the money moved over a period, by
/// day, week or month, where it went and where it came from, the twelve
/// months side by side, and each day's spending as a calendar. Everything is
/// computed on the device from the entries already loaded.
class PerformanceTab extends ConsumerWidget {
  const PerformanceTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final PerfData data = ref.watch(perfDataProvider);
    const double gap = DsSpacing.gridGap;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(l.dashTabPerformance,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ),
            const _PeriodPicker(),
            // The PDF is made on the reports page (its rules per report
            // type, its plan limits): this opens it on the matching report.
            IconButton(
              tooltip: l.reportExportPdf,
              icon: Icon(Icons.picture_as_pdf_outlined, color: c.textMuted),
              onPressed: () => _openReport(context, ref),
            ),
          ],
        ),
        const SizedBox(height: DsSpacing.md),
        _MetricCards(data: data),
        const SizedBox(height: gap),
        _ChartCard(
          title: _metricLabel(l, ref.watch(perfMetricProvider)),
          icon: Icons.show_chart_rounded,
          builder: (BuildContext context, bool large) =>
              _TrendChart(data: data, height: large ? 340 : 170),
        ),
        const SizedBox(height: gap),
        _ChartCard(
          title: l.perfExpenseSplit,
          icon: Icons.donut_large_rounded,
          builder: (BuildContext context, bool large) => SizedBox(
            height: large ? 420 : IncomeExpenseCard.pageHeight + 24,
            child: CategoryBreakdown(
                type: TransactionType.expense,
                totals: data.expenseByCategory),
          ),
        ),
        const SizedBox(height: gap),
        _ChartCard(
          title: l.perfIncomeSplit,
          icon: Icons.donut_small_rounded,
          builder: (BuildContext context, bool large) => SizedBox(
            height: large ? 420 : IncomeExpenseCard.pageHeight + 24,
            child: CategoryBreakdown(
                type: TransactionType.income, totals: data.incomeByCategory),
          ),
        ),
        const SizedBox(height: gap),
        _ChartCard(
          title: null,
          icon: null,
          bare: true,
          builder: (BuildContext context, bool large) => SizedBox(
            height: large ? 460 : 380,
            child: const MonthlyComparisonCard(),
          ),
        ),
        const SizedBox(height: gap),
        _ChartCard(
          title: l.perfHeatmapTitle,
          icon: Icons.calendar_view_month_rounded,
          builder: (BuildContext context, bool large) =>
              _SpendingCalendar(large: large),
        ),
        // Plain-language notes about the period shown (rule-based, on the
        // device; not AI, so not on the DGOTIX AI page).
        const _NotesCard(),
        const SizedBox(height: DsSpacing.lg),
        // The story of the month picked in the top bar (enough entries only).
        MonthStoryButton(
            year: ref.watch(selectedYearProvider),
            month: ref.watch(selectedMonthProvider).clamp(1, 12)),
        const SizedBox(height: DsSpacing.sm),
        Center(
          child: TextButton(
            style: TextButton.styleFrom(foregroundColor: c.brand),
            onPressed: () => context.go('/reports'),
            child: Text(l.perfFullReport),
          ),
        ),
      ],
    );
  }
}

/// Opens the reports page on the report that matches the period: this month
/// and rolling or custom spans the monthly report, three months the
/// quarterly, six the half-yearly, twelve the yearly. A plan without full reports gets the
/// monthly one there anyway (the reports page applies its own limits).
void _openReport(BuildContext context, WidgetRef ref) {
  final DateTime now = AppClock.now();
  final ReportPeriod rp = switch (ref.read(perfPeriodProvider)) {
    PerfPeriod.months3 => ReportPeriod.quarterly,
    PerfPeriod.months6 => ReportPeriod.halfYearly,
    PerfPeriod.months12 => ReportPeriod.yearly,
    _ => ReportPeriod.monthly,
  };
  ref.read(selectedReportPeriodProvider.notifier).state = rp;
  ref.read(selectedReportSubProvider.notifier).state =
      rp == ReportPeriod.monthly ? now.month : ReportPeriods.defaultSub(rp, now);
  context.go('/reports');
}

String _metricLabel(AppLocalizations l, PerfMetric m) => switch (m) {
      PerfMetric.expense => l.kpiTotalExpenses,
      PerfMetric.income => l.kpiTotalIncome,
      PerfMetric.net => l.perfNet,
    };

class _PeriodPicker extends ConsumerWidget {
  const _PeriodPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final PerfPeriod p = ref.watch(perfPeriodProvider);
    final DateTimeRange? range = ref.watch(perfRangeProvider);
    final Locale locale = Localizations.localeOf(context);
    String label(PerfPeriod x) => switch (x) {
          PerfPeriod.month => l.perfPeriodMonth,
          PerfPeriod.days30 => l.perfPeriod30,
          PerfPeriod.months3 => l.perfPeriod3m,
          PerfPeriod.months6 => l.perfPeriod6m,
          PerfPeriod.months12 => l.perfPeriod12m,
          PerfPeriod.custom => range == null || p != PerfPeriod.custom
              ? l.perfPeriodCustom
              : ltr('${shortDayText(locale, range.start)} – '
                  '${shortDayText(locale, range.end)}'),
        };

    Future<void> pickRange() async {
      final DateTime now = AppClock.now();
      final DateTime today = DateTime(now.year, now.month, now.day);
      final DateTimeRange? picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2000),
        lastDate: today,
        initialDateRange: range ??
            DateTimeRange(
                start: DateTime(today.year, today.month, today.day - 6),
                end: today),
      );
      if (picked == null) return;
      ref.read(perfRangeProvider.notifier).state = picked;
      ref.read(perfPeriodProvider.notifier).state = PerfPeriod.custom;
    }

    return PopupMenuButton<PerfPeriod>(
      initialValue: p,
      onSelected: (PerfPeriod x) {
        if (x == PerfPeriod.custom) {
          pickRange();
        } else {
          ref.read(perfPeriodProvider.notifier).state = x;
        }
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<PerfPeriod>>[
        for (final PerfPeriod x in PerfPeriod.values)
          PopupMenuItem<PerfPeriod>(value: x, child: Text(label(x))),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: DsSpacing.sm, vertical: DsSpacing.xs),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(label(p),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: c.textMuted, fontWeight: FontWeight.w700)),
            Icon(Icons.keyboard_arrow_down_rounded, color: c.textMuted),
          ],
        ),
      ),
    );
  }
}

/// Expenses, income and net for the period, each with its change against the
/// period before; the chosen one drives the curve below.
class _MetricCards extends ConsumerWidget {
  const _MetricCards({required this.data});
  final PerfData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final PerfMetric chosen = ref.watch(perfMetricProvider);
    final bool masked = MoneyPrivacy.maybeOf(context)?.masked ?? false;

    Widget card(PerfMetric m, Money now, Money before,
        {required bool upIsGood}) {
      final bool sel = m == chosen;
      String? change;
      Color tone = c.textMuted;
      if (before.minorUnits != 0) {
        final double pct =
            (now.minorUnits - before.minorUnits) / before.minorUnits.abs() * 100;
        final int r = pct.round();
        change = '${r > 0 ? '+' : (r < 0 ? '−' : '')}${r.abs()}%';
        if (r != 0) tone = (r > 0) == upIsGood ? c.income : c.expense;
      }
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: DsSpacing.sm),
        child: InkWell(
          borderRadius: DsRadius.brLg,
          onTap: () => ref.read(perfMetricProvider.notifier).state = m,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 158,
            padding: const EdgeInsets.all(DsSpacing.md),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: DsRadius.brLg,
              border: Border.all(
                  color: sel ? c.brand : c.border, width: sel ? 2.5 : 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(_metricLabel(l, m),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodyMedium?.copyWith(color: c.textMuted)),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                      ltr(masked ? MoneyPrivacy.mask : MoneyFormatter.format(now)),
                      style: DsTypography.mono(t.titleLarge ?? const TextStyle())
                          .copyWith(fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 2),
                Text(
                    change == null
                        ? '—'
                        : '${ltr(change)} ${l.perfVsPrevious}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.labelSmall
                        ?.copyWith(color: tone, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: <Widget>[
          card(PerfMetric.expense, data.summary.expense, data.previous.expense,
              upIsGood: false),
          card(PerfMetric.income, data.summary.income, data.previous.income,
              upIsGood: true),
          card(PerfMetric.net, data.summary.net, data.previous.net,
              upIsGood: true),
        ],
      ),
    );
  }
}

/// A card holding a chart, with a button that opens it larger.
class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.icon,
    required this.builder,
    this.bare = false,
  });

  final String? title;
  final IconData? icon;
  final Widget Function(BuildContext context, bool large) builder;

  /// The chart is a card of its own (the 12-month comparison): no frame.
  final bool bare;

  void _open(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => Dialog.fullscreen(
        backgroundColor: Theme.of(ctx).scaffoldBackgroundColor,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  IconButton(
                    tooltip: MaterialLocalizations.of(ctx).closeButtonTooltip,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                  if (title != null)
                    Expanded(
                      child: Text(title!,
                          style: Theme.of(ctx)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(DsSpacing.lg),
                  child: builder(ctx, true),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final Widget expand = IconButton(
      tooltip: l.perfEnlarge,
      visualDensity: VisualDensity.compact,
      icon: Icon(Icons.open_in_full_rounded, size: 18, color: c.textMuted),
      onPressed: () => _open(context),
    );
    if (bare) {
      return Stack(
        children: <Widget>[
          builder(context, false),
          PositionedDirectional(top: 4, end: 4, child: expand),
        ],
      );
    }
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DsSectionHeader(title: title ?? '', icon: icon, trailing: expand),
          const SizedBox(height: DsSpacing.sm),
          builder(context, false),
        ],
      ),
    );
  }
}

/// The chosen figure over the period as a line (tap to open it larger). For
/// "this month" the curve climbs day by day, and on PRO a dashed line carries
/// the expenses' pace on to the month's end.
class _TrendChart extends ConsumerWidget {
  const _TrendChart({required this.data, required this.height});
  final PerfData data;
  final double height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final PerfMetric m = ref.watch(perfMetricProvider);
    final List<int> s = data.series(m);
    final PerfWindow w = data.window;
    final int buckets = w.bucketStarts.length;

    // The month's end at today's pace (expenses, this month, PRO).
    int? forecast;
    if (w.cumulative &&
        m == PerfMetric.expense &&
        s.isNotEmpty &&
        s.last > 0 &&
        ref.watch(featureGateProvider(Feature.smartAlerts)).allowed) {
      forecast = (s.last * buckets / (data.todayIndex + 1)).round();
    }

    final Locale locale = Localizations.localeOf(context);
    String axis(DateTime d) => w.monthly
        ? MonthNames.short(lang: appLangOf(context))[d.month - 1]
        : shortDayText(locale, d);
    final DateTime last = w.period == PerfPeriod.month ||
            (w.period == PerfPeriod.custom && !w.monthly)
        ? DateTime(w.end.year, w.end.month, w.end.day - 1)
        : w.bucketStarts.last;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: height,
          child: CustomPaint(
            painter: _TrendPainter(
              values: s,
              buckets: buckets,
              forecast: forecast,
              line: m == PerfMetric.income ? c.income : c.brand,
              grid: c.border,
              zero: c.textFaint,
            ),
          ),
        ),
        const SizedBox(height: DsSpacing.xs),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(axis(w.bucketStarts.first),
                  style: t.labelSmall?.copyWith(color: c.textMuted)),
              Text(axis(w.bucketStarts[buckets ~/ 2]),
                  style: t.labelSmall?.copyWith(color: c.textMuted)),
              Text(axis(last), style: t.labelSmall?.copyWith(color: c.textMuted)),
            ],
          ),
        ),
        if (forecast != null) ...<Widget>[
          const SizedBox(height: DsSpacing.sm),
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: c.brand,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text('PRO',
                    style: t.labelSmall?.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: DsSpacing.sm),
              Expanded(
                child: Text(
                    l.perfForecast(MoneyFormatter.format(
                        Money(forecast, data.currency))),
                    style: t.bodySmall?.copyWith(color: c.textMuted)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.values,
    required this.buckets,
    required this.forecast,
    required this.line,
    required this.grid,
    required this.zero,
  });

  final List<int> values;
  final int buckets;
  final int? forecast;
  final Color line;
  final Color grid;
  final Color zero;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint g = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (int i = 0; i < 3; i++) {
      final double y = 6 + (size.height - 12) * i / 2;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), g);
    }
    if (values.isEmpty) return;
    final int hi = math.max(
        values.fold<int>(0, math.max), math.max(forecast ?? 0, 1));
    final int lo = math.min(values.fold<int>(0, math.min), 0);
    final double span = (hi - lo).toDouble();
    double x(int i) =>
        buckets <= 1 ? size.width / 2 : size.width * i / (buckets - 1);
    double y(num v) => 6 + (size.height - 12) * (1 - (v - lo) / span);

    if (lo < 0) {
      canvas.drawLine(Offset(0, y(0)), Offset(size.width, y(0)),
          Paint()
            ..color = zero
            ..strokeWidth = 1);
    }

    final Path p = Path()..moveTo(x(0), y(values[0]));
    for (int i = 1; i < values.length; i++) {
      p.lineTo(x(i), y(values[i]));
    }
    final Path area = Path.from(p)
      ..lineTo(x(values.length - 1), y(lo))
      ..lineTo(x(0), y(lo))
      ..close();
    canvas.drawPath(area, Paint()..color = line.withValues(alpha: 0.12));
    canvas.drawPath(
        p,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round);
    final Offset end = Offset(x(values.length - 1), y(values.last));
    canvas.drawCircle(end, 5, Paint()..color = line);

    final int? f = forecast;
    if (f != null && values.length < buckets) {
      final Offset to = Offset(x(buckets - 1), y(f));
      final Paint dash = Paint()
        ..color = line.withValues(alpha: 0.7)
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round;
      final double len = (to - end).distance;
      final Offset dir = (to - end) / len;
      for (double d = 8; d < len; d += 12) {
        canvas.drawLine(end + dir * d, end + dir * math.min(d + 6, len), dash);
      }
    }
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.values != values ||
      old.forecast != forecast ||
      old.line != line ||
      old.grid != grid;
}

/// The month picked in the top bar as a calendar, each day coloured by what
/// was spent: lighter for a calm day, deeper for a heavy one. A tap shows the
/// day's entries.
class _SpendingCalendar extends ConsumerWidget {
  const _SpendingCalendar({required this.large});
  final bool large;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final MaterialLocalizations ml = MaterialLocalizations.of(context);
    final String currency = ref.watch(baseCurrencyProvider);
    final int year = ref.watch(selectedYearProvider);
    final int month = ref.watch(selectedMonthProvider).clamp(1, 12);
    final List<Transaction> txns =
        FinanceCalculator.forMonth(ref.watch(transactionsProvider).valueOrNull ??
            const <Transaction>[], year, month);

    final int days = DateTime(year, month + 1, 0).day;
    final List<int> spent = List<int>.filled(days + 1, 0);
    for (final Transaction tx in txns) {
      if (tx.isIncome) continue;
      final Transaction? b = tx.inCurrency(currency);
      if (b != null) spent[tx.date.day] += b.amount.minorUnits;
    }
    final int top = spent.fold<int>(0, math.max);
    Color fill(int d) {
      final int v = spent[d];
      if (v <= 0 || top <= 0) return c.surfaceMuted;
      final double r = v / top;
      final double a = r > 0.75 ? 0.95 : r > 0.5 ? 0.7 : r > 0.25 ? 0.45 : 0.22;
      return c.expense.withValues(alpha: a);
    }

    // Weeks start where the user's language starts them.
    final int firstIndex = ml.firstDayOfWeekIndex; // 0 = Sunday
    final int lead = (DateTime(year, month).weekday % 7 - firstIndex + 7) % 7;
    final List<String> names = <String>[
      for (int i = 0; i < 7; i++) ml.narrowWeekdays[(firstIndex + i) % 7],
    ];
    final double cellH = large ? 48 : 34;

    void openDay(int d) {
      final List<Transaction> dayTx = txns
          .where((Transaction x) => x.date.day == d)
          .toList(growable: false);
      showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (BuildContext ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                DsSpacing.lg, 0, DsSpacing.lg, DsSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(dayText(Localizations.localeOf(context),
                        DateTime(year, month, d)),
                    style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: DsSpacing.md),
                if (dayTx.isEmpty)
                  Text(l.perfNoSpendDay,
                      style: t.bodyMedium?.copyWith(color: c.textMuted))
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: dayTx.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: DsSpacing.sm),
                      itemBuilder: (BuildContext _, int i) =>
                          TransactionTile(txn: dayTx[i]),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    final int cells = lead + days;
    final int rows = (cells + 6) ~/ 7;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l.perfHeatmapHint,
            style: t.bodySmall?.copyWith(color: c.textMuted)),
        const SizedBox(height: DsSpacing.sm),
        Row(
          children: <Widget>[
            for (final String n in names)
              Expanded(
                child: Center(
                  child: Text(n,
                      style: t.labelSmall?.copyWith(color: c.textFaint)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (int r = 0; r < rows; r++)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: <Widget>[
                for (int col = 0; col < 7; col++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Builder(builder: (BuildContext context) {
                        final int d = r * 7 + col - lead + 1;
                        if (d < 1 || d > days) return SizedBox(height: cellH);
                        return InkWell(
                          borderRadius: DsRadius.brSm,
                          onTap: () => openDay(d),
                          child: Container(
                            height: cellH,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: fill(d),
                              borderRadius: DsRadius.brSm,
                            ),
                            child: Text('$d',
                                style: t.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: spent[d] > 0 && spent[d] > top * 0.5
                                        ? Colors.white
                                        : c.textPrimary)),
                          ),
                        );
                      }),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: DsSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: <Widget>[
            Text(l.perfLess, style: t.labelSmall?.copyWith(color: c.textMuted)),
            const SizedBox(width: 4),
            for (final double a in const <double>[0.22, 0.45, 0.7, 0.95])
              Container(
                width: 14,
                height: 10,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: c.expense.withValues(alpha: a),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            const SizedBox(width: 4),
            Text(l.perfMore, style: t.labelSmall?.copyWith(color: c.textMuted)),
          ],
        ),
      ],
    );
  }
}

/// "Notes": up to three short sentences about the period shown, against
/// the period before (spending, the category that moved, income kept, where
/// most of it went, days without spending, the biggest day). They change
/// with the period chosen and with every new entry; nothing at all when the
/// records have nothing worth saying.
class _NotesCard extends ConsumerWidget {
  const _NotesCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<PerfNote> notes = PerfNotes.of(ref.watch(perfDataProvider));
    if (notes.isEmpty) return const SizedBox.shrink();
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final bool masked = MoneyPrivacy.maybeOf(context)?.masked ?? false;
    final AppLang lang = appLangOf(context);
    final Locale locale = Localizations.localeOf(context);

    String money(Money? m) => ltr(
        masked || m == null ? MoneyPrivacy.mask : MoneyFormatter.format(m));
    String pct(double? p) => ltr('${((p ?? 0) * 100).round()}%');
    String cat(String? k) => k == null ? '' : Catalog.label(k, lang: lang);

    String say(PerfNote n) => switch (n.kind) {
          PerfNoteKind.spendDown =>
            l.perfNoteSpendDown(pct(n.percent), money(n.amount)),
          PerfNoteKind.spendUp =>
            l.perfNoteSpendUp(pct(n.percent), money(n.amount)),
          PerfNoteKind.categoryUp => l.perfNoteCategoryUp(
              cat(n.category), pct(n.percent), money(n.amount)),
          PerfNoteKind.categoryDown => l.perfNoteCategoryDown(
              cat(n.category), pct(n.percent), money(n.amount)),
          PerfNoteKind.overspent => l.perfNoteOverspent(money(n.amount)),
          PerfNoteKind.saved => l.perfNoteSaved(pct(n.percent)),
          PerfNoteKind.topShare =>
            l.perfNoteTopShare(cat(n.category), pct(n.percent)),
          PerfNoteKind.noSpendDays => l.perfNoteNoSpendDays('${n.count ?? 0}'),
          PerfNoteKind.biggestDay => l.perfNoteBiggestDay(
              shortDayText(locale, n.date!), money(n.amount)),
        };

    (IconData, Color) look(PerfNote n) => switch (n.tone) {
          PerfNoteTone.positive => (Icons.check_circle_outline_rounded, c.income),
          PerfNoteTone.warning => (Icons.error_outline_rounded, c.warning),
          PerfNoteTone.info => (Icons.lightbulb_outline_rounded, c.brand),
        };

    return Padding(
      padding: const EdgeInsets.only(top: DsSpacing.gridGap),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            DsSectionHeader(
                title: l.perfNotes, icon: Icons.lightbulb_outline_rounded),
            const SizedBox(height: DsSpacing.sm),
            for (final PerfNote n in notes)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: DsSpacing.xs + 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: look(n).$2.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(look(n).$1, size: 17, color: look(n).$2),
                    ),
                    const SizedBox(width: DsSpacing.sm + 2),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(say(n),
                            style: t.bodyMedium?.copyWith(height: 1.4)),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: DsSpacing.xs),
            Text(l.assistantDisclaimer,
                style: t.labelSmall?.copyWith(color: c.textFaint)),
          ],
        ),
      ),
    );
  }
}

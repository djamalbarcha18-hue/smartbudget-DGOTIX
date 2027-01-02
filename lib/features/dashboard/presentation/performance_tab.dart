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
import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/design_system/components/ds_section_header.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/components/money_privacy.dart';
import 'package:smartbudget/design_system/motion/ds_motion.dart';
import 'package:smartbudget/design_system/components/monthly_bars_chart.dart' show chartAxisLabel, chartNiceStep;
import 'package:smartbudget/design_system/theme/page_ink.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/design_system/tokens/ds_typography.dart';
import 'package:smartbudget/features/billing/application/feature_gate_provider.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';
import 'package:smartbudget/features/dashboard/presentation/dashboard_cards.dart';
import 'package:smartbudget/features/dashboard/presentation/dashboard_page.dart';
import 'package:smartbudget/features/financial_health/application/health_controller.dart';
import 'package:smartbudget/features/dashboard/presentation/income_expense_card.dart';
import 'package:smartbudget/features/dashboard/presentation/perf_notes.dart';
import 'package:smartbudget/features/month_story/presentation/month_story_page.dart';
import 'package:smartbudget/features/offers/application/offers_controller.dart';
import 'package:smartbudget/features/reports/application/reports_controller.dart';
import 'package:smartbudget/features/reports/domain/report_period.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/transactions/presentation/transactions_list.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The period the Performance tab looks at: the month picked in the top bar
/// (one month at a time, any month: every plan), or on PRO a rolling window
/// to today or chosen dates ([Feature.performanceFull]).
enum PerfPeriod { week, month, days30, months3, months6, months12, custom }

/// The day the user's week starts ([DateTime.weekday]: 1 Monday … 7
/// Sunday), as people count it where they live (from their main currency's
/// country): Sunday across most of the Arab world (Fri–Sat weekend), the
/// Americas and East Asia; Saturday in Iran and Afghanistan; Monday
/// elsewhere (Europe, the Maghreb but Algeria, Türkiye, the UAE).
final weekStartProvider = Provider<int>((ref) =>
    weekStartFor(ref.watch(homeCountryProvider)));

int weekStartFor(String? country) {
  const Set<String> sunday = <String>{
    'DZ', 'SA', 'QA', 'KW', 'BH', 'OM', 'JO', 'IQ', 'YE', 'EG', 'LY', 'SD',
    'SY', 'IL', 'US', 'CA', 'MX', 'BR', 'JP', 'KR', 'PH', 'IN', 'HK', 'TW',
    'ZA',
  };
  const Set<String> saturday = <String>{'IR', 'AF'};
  if (country == null) return DateTime.monday;
  if (sunday.contains(country)) return DateTime.sunday;
  if (saturday.contains(country)) return DateTime.saturday;
  return DateTime.monday;
}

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
  bool get cumulative => period == PerfPeriod.month || period == PerfPeriod.week;

  static PerfWindow of(PerfPeriod p, DateTime now,
      {DateTimeRange? range, int weekStart = DateTime.monday}) {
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
      case PerfPeriod.week:
        // This week, from the day the user's week starts; compared with the
        // same days of the week before, up to today's.
        final DateTime s = DateTime(today.year, today.month,
            today.day - (today.weekday - weekStart + 7) % 7);
        return PerfWindow._(
            p,
            s,
            DateTime(s.year, s.month, s.day + 7),
            <DateTime>[for (int i = 0; i < 7; i++) DateTime(s.year, s.month, s.day + i)],
            DateTime(s.year, s.month, s.day - 7),
            DateTime(today.year, today.month, today.day - 6));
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
    this.unconverted = 0,
    required this.currency,
    required this.todayIndex,
    this.prevIncome = const <int>[],
    this.prevExpense = const <int>[],
  });

  final PerfWindow window;
  final FinanceSummary summary;
  final FinanceSummary previous;
  final List<int> income;
  final List<int> expense;

  /// The period before, day by day from its first day (this week and this
  /// month only: the same days, so the two curves line up).
  final List<int> prevIncome;
  final List<int> prevExpense;
  final List<CategoryTotal> expenseByCategory;
  final List<CategoryTotal> incomeByCategory;

  /// The period before's spending by category (for the notes).
  final List<CategoryTotal> previousExpenseByCategory;

  /// Entries of the period in another currency with no rate to the main
  /// one: left out of every figure, and said so under the curve.
  final int unconverted;
  final String currency;

  /// The bucket holding today (the curve stops there).
  final int todayIndex;

  /// The period before as a curve beside [series] (same days, summed up),
  /// for this week and this month; null for the other periods.
  List<int>? previousSeries(PerfMetric m) {
    if (!window.cumulative || prevExpense.isEmpty) return null;
    int run = 0;
    final List<int> out = <int>[];
    for (int i = 0; i <= todayIndex && i < prevExpense.length; i++) {
      run += switch (m) {
        PerfMetric.expense => prevExpense[i],
        PerfMetric.income => prevIncome[i],
        PerfMetric.net => prevIncome[i] - prevExpense[i],
      };
      out.add(run);
    }
    return out;
  }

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
      {DateTimeRange? range, int weekStart = DateTime.monday}) {
    final PerfWindow w =
        PerfWindow.of(p, now, range: range, weekStart: weekStart);
    int unconverted = 0;
    final List<int> pInc = List<int>.filled(w.bucketStarts.length, 0);
    final List<int> pExp = List<int>.filled(w.bucketStarts.length, 0);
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
        if (b == null) {
          unconverted++;
          continue;
        }
        final int i = w.bucketOf(d);
        if (b.isIncome) {
          inc[i] += b.amount.minorUnits;
        } else {
          exp[i] += b.amount.minorUnits;
        }
      } else if (!d.isBefore(w.prevStart) && d.isBefore(w.prevEnd)) {
        inPrev.add(t);
        final int k = d.difference(w.prevStart).inDays;
        final Transaction? b = t.inCurrency(currency);
        if (w.cumulative && b != null && k >= 0 && k < pInc.length) {
          if (b.isIncome) {
            pInc[k] += b.amount.minorUnits;
          } else {
            pExp[k] += b.amount.minorUnits;
          }
        }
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
      unconverted: unconverted,
      currency: currency,
      // The curve stops at today (or at the end of a past period).
      prevIncome: w.cumulative ? pInc : const <int>[],
      prevExpense: w.cumulative ? pExp : const <int>[],
      todayIndex: w.bucketOf(
          today.isBefore(w.end) ? today : w.end.subtract(const Duration(days: 1))),
    );
  }
}

/// Whether the Performance tab may show more than one month at a time, the
/// comparison with the period before and the notes (PRO).
final perfFullProvider = Provider<bool>(
    (ref) => ref.watch(featureGateProvider(Feature.performanceFull)).allowed);

/// The period in force: the one chosen, or the month on a plan without
/// [Feature.performanceFull] (a trial that ended keeps no other period).
final perfPeriodInForceProvider = Provider<PerfPeriod>((ref) =>
    ref.watch(perfFullProvider) ? ref.watch(perfPeriodProvider) : PerfPeriod.month);

/// The moment the month period is read at: now for the current month, the
/// last day of a past month picked in the top bar (the whole month), the
/// first day of a future one (nothing yet).
DateTime perfMonthMoment(int year, int month, DateTime now) {
  if (year == now.year && month == now.month) return now;
  final DateTime first = DateTime(year, month);
  if (first.isAfter(now)) return first;
  return DateTime(year, month + 1, 0, 23, 59);
}

final perfDataProvider = Provider<PerfData>((ref) {
  final PerfPeriod p = ref.watch(perfPeriodInForceProvider);
  final DateTime now = AppClock.now();
  return PerfData.build(
    ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[],
    p,
    ref.watch(baseCurrencyProvider),
    p == PerfPeriod.month
        ? perfMonthMoment(ref.watch(selectedYearProvider),
            ref.watch(selectedMonthProvider).clamp(1, 12), now)
        : now,
    range: ref.watch(perfRangeProvider),
    weekStart: ref.watch(weekStartProvider),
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
    final PerfData data = ref.watch(perfDataProvider);
    const double gap = DsSpacing.gridGap;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                // One line on the smallest phones too.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(l.dashTabPerformance,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700, color: context.inkPrimary)),
                ),
              ),
            ),
            const _PeriodPicker(),
            // The PDF is made on the reports page (its rules per report
            // type, its plan limits): this opens it on the matching report.
            IconButton(
              tooltip: l.reportExportPdf,
              icon: Icon(Icons.picture_as_pdf_outlined,
                  color: context.inkMuted),
              onPressed: () => _openReport(context, ref),
            ),
          ],
        ),
        const SizedBox(height: DsSpacing.md),
        _MetricCards(data: data),
        const SizedBox(height: gap),
        // The financial health score, one quiet row (moved from home).
        const HealthRowCard(),
        if (ref.watch(healthHasDataProvider)) const SizedBox(height: gap),
        // The month's curve: PRO.
        if (ref.watch(featureGateProvider(Feature.monthChart)).allowed)
          _ChartCard(
            title: _metricLabel(l, ref.watch(perfMetricProvider)),
            icon: Icons.show_chart_rounded,
            builder: (BuildContext context, bool large) =>
                _TrendChart(data: data, height: large ? 340 : 170),
          )
        else
          const LockedFeatureCard(feature: Feature.monthChart),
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
        // The twelve months side by side: PRO, or the first invited friend.
        if (ref.watch(featureGateProvider(Feature.monthsCompare)).allowed)
          _ChartCard(
            title: null,
            icon: null,
            bare: true,
            builder: (BuildContext context, bool large) => SizedBox(
              height: large ? 460 : 380,
              child: MonthlyComparisonCard(besideExpand: !large),
            ),
          )
        else
          const LockedFeatureCard(feature: Feature.monthsCompare),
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
            style: TextButton.styleFrom(foregroundColor: context.inkAccent),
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
  final ReportPeriod rp = switch (ref.read(perfPeriodInForceProvider)) {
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
    final PerfPeriod p = ref.watch(perfPeriodInForceProvider);
    final bool full = ref.watch(perfFullProvider);
    final DateTimeRange? range = ref.watch(perfRangeProvider);
    final Locale locale = Localizations.localeOf(context);
    // The month picked in the top bar: "this month", or its name.
    final DateTime now0 = AppClock.now();
    final int year = ref.watch(selectedYearProvider);
    final int month = ref.watch(selectedMonthProvider).clamp(1, 12);
    final String monthLabel = year == now0.year && month == now0.month
        ? l.perfPeriodMonth
        : '${MonthNames.full(lang: appLangOf(context))[month - 1]} ${ltr('$year')}';
    String label(PerfPeriod x) => switch (x) {
          PerfPeriod.week => l.perfPeriodWeek,
          PerfPeriod.month => monthLabel,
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
        // One month at a time on FREE: the others open the PRO offer.
        if (x != PerfPeriod.month &&
            !PlanLimits.allow(context, Feature.performanceFull)) {
          return;
        }
        if (x == PerfPeriod.custom) {
          pickRange();
        } else {
          ref.read(perfPeriodProvider.notifier).state = x;
        }
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<PerfPeriod>>[
        for (final PerfPeriod x in PerfPeriod.values)
          PopupMenuItem<PerfPeriod>(
            value: x,
            child: Row(
              children: <Widget>[
                Expanded(child: Text(label(x))),
                if (!full && x != PerfPeriod.month)
                  Icon(Icons.lock_outline_rounded, size: 16, color: c.textMuted),
              ],
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: DsSpacing.sm, vertical: DsSpacing.xs),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(label(p),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: context.inkMuted, fontWeight: FontWeight.w700)),
            Icon(Icons.keyboard_arrow_down_rounded, color: context.inkMuted),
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
    // The change against the period before is PRO.
    final bool full = ref.watch(perfFullProvider);

    Widget card(PerfMetric m, Money now, Money before,
        {required bool upIsGood}) {
      final bool sel = m == chosen;
      String? change;
      Color tone = c.textMuted;
      if (full && before.minorUnits != 0) {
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
                    !full
                        ? 'PRO · ${l.perfVsPrevious}'
                        : change == null
                            ? l.perfNoPrevious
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
    final Widget card = bare
        ? Stack(
            children: <Widget>[
              builder(context, false),
              PositionedDirectional(top: 4, end: 4, child: expand),
            ],
          )
        : GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                DsSectionHeader(
                    title: title ?? '', icon: icon, trailing: expand),
                const SizedBox(height: DsSpacing.sm),
                builder(context, false),
              ],
            ),
          );
    return card;
  }
}

/// The chosen figure over the period as a line. For "this week" and "this
/// month" the curve climbs day by day (on PRO a dashed line carries the
/// month's expenses on to its end at today's pace); the other periods show
/// each day's, week's or month's own amount, the last one marked "to date"
/// while it runs. A round value axis, a zero line (a net under it in red),
/// and a finger on the curve shows the exact figure of that point.
class _TrendChart extends ConsumerStatefulWidget {
  const _TrendChart({required this.data, required this.height});
  final PerfData data;
  final double height;

  @override
  ConsumerState<_TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends ConsumerState<_TrendChart> {
  /// The point under the finger (null: none shown).
  int? _at;

  /// Room for the value-axis labels.
  static const double _axisW = 44;

  @override
  void didUpdateWidget(_TrendChart old) {
    super.didUpdateWidget(old);
    // Another period: the point touched may not exist any more.
    if (old.data.window.period != widget.data.window.period ||
        old.data.window.start != widget.data.window.start) {
      _at = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final PerfData data = widget.data;
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final PerfMetric m = ref.watch(perfMetricProvider);
    final List<int> s = data.series(m);
    final PerfWindow w = data.window;
    final int buckets = w.bucketStarts.length;
    final bool masked = MoneyPrivacy.maybeOf(context)?.masked ?? false;
    // The same days of the period before, as a grey dashed curve (only when
    // there was something then).
    final List<int>? before0 =
        ref.watch(perfFullProvider) ? data.previousSeries(m) : null;
    final List<int>? before =
        before0 != null && before0.any((int v) => v != 0) ? before0 : null;
    final AppLang lang = appLangOf(context);
    final Locale locale = Localizations.localeOf(context);

    // The month's end at today's pace (expenses, this month, PRO).
    int? forecast;
    final DateTime now1 = AppClock.now();
    if (w.period == PerfPeriod.month &&
        w.contains(DateTime(now1.year, now1.month, now1.day)) &&
        m == PerfMetric.expense &&
        s.isNotEmpty &&
        s.last > 0 &&
        ref.watch(featureGateProvider(Feature.smartAlerts)).allowed) {
      forecast = (s.last * buckets / (data.todayIndex + 1)).round();
    }

    // The last point drawn is a bucket still running (a week or a month,
    // not a day): its figure is not final.
    final DateTime now = AppClock.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final int lastI = s.length - 1;
    final DateTime lastEnd = lastI + 1 < buckets
        ? w.bucketStarts[lastI + 1]
        : w.end;
    final bool partial = !w.cumulative &&
        lastI >= 0 &&
        lastEnd.difference(w.bucketStarts[lastI]).inDays > 1 &&
        today.isBefore(lastEnd.subtract(const Duration(days: 1)));

    String axis(DateTime d) => w.monthly
        ? MonthNames.short(lang: lang)[d.month - 1]
        : shortDayText(locale, d);
    String pointLabel(int i) {
      final DateTime d = w.bucketStarts[i];
      final String base = w.monthly
          ? '${MonthNames.full(lang: lang)[d.month - 1]} ${d.year}'
          : shortDayText(locale, d);
      return i == lastI && partial ? '$base · ${l.chartToDate}' : base;
    }

    final DateTime last = w.cumulative ||
            (w.period == PerfPeriod.custom && !w.monthly)
        ? DateTime(w.end.year, w.end.month, w.end.day - 1)
        : w.bucketStarts.last;
    final Color line = m == PerfMetric.income ? c.income : c.chartAccent;
    final bool empty = s.every((int v) => v == 0) && forecast == null;

    Widget chart() => LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) {
            final Size size = Size(box.maxWidth, widget.height);
            final _TrendGeometry g = _TrendGeometry.of(size,
                <int>[...s, ...?before], buckets, forecast, _axisW);
            void pick(Offset p) {
              final int i = g.indexAt(p.dx);
              if (i != _at) setState(() => _at = i);
            }

            final int? at = _at != null && _at! < s.length ? _at : null;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              // A tap shows the point; a tap on the same point hides it.
              onTapDown: (TapDownDetails d) {
                final int i = g.indexAt(d.localPosition.dx);
                setState(() => _at = _at == i ? null : i);
              },
              // Sliding along the curve moves the point with the finger
              // (inside the chart, so the tabs don't swipe).
              onHorizontalDragStart: (DragStartDetails d) =>
                  pick(d.localPosition),
              onHorizontalDragUpdate: (DragUpdateDetails d) =>
                  pick(d.localPosition),
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  // The curve draws itself once, left to right (time),
                  // and again for another period or figure.
                  DsEased(
                    key: ValueKey<String>('${w.period}/${w.start}/$m'),
                    value: 1,
                    duration: DsMotion.chart,
                    builder: (BuildContext context, double drawn) => ClipRect(
                      clipper: _RevealClipper(_axisW, drawn),
                      child: CustomPaint(
                    size: size,
                    painter: _TrendPainter(
                      geometry: g,
                      values: s,
                      before: before,
                      ghost: c.textMuted,
                      forecast: forecast,
                      currency: data.currency,
                      partial: partial,
                      selected: at,
                      line: line,
                      loss: c.expense,
                      grid: c.border,
                      axis: c.textFaint,
                      labelStyle: t.labelSmall ?? const TextStyle(),
                    ),
                  ),
                    ),
                  ),
                  if (at != null)
                    _PointTooltip(
                      before: before != null && at < before.length
                          ? '${l.perfPrevious}: ${ltr(masked ? MoneyPrivacy.mask : MoneyFormatter.format(Money(before[at], data.currency)))}'
                          : null,
                      title: pointLabel(at),
                      value: ltr(masked
                          ? MoneyPrivacy.mask
                          : MoneyFormatter.format(
                              Money(s[at], data.currency))),
                      color: m == PerfMetric.net && s[at] < 0
                          ? c.expense
                          : line,
                      x: g.x(at),
                      width: size.width,
                    ),
                ],
              ),
            );
          },
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          height: widget.height,
          child: empty
              ? Center(
                  child: Text(l.perfNoData,
                      textAlign: TextAlign.center,
                      style: t.bodyMedium?.copyWith(color: c.textMuted)),
                )
              : chart(),
        ),
        const SizedBox(height: DsSpacing.xs),
        // Dates under the plot (time runs left to right in every language).
        Padding(
          padding: const EdgeInsets.only(left: _axisW),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(axis(w.bucketStarts.first),
                    style: t.labelSmall?.copyWith(color: c.textMuted)),
                Text(axis(w.bucketStarts[buckets ~/ 2]),
                    style: t.labelSmall?.copyWith(color: c.textMuted)),
                Text(axis(last),
                    style: t.labelSmall?.copyWith(color: c.textMuted)),
              ],
            ),
          ),
        ),
        if (before != null && !empty) ...<Widget>[
          const SizedBox(height: DsSpacing.sm),
          Wrap(
            spacing: DsSpacing.lg,
            runSpacing: DsSpacing.xs,
            children: <Widget>[
              _LineKey(
                  color: line,
                  dashed: false,
                  label: w.period == PerfPeriod.week
                      ? l.perfPeriodWeek
                      : l.perfPeriodMonth),
              _LineKey(color: c.textMuted, dashed: true, label: l.perfPrevious),
            ],
          ),
        ],
        if (partial && !empty) ...<Widget>[
          const SizedBox(height: DsSpacing.sm),
          Row(
            children: <Widget>[
              Icon(Icons.more_horiz_rounded, size: 16, color: c.textMuted),
              const SizedBox(width: DsSpacing.xs),
              Expanded(
                child: Text('${axis(w.bucketStarts[lastI])} · ${l.chartToDate}',
                    style: t.bodySmall?.copyWith(color: c.textMuted)),
              ),
            ],
          ),
        ],
        if (data.unconverted > 0) ...<Widget>[
          const SizedBox(height: DsSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.info_outline_rounded, size: 16, color: c.warning),
              const SizedBox(width: DsSpacing.xs),
              Expanded(
                child: Text(l.perfUnconverted('${data.unconverted}'),
                    style: t.bodySmall?.copyWith(color: c.textMuted)),
              ),
            ],
          ),
        ],
        if (forecast != null) ...<Widget>[
          const SizedBox(height: DsSpacing.sm),
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  // The PRO badge stays in the logo blue in every theme.
                  color: BrandAssets.logoBlue,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text('PRO',
                    style: t.labelSmall?.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: DsSpacing.sm),
              Expanded(
                child: Text(
                    l.perfForecast(ltr(masked
                        ? MoneyPrivacy.mask
                        : MoneyFormatter.format(
                            Money(forecast, data.currency)))),
                    style: t.bodySmall?.copyWith(color: c.textMuted)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Shows the axis labels and the first [drawn] part (0..1) of the plot.
class _RevealClipper extends CustomClipper<Rect> {
  const _RevealClipper(this.left, this.drawn);
  final double left;
  final double drawn;

  @override
  Rect getClip(Size size) {
    // Finished: nothing is cut (the last dot sits past the edge).
    if (drawn >= 1) return (Offset.zero & size).inflate(16);
    return Rect.fromLTRB(
        -16, -16, left + (size.width - left) * drawn, size.height + 16);
  }

  @override
  bool shouldReclip(_RevealClipper old) =>
      old.drawn != drawn || old.left != left;
}

/// Where everything sits on the curve, shared by the painter (to draw) and
/// the widget (to find the point under a finger), so both agree.
class _TrendGeometry {
  _TrendGeometry._(this.size, this.left, this.buckets, this.top, this.bottom,
      this.step);

  static const double pad = 8;

  final Size size;
  final double left;
  final int buckets;

  /// Round scale ends and step (minor units); [bottom] is 0 or below.
  final int top;
  final int bottom;
  final int step;

  static _TrendGeometry of(
      Size size, List<int> values, int buckets, int? forecast, double left) {
    int hi = math.max(forecast ?? 0, 0);
    int lo = 0;
    for (final int v in values) {
      if (v > hi) hi = v;
      if (v < lo) lo = v;
    }
    if (hi == 0 && lo == 0) hi = 1;
    // Three bands, on round numbers.
    final int step = chartNiceStep(((hi - lo) / 3).ceil());
    final int top = hi <= 0 ? 0 : step * (hi / step).ceil();
    final int bottom = lo >= 0 ? 0 : -step * (-lo / step).ceil();
    return _TrendGeometry._(size, left, buckets, top, bottom, step);
  }

  double get plotW => size.width - left;

  double x(int i) =>
      left + (buckets <= 1 ? plotW / 2 : plotW * i / (buckets - 1));

  double y(num v) =>
      pad + (size.height - 2 * pad) * (top - v) / (top - bottom);

  List<int> get gridValues =>
      <int>[for (int v = bottom; v <= top; v += step) v];

  int indexAt(double dx) {
    if (buckets <= 1) return 0;
    final double r = ((dx - left) / plotW).clamp(0.0, 1.0);
    return (r * (buckets - 1)).round();
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.geometry,
    required this.values,
    required this.before,
    required this.ghost,
    required this.forecast,
    required this.currency,
    required this.partial,
    required this.selected,
    required this.line,
    required this.loss,
    required this.grid,
    required this.axis,
    required this.labelStyle,
  });

  final _TrendGeometry geometry;
  final List<int> values;

  /// The same days of the period before (grey, dashed), or null.
  final List<int>? before;
  final Color ghost;

  /// The month's end at today's pace (PRO), carried on as a dashed line.
  final int? forecast;
  final String currency;
  final bool partial;
  final int? selected;
  final Color line;
  final Color loss;
  final Color grid;
  final Color axis;
  final TextStyle labelStyle;

  void _label(Canvas canvas, String text, double y) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
          text: text,
          style: labelStyle.copyWith(
              color: axis, fontSize: 10.5, fontWeight: FontWeight.w600)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas,
        Offset(geometry.left - 8 - tp.width, y - tp.height / 2));
  }

  void _dashed(Canvas canvas, Offset a, Offset b, Paint p) {
    final double len = (b - a).distance;
    if (len == 0) return;
    final Offset dir = (b - a) / len;
    for (double d = 0; d < len; d += 9) {
      canvas.drawLine(a + dir * d, a + dir * math.min(d + 5, len), p);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final _TrendGeometry g = geometry;

    // Round gridlines with their values; zero stronger.
    for (final int v in g.gridValues) {
      final double y = g.y(v);
      canvas.drawLine(
          Offset(g.left, y),
          Offset(size.width, y),
          Paint()
            ..color = v == 0 ? axis.withValues(alpha: 0.55) : grid
            ..strokeWidth = v == 0 ? 1.4 : 1);
      _label(canvas, chartAxisLabel(v, currency), y);
    }
    if (values.isEmpty) return;

    // The period before first, under everything: grey and dashed.
    final List<int>? b = before;
    if (b != null && b.length >= 2) {
      final Paint gp = Paint()
        ..color = ghost.withValues(alpha: 0.75)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      for (int i = 1; i < b.length; i++) {
        _dashed(canvas, Offset(g.x(i - 1), g.y(b[i - 1])),
            Offset(g.x(i), g.y(b[i])), gp);
      }
      canvas.drawCircle(Offset(g.x(b.length - 1), g.y(b.last)), 3.5,
          Paint()..color = ghost.withValues(alpha: 0.85));
    }

    final int n = values.length;
    // The finished part is solid; a last point still running is reached
    // by a dashed segment.
    final int solidTo = partial && n >= 2 ? n - 2 : n - 1;
    final Path p = Path()..moveTo(g.x(0), g.y(values[0]));
    for (int i = 1; i <= solidTo; i++) {
      p.lineTo(g.x(i), g.y(values[i]));
    }
    final Path area = Path()..moveTo(g.x(0), g.y(0));
    for (int i = 0; i < n; i++) {
      area.lineTo(g.x(i), g.y(values[i]));
    }
    area
      ..lineTo(g.x(n - 1), g.y(0))
      ..close();
    final double zeroY = g.y(0);
    // Above zero in the line's colour, below it (a loss) in red.
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(g.left, 0, size.width, zeroY));
    canvas.drawPath(area, Paint()..color = line.withValues(alpha: 0.12));
    canvas.restore();
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(g.left, zeroY, size.width, size.height));
    canvas.drawPath(area, Paint()..color = loss.withValues(alpha: 0.14));
    canvas.restore();

    Paint stroke(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, size.width, zeroY + 1.5));
    canvas.drawPath(p, stroke(line));
    canvas.restore();
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, zeroY - 1.5, size.width, size.height));
    canvas.drawPath(p, stroke(loss));
    canvas.restore();

    if (partial && n >= 2) {
      _dashed(
          canvas,
          Offset(g.x(n - 2), g.y(values[n - 2])),
          Offset(g.x(n - 1), g.y(values[n - 1])),
          Paint()
            ..color = (values[n - 1] < 0 ? loss : line).withValues(alpha: 0.8)
            ..strokeWidth = 2.5
            ..strokeCap = StrokeCap.round);
    }

    final int? f = forecast;
    if (f != null && n < g.buckets) {
      _dashed(
          canvas,
          Offset(g.x(n - 1), g.y(values.last)),
          Offset(g.x(g.buckets - 1), g.y(f)),
          Paint()
            ..color = line.withValues(alpha: 0.7)
            ..strokeWidth = 2.5
            ..strokeCap = StrokeCap.round);
    }

    // The end point: open while it is still running.
    final Offset end = Offset(g.x(n - 1), g.y(values.last));
    final Color endC = values.last < 0 ? loss : line;
    canvas.drawCircle(end, 5, Paint()..color = endC);
    if (partial) canvas.drawCircle(end, 2.4, Paint()..color = Colors.white);

    // The point touched: a thin guide down to the axis and a ring.
    final int? at = selected;
    if (at != null && at < n) {
      final Offset pt = Offset(g.x(at), g.y(values[at]));
      final Color pc = values[at] < 0 ? loss : line;
      canvas.drawLine(
          Offset(pt.dx, 0),
          Offset(pt.dx, size.height),
          Paint()
            ..color = axis.withValues(alpha: 0.45)
            ..strokeWidth = 1);
      canvas.drawCircle(pt, 7, Paint()..color = Colors.white);
      canvas.drawCircle(pt, 5, Paint()..color = pc);
    }
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.values != values ||
      old.before != before ||
      old.forecast != forecast ||
      old.geometry.size != geometry.size ||
      old.geometry.top != geometry.top ||
      old.partial != partial ||
      old.selected != selected ||
      old.line != line ||
      old.grid != grid;
}

/// The figure of the point touched, above the curve, kept inside it.
class _PointTooltip extends StatelessWidget {
  const _PointTooltip({
    this.before,
    required this.title,
    required this.value,
    required this.color,
    required this.x,
    required this.width,
  });

  final String title;
  final String value;

  /// The same day of the period before ("Previous period: …"), or null.
  final String? before;
  final Color color;
  final double x;
  final double width;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle base = theme.textTheme.labelSmall ?? const TextStyle();
    final double w = before == null ? 150 : 190;
    final double left =
        (x - w / 2).clamp(0.0, (width - w).clamp(0.0, width));
    return Positioned(
      left: left,
      top: -6,
      child: IgnorePointer(
        child: Container(
          width: w,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.55)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14), blurRadius: 10),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: base.copyWith(
                      color: theme.colorScheme.onSurfaceVariant)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value,
                    style: DsTypography.mono(
                            theme.textTheme.titleSmall ?? const TextStyle())
                        .copyWith(color: color, fontWeight: FontWeight.w800)),
              ),
              if (before != null) ...<Widget>[
                const SizedBox(height: 2),
                Text(before!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: base.copyWith(
                        color: theme.colorScheme.onSurfaceVariant)),
              ],
            ],
          ),
        ),
      ),
    );
  }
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
    Color heat(double a) => c.expense.withValues(alpha: a);
    Color fill(int d) {
      final int v = spent[d];
      if (v <= 0 || top <= 0) return c.surfaceMuted;
      final double r = v / top;
      final double a = r > 0.75 ? 0.95 : r > 0.5 ? 0.7 : r > 0.25 ? 0.45 : 0.22;
      return heat(a);
    }

    Color dayInk(int d) =>
        spent[d] > 0 && spent[d] > top * 0.5 ? Colors.white : c.textPrimary;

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
        useRootNavigator: true,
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
        DsEased(
          key: ValueKey<String>('heat/$year/$month'),
          value: 1,
          duration: DsMotion.chart,
          builder: (BuildContext context, double drawn) => Column(
            children: <Widget>[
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
                        // Each day starts a little after the one before.
                        final double lit =
                            ((drawn - 0.6 * (d - 1) / days) / 0.4)
                                .clamp(0.0, 1.0);
                        return InkWell(
                          borderRadius: DsRadius.brSm,
                          onTap: () => openDay(d),
                          child: Container(
                            height: cellH,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: Color.lerp(c.surfaceMuted, fill(d), lit),
                              borderRadius: DsRadius.brSm,
                            ),
                            child: Text('$d',
                                style: t.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: lit < 0.5 ? c.textPrimary : dayInk(d))),
                          ),
                        );
                      }),
                    ),
                  ),
              ],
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
                  color: heat(a),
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
    // The notes are PRO (the locked card in place of the twelve months
    // already offers them, with the comparisons).
    if (!ref.watch(perfFullProvider)) return const SizedBox.shrink();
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

/// One line of the curve's key: solid for now, dashed for the period before.
class _LineKey extends StatelessWidget {
  const _LineKey(
      {required this.color, required this.dashed, required this.label});
  final Color color;
  final bool dashed;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: 22,
          height: 10,
          child: CustomPaint(painter: _KeyPainter(color, dashed)),
        ),
        const SizedBox(width: 6),
        Text(label,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: context.dsColors.textMuted)),
      ],
    );
  }
}

class _KeyPainter extends CustomPainter {
  _KeyPainter(this.color, this.dashed);
  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint p = Paint()
      ..color = color
      ..strokeWidth = dashed ? 2 : 3
      ..strokeCap = StrokeCap.round;
    final double y = size.height / 2;
    if (!dashed) {
      canvas.drawLine(Offset(1, y), Offset(size.width - 1, y), p);
      return;
    }
    for (double x = 1; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 4, size.width - 1), y), p);
    }
  }

  @override
  bool shouldRepaint(_KeyPainter old) =>
      old.color != color || old.dashed != dashed;
}

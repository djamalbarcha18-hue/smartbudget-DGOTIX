import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/brand/branded_title.dart';
import 'package:smartbudget/design_system/components/ds_states.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/components/money_privacy.dart';
import 'package:smartbudget/design_system/tokens/ds_breakpoints.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/billing/application/feature_gate_provider.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';
import 'package:smartbudget/features/reports/application/reports_controller.dart';
import 'package:smartbudget/features/reports/data/pdf_pages/pdf_pages.dart';
import 'package:smartbudget/features/reports/data/report_document.dart';
import 'package:smartbudget/features/reports/domain/report_figures.dart';
import 'package:smartbudget/features/reports/domain/report_period.dart';
import 'package:smartbudget/features/reports/domain/report_range.dart';
import 'package:smartbudget/features/reports/presentation/export_pdf_button.dart';
import 'package:smartbudget/features/reports/presentation/report_pdf_maker.dart';
import 'package:smartbudget/features/reports/presentation/report_pdf_preview_page.dart';
import 'package:smartbudget/features/smart_guide/domain/smart_guide.dart';
import 'package:smartbudget/features/smart_guide/presentation/smart_guide_target.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/presentation/first_entry_buttons.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Reports: pick the report (its length, then step through the periods),
/// see it exactly as it will be exported, export or share it. The day-to-day
/// figures and charts live on the dashboard (Home and Performance); this
/// page is for the document.
class ReportsPage extends ConsumerWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final bool full = ref.watch(reportsFullProvider);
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
              const _LengthChips(),
              const SizedBox(height: DsSpacing.md),
              const _PeriodStepper(),
              if (!full) ...<Widget>[
                const SizedBox(height: DsSpacing.sm),
                Text(l.reportsFreeHint,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: c.textMuted)),
              ],
              const SizedBox(height: DsSpacing.lg),
              const _SummaryStrip(),
              const SizedBox(height: DsSpacing.lg),
              // On a phone an A4 page drawn at screen width can't be read:
              // the figures above are the glance, the report opens on demand.
              // Wider screens keep the live pages.
              if (context.isMobile)
                const _OpenReportButton()
              else
                const _ReportPreview(),
              const SizedBox(height: DsSpacing.lg),
              const ExportPdfButton(),
            ],
          ],
        ),
      ),
    );
  }
}

String _lengthLabel(ReportPeriod p, AppLocalizations l) => switch (p) {
      ReportPeriod.monthly => l.periodMonthly,
      ReportPeriod.quarterly => l.periodQuarterly,
      ReportPeriod.halfYearly => l.periodHalfYearly,
      ReportPeriod.yearly => l.periodYearly,
    };

/// Month · quarter · half-year · year, one tap each; the longer reports
/// carry a small lock on a plan without them.
class _LengthChips extends ConsumerWidget {
  const _LengthChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final ReportPeriod period = ref.watch(effectiveReportPeriodProvider);
    final bool full = ref.watch(reportsFullProvider);

    Widget chip(ReportPeriod p) {
      final bool on = p == period;
      final bool locked = !full && p != ReportPeriod.monthly;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (locked) {
                PlanLimits.allow(context, Feature.advancedReports);
                return;
              }
              if (on) return;
              final DateTime now = AppClock.now();
              ref.read(selectedReportPeriodProvider.notifier).state = p;
              ref.read(selectedReportSubProvider.notifier).state =
                  ReportPeriods.defaultSub(p, now);
              ref.read(selectedYearProvider.notifier).state = now.year;
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(vertical: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? c.brand.withValues(alpha: 0.16) : Colors.transparent,
                borderRadius: DsRadius.brSm,
                border: Border.all(color: on ? c.brand : Colors.transparent),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      _lengthLabel(p, l),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: on ? c.brand : c.textMuted,
                          fontWeight: on ? FontWeight.w800 : FontWeight.w600),
                    ),
                  ),
                  if (locked) ...<Widget>[
                    const SizedBox(width: 3),
                    Icon(Icons.lock_outline_rounded,
                        size: 13, color: c.textFaint),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: DsRadius.brMd,
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: <Widget>[
          for (final ReportPeriod p in ReportPeriod.values) chip(p),
        ],
      ),
    );
  }
}

/// ‹ December 2026 ›: the period before or after, one tap each. Never past
/// today's period; on a plan without full reports, only this month and the
/// one before.
class _PeriodStepper extends ConsumerWidget {
  const _PeriodStepper();

  static ReportRange _next(ReportRange r) {
    final int count = ReportPeriods.subCount(r.period);
    return r.sub < count
        ? ReportRange(period: r.period, year: r.year, sub: r.sub + 1)
        : ReportRange(period: r.period, year: r.year + 1, sub: 1);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final ReportRange range = ref.watch(reportRangeProvider);
    final ReportFigures f = ref.watch(reportFiguresProvider);
    final bool full = ref.watch(reportsFullProvider);
    final DateTime now = AppClock.now();
    final ReportRange current = ReportRange(
        period: range.period,
        year: now.year,
        sub: ReportPeriods.defaultSub(range.period, now));

    bool open(ReportRange r) {
      if (r.year > now.year ||
          (r.year == current.year && r.sub > current.sub)) {
        return false; // still to come
      }
      if (full) return r.year >= 2000;
      return r.period == ReportPeriod.monthly &&
          r.year == now.year &&
          freeReportMonths(now).contains(r.sub);
    }

    void go(ReportRange r) {
      ref.read(selectedReportSubProvider.notifier).state = r.sub;
      ref.read(selectedYearProvider.notifier).state = r.year;
    }

    final ReportRange before = range.previous;
    final ReportRange after = _next(range);
    final bool canBack = open(before);
    final bool canForward = open(after);
    // "December 2026", "Q4 2026", "2026": the period itself, without the
    // report's length (the chips say that).
    final String label = range.period == ReportPeriod.yearly
        ? '${range.year}'
        : ReportDocument.periodText(f, l, appLangOf(context))
            .split(' — ')
            .last
            .replaceAll(' · ', ' ');

    Widget arrow(IconData icon, bool enabled, VoidCallback onTap,
            {required bool lockedByPlan}) =>
        IconButton.filledTonal(
          onPressed: enabled
              ? onTap
              : (lockedByPlan
                  ? () => PlanLimits.allow(context, Feature.advancedReports)
                  : null),
          icon: Icon(icon),
          style: IconButton.styleFrom(
            backgroundColor: c.surfaceMuted,
            foregroundColor: enabled ? c.textPrimary : c.textFaint,
          ),
        );

    final bool rtl = Directionality.of(context) == TextDirection.rtl;
    // Earlier is on the reading-start side in every language.
    return Row(
      children: <Widget>[
        arrow(rtl ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
            canBack, () => go(before),
            lockedByPlan: !full && !canBack),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Text(
              label,
              key: ValueKey<String>(label),
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        ),
        arrow(rtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            canForward, () => go(after),
            lockedByPlan: false),
      ],
    );
  }
}

/// The period at a glance, above the report: income, expenses, net.
class _SummaryStrip extends ConsumerWidget {
  const _SummaryStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final ReportFigures f = ref.watch(reportFiguresProvider);
    final bool masked = MoneyPrivacy.maybeOf(context)?.masked ?? false;

    Widget cell(String label, Money m, Color color) => Expanded(
          child: Column(
            children: <Widget>[
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodySmall?.copyWith(color: c.textMuted)),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                    ltr(masked ? MoneyPrivacy.mask : MoneyFormatter.format(m)),
                    style: t.titleMedium?.copyWith(
                        color: color, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        );

    return GlassCard(
      child: Row(
        children: <Widget>[
          cell(l.kpiTotalIncome, f.summary.income, c.income),
          Container(width: 1, height: 36, color: c.border),
          cell(l.kpiTotalExpenses, f.summary.expense, c.expense),
          Container(width: 1, height: 36, color: c.border),
          cell(l.kpiNetProfit, f.summary.net,
              f.summary.net.minorUnits < 0 ? c.expense : c.brand),
        ],
      ),
    );
  }
}

/// The report itself, page by page, exactly as it will be exported (the
/// same layout path). Redrawn a moment after the period settles; a tap on a
/// page opens it full size, with download and share.
class _ReportPreview extends ConsumerStatefulWidget {
  const _ReportPreview();

  @override
  ConsumerState<_ReportPreview> createState() => _ReportPreviewState();
}

class _ReportPreviewState extends ConsumerState<_ReportPreview> {
  final List<Uint8List> _pages = <Uint8List>[];
  Uint8List? _pdf;
  String? _shown;
  bool _busy = false;
  bool _failed = false;
  int _run = 0;
  Timer? _settle;
  StreamSubscription<Uint8List>? _sub;

  @override
  void dispose() {
    _settle?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  /// What the preview depends on: the period and its figures, and the
  /// language the report is set in.
  String _keyOf(ReportFigures f, Locale locale) =>
      '${f.range}|${f.summary.income.minorUnits}|${f.summary.expense.minorUnits}'
      '|${f.summary.count}|$locale';

  void _schedule(ReportFigures f) {
    _settle?.cancel();
    // Stepping through periods quickly draws only where it stops.
    _settle = Timer(const Duration(milliseconds: 350), () => _draw(f));
  }

  Future<void> _draw(ReportFigures f) async {
    final int run = ++_run;
    final AppLang ui = appLangOf(context);
    // Some scripts can't be set in the PDF: those reports are in English,
    // as the export makes them.
    final AppLang lang = ui.pdfInEnglish ? AppLang.en : ui;
    final AppLocalizations l = lang == ui
        ? AppLocalizations.of(context)
        : lookupAppLocalizations(const Locale('en'));
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final Uint8List pdf =
          await ReportPdfMaker.bytes(
              figures: f,
              l: l,
              lang: lang,
              // The comparison with the period before is PRO.
              compare:
                  ref.read(featureGateProvider(Feature.performanceFull)).allowed);
      if (!mounted || run != _run) return;
      final List<Uint8List> pages = <Uint8List>[];
      await _sub?.cancel();
      final Completer<void> done = Completer<void>();
      _sub = pdfPagesPng(pdf, scale: 1.6).listen(
        (Uint8List png) => pages.add(png),
        onError: (Object _) {
          if (!done.isCompleted) done.completeError('render');
        },
        onDone: () {
          if (!done.isCompleted) done.complete();
        },
        cancelOnError: true,
      );
      await done.future.timeout(const Duration(seconds: 25));
      if (!mounted || run != _run) return;
      setState(() {
        _pdf = pdf;
        _pages
          ..clear()
          ..addAll(pages);
        _busy = false;
        _failed = pages.isEmpty;
      });
    } catch (_) {
      if (!mounted || run != _run) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  void _open() {
    final Uint8List? pdf = _pdf;
    if (pdf == null) return;
    final int year = ref.read(reportFiguresProvider).range.year;
    ReportPdfPreviewPage.open(context,
        bytes: pdf, fileName: 'DGOTIX-Analytics-$year.pdf');
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final ReportFigures f = ref.watch(reportFiguresProvider);
    final String key = _keyOf(f, Localizations.localeOf(context));
    if (key != _shown) {
      _shown = key;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _schedule(f);
      });
    }

    final Widget body;
    if (_pages.isEmpty) {
      body = SizedBox(
        height: 360,
        child: Center(
          child: _failed
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.picture_as_pdf_outlined,
                        size: 48, color: c.textFaint),
                    const SizedBox(height: DsSpacing.sm),
                    Text(l.reportPreviewTitle,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: c.textMuted)),
                  ],
                )
              : const CircularProgressIndicator(),
        ),
      );
    } else {
      body = Column(
        children: <Widget>[
          for (int i = 0; i < _pages.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: DsSpacing.md),
            // A sheet of paper: white, a soft shadow, A4 proportions.
            GestureDetector(
              onTap: _open,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.memory(_pages[i],
                    fit: BoxFit.fitWidth, gaplessPlayback: true),
              ),
            ),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(Icons.description_outlined, size: 18, color: c.textMuted),
            const SizedBox(width: DsSpacing.xs),
            Expanded(
              child: Text(l.reportPreviewTitle,
                  style: Theme.of(context)
                      .textTheme
                      .titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ),
            if (_busy && _pages.isNotEmpty) ...<Widget>[
              const SizedBox(width: DsSpacing.sm),
              const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2)),
            ],
          ],
        ),
        const SizedBox(height: DsSpacing.sm),
        // While a new period is drawn, the old pages fade a little.
        AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: _busy && _pages.isNotEmpty ? 0.45 : 1,
          child: body,
        ),
      ],
    );
  }
}

/// Phones: one button that makes the report for the chosen period and opens
/// it full screen (pages, download and share), instead of drawing it on the
/// page every time the period changes.
class _OpenReportButton extends ConsumerStatefulWidget {
  const _OpenReportButton();

  @override
  ConsumerState<_OpenReportButton> createState() => _OpenReportButtonState();
}

class _OpenReportButtonState extends ConsumerState<_OpenReportButton> {
  bool _busy = false;

  Future<void> _open() async {
    if (_busy) return;
    final ReportFigures f = ref.read(reportFiguresProvider);
    final AppLang ui = appLangOf(context);
    // Some scripts can't be set in the PDF: those reports are in English,
    // as the export makes them.
    final AppLang lang = ui.pdfInEnglish ? AppLang.en : ui;
    final AppLocalizations l = lang == ui
        ? AppLocalizations.of(context)
        : lookupAppLocalizations(const Locale('en'));
    setState(() => _busy = true);
    try {
      final Uint8List pdf = await ReportPdfMaker.bytes(
          figures: f,
          l: l,
          lang: lang,
          // The comparison with the period before is PRO.
          compare:
              ref.read(featureGateProvider(Feature.performanceFull)).allowed);
      if (!mounted) return;
      await ReportPdfPreviewPage.open(context,
          bytes: pdf, fileName: 'DGOTIX-Analytics-${f.range.year}.pdf');
    } catch (_) {
      // Nothing to open; the button is ready for another try.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    return SizedBox(
      height: 52,
      child: OutlinedButton.icon(
        onPressed: _busy ? null : _open,
        style: OutlinedButton.styleFrom(
          foregroundColor: c.brand,
          side: BorderSide(color: c.brand.withValues(alpha: 0.45)),
          shape: RoundedRectangleBorder(borderRadius: DsRadius.brLg),
        ),
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: _busy
              ? const SizedBox(
                  key: ValueKey<String>('busy'),
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.description_outlined,
                  key: ValueKey<String>('idle')),
        ),
        label: Text(l.reportOpenFull,
            style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }
}

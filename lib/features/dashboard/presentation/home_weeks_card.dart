import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;

import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/core/l10n/month_names.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/components/money_privacy.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/design_system/tokens/ds_typography.dart';
import 'package:smartbudget/features/dashboard/application/dashboard_controller.dart';
import 'package:smartbudget/features/dashboard/domain/month_weeks.dart';
import 'package:smartbudget/features/ramadan/application/ramadan_controller.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The month picked in the top bar as four weeks of spending, one line each.
/// A tap on a week opens it in place: its dates, how many entries, its three
/// biggest categories and the way to its entries. One budget only (the
/// month's): the weeks have no limit of their own, they only show where the
/// month's money went. They add up to the month's expenses on the home card.
class HomeWeeksCard extends ConsumerStatefulWidget {
  const HomeWeeksCard({super.key});

  @override
  ConsumerState<HomeWeeksCard> createState() => _HomeWeeksCardState();
}

class _HomeWeeksCardState extends ConsumerState<HomeWeeksCard> {
  int? _open;

  @override
  Widget build(BuildContext context) {
    if (ref.watch(dashboardScopeProvider) != DashboardScope.month) {
      return const SizedBox.shrink();
    }
    final int year = ref.watch(selectedYearProvider);
    final int month = ref.watch(selectedMonthProvider).clamp(1, 12);
    // During Ramadan its own weeks are followed instead.
    if (ref.watch(ramadanReplacesWeeksProvider((year: year, month: month)))) {
      return const SizedBox.shrink();
    }
    final String currency = ref.watch(baseCurrencyProvider);
    final List<MonthWeek> weeks = MonthWeeks.of(
      monthTxns: ref.watch(monthTransactionsProvider),
      year: year,
      month: month,
      currency: currency,
      today: AppClock.now(),
    );
    if (weeks.every((MonthWeek w) => w.spentMinor == 0)) {
      return const SizedBox.shrink();
    }

    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLang lang = appLangOf(context);
    final Locale locale = Localizations.localeOf(context);
    final bool masked = MoneyPrivacy.maybeOf(context)?.masked ?? false;
    String money(int minor) =>
        masked ? MoneyPrivacy.mask : MoneyFormatter.format(Money(minor, currency));
    final MonthWeek? top = MonthWeeks.heaviest(weeks);
    final int most = weeks
        .map((MonthWeek w) => w.spentMinor)
        .reduce((int a, int b) => a > b ? a : b);

    Widget week(MonthWeek w) {
      final bool open = _open == w.number;
      final bool heavy = top != null && identical(w, top);
      final Color bar = w.current
          ? c.brand
          : (heavy ? c.warning : c.textFaint.withValues(alpha: 0.55));
      final Color figure =
          w.current ? c.brand : (heavy ? c.warning : c.textPrimary);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => setState(() => _open = open ? null : w.number),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 48,
                    child: Text(
                        w.current ? l.homeWeekNow : l.homeWeekLabel(w.number),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.labelMedium?.copyWith(
                            color: w.current ? c.brand : c.textMuted,
                            fontWeight:
                                w.current ? FontWeight.w700 : FontWeight.w500)),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: SizedBox(
                        height: 10,
                        child: Stack(
                          children: <Widget>[
                            Positioned.fill(
                                child: ColoredBox(color: c.surfaceMuted)),
                            FractionallySizedBox(
                              alignment: AlignmentDirectional.centerStart,
                              heightFactor: 1,
                              widthFactor: most == 0
                                  ? 0
                                  : (w.spentMinor / most).clamp(0.0, 1.0),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                    color: bar,
                                    borderRadius: BorderRadius.circular(99)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: DsSpacing.md),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 72),
                    child: Text(ltr(money(w.spentMinor)),
                        textAlign: TextAlign.end,
                        style: DsTypography.mono(
                                t.bodyMedium ?? const TextStyle())
                            .copyWith(
                                color: figure, fontWeight: FontWeight.w600)),
                  ),
                  Icon(
                      open
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: c.textFaint),
                ],
              ),
            ),
          ),
          if (open) _WeekDetails(
            week: w,
            range: '${shortDayText(locale, w.first)} – '
                '${shortDayText(locale, w.last)}',
            lang: lang,
            money: money,
          ),
        ],
      );
    }

    final List<CategoryTotal> topCats = top?.categories ?? const <CategoryTotal>[];
    // Its own space below, so nothing is left when it is hidden.
    return Padding(
      padding: const EdgeInsets.only(bottom: DsSpacing.gridGap),
      child: GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(l.homeWeeksTitle(MonthNames.full(lang: lang)[month - 1]),
              style: t.titleSmall?.copyWith(
                  color: c.textPrimary, fontWeight: FontWeight.w700)),
          const SizedBox(height: DsSpacing.xs),
          for (final MonthWeek w in weeks) week(w),
          if (top != null && topCats.isNotEmpty) ...<Widget>[
            const SizedBox(height: DsSpacing.xs),
            Divider(height: 1, color: c.border),
            const SizedBox(height: DsSpacing.sm),
            Text(
                l.homeWeeksHeaviest(top.number, ltr(money(top.spentMinor)),
                    Catalog.label(topCats.first.category, lang: lang)),
                style: t.bodySmall?.copyWith(color: c.textMuted)),
          ],
        ],
      ),
      ),
    );
  }
}

class _WeekDetails extends StatelessWidget {
  const _WeekDetails({
    required this.week,
    required this.range,
    required this.lang,
    required this.money,
  });

  final MonthWeek week;
  final String range;
  final AppLang lang;
  final String Function(int minor) money;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final DateFormat iso = DateFormat('yyyy-MM-dd');
    return Container(
      margin: const EdgeInsets.only(bottom: DsSpacing.sm),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('$range · ${l.homeWeekEntries(week.count)}',
              style: t.labelMedium?.copyWith(color: c.textMuted)),
          const SizedBox(height: 6),
          for (final CategoryTotal x in week.categories.take(3))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(Catalog.label(x.category, lang: lang),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall?.copyWith(color: c.textPrimary)),
                  ),
                  Text(ltr(money(x.amount.minorUnits)),
                      style: DsTypography.mono(t.bodySmall ?? const TextStyle())
                          .copyWith(color: c.textPrimary)),
                ],
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: c.brand,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => context.go('/expenses?from='
                  '${iso.format(week.first)}&to=${iso.format(week.last)}'),
              child: Text(l.homeWeekSeeEntries),
            ),
          ),
        ],
      ),
    );
  }
}

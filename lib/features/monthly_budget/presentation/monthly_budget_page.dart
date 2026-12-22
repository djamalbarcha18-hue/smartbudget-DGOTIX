import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/core/budget/budget_alert.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/budget/domain/budget_pace.dart';
import 'package:smartbudget/core/money/amount_input.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/design_system/components/budget_progress_bar.dart';
import 'package:smartbudget/design_system/components/currency_suffix.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/motion/ds_counting_text.dart';
import 'package:smartbudget/design_system/components/kpi_card.dart';
import 'package:smartbudget/design_system/components/kpi_grid.dart';
import 'package:smartbudget/design_system/components/latin_digits_formatter.dart';
import 'package:smartbudget/design_system/icons/sb_icons.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/analytics/application/alerts_controller.dart';
import 'package:smartbudget/features/budget/application/budget_controller.dart';
import 'package:smartbudget/features/budget/application/budget_month_view.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_plan.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_text.dart';
import 'package:smartbudget/features/salary_split/presentation/salary_split_card.dart';
import 'package:smartbudget/features/transactions/application/custom_categories_controller.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/transactions/presentation/transactions_list.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';
import 'package:smartbudget/features/budget/domain/budget_target.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/design_system/components/ds_skeleton.dart';
import 'package:smartbudget/features/sync/application/data_loading.dart';
import 'package:smartbudget/features/sync/presentation/page_skeleton.dart';
import 'package:smartbudget/features/smart_guide/domain/smart_guide.dart';
import 'package:smartbudget/features/smart_guide/presentation/smart_guide_target.dart';

/// Monthly Budget: one screen with year + month selectors — not 12 pages.
class MonthlyBudgetPage extends ConsumerWidget {
  const MonthlyBudgetPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final FinanceSummary summary = ref.watch(monthlySummaryProvider);
    final List<Transaction> monthTxns = ref.watch(monthTransactionsProvider);
    final bool hasData = summary.count > 0;
    final bool waiting = awaitingData(ref.watch(transactionsProvider),
        cloudPending: ref.watch(firstCloudCopyPendingProvider));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(DsSpacing.pageGutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(l.pageMonthlyBudget,
              style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(color: context.dsColors.onPage)),
          const SizedBox(height: DsSpacing.xl),
          DsShimmerScope(
            child: KpiGrid(
              children: <Widget>[
                _kpi(l.kpiTotalIncome, hasData ? MoneyFormatter.format(summary.income) : null, c.income, Icons.south_west_outlined, loading: waiting, count: hasData ? DsCount.money(summary.income) : null),
                _kpi(l.kpiTotalExpenses, hasData ? MoneyFormatter.format(summary.expense) : null, c.expense, Icons.north_east_outlined, loading: waiting, count: hasData ? DsCount.money(summary.expense) : null),
                _kpi(l.kpiNetProfit, hasData ? MoneyFormatter.format(summary.net) : null, c.net, null, iconChild: const Icon(SbIcons.moneyBox), loading: waiting, count: hasData ? DsCount.money(summary.net) : null),
                _kpi(l.kpiSavingsRate, hasData ? MoneyFormatter.percent(summary.savingsRate) : null, c.saving, null, iconChild: const Icon(SbIcons.moneyBox), loading: waiting, count: hasData ? DsCount.percent(summary.savingsRate) : null),
              ],
            ),
          ),
          const SizedBox(height: DsSpacing.xxl),
          const SalarySplitCard(),
          const SizedBox(height: DsSpacing.lg),
          const SmartGuideTarget(
            anchor: GuideAnchor.budgetSection,
            child: _BudgetSection(),
          ),
          const SizedBox(height: DsSpacing.xxl),
          Text(l.monthTransactions,
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: DsSpacing.md),
          if (waiting)
            const PageSkeleton(
              child: DsSkeletonList(count: 4, gap: DsSpacing.sm, framed: true),
            )
          else if (monthTxns.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DsSpacing.xxl),
              child: Center(
                child: Text(l.emptyTransactionsMessage,
                    style: Theme.of(context).textTheme.bodySmall),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: monthTxns.length,
              separatorBuilder: (_, __) => const SizedBox(height: DsSpacing.sm),
              itemBuilder: (BuildContext context, int i) =>
                  TransactionTile(txn: monthTxns[i]),
            ),
        ],
      ),
    );
  }

  Widget _kpi(String label, String? value, Color accent, IconData? icon,
          {Widget? iconChild, bool loading = false, DsCount? count}) =>
      KpiCard(
          label: label,
          count: count,
          value: value,
          accent: accent,
          icon: icon,
          iconChild: iconChild,
          loading: loading);
}

/// Planned (budget) vs actual per expense category for the selected month.
class _BudgetSection extends ConsumerWidget {
  const _BudgetSection();

  /// How many of the first categories always show.
  static const int _everyday = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final String currency = ref.watch(baseCurrencyProvider);
    final Map<String, Money> planned = ref.watch(budgetPlannedViewProvider);
    final List<CategoryTotal> actualList = ref.watch(budgetActualViewProvider);
    // Ramadan's own line, for the months it falls in (see budget_month_view).
    final RamadanMonth? ramadan = ref.watch(budgetRamadanMonthProvider);
    final Map<String, int> actual = <String, int>{
      for (final CategoryTotal t in actualList) t.category: t.amount.minorUnits,
    };
    final AlertFocus? focus = ref.watch(alertFocusProvider);
    final String? focusCategory =
        (focus != null && focus.route == '/budget') ? focus.key : null;

    // What matters this month shows: categories with a budget or spending,
    // and the everyday ones (the list starts with them); the rest wait
    // folded, so a newcomer isn't met by every category at once.
    final List<String> all =
        ref.watch(categoriesForProvider(TransactionType.expense));
    bool inUse(String cat) =>
        (planned[cat]?.minorUnits ?? 0) > 0 ||
        (actual[cat] ?? 0) > 0 ||
        cat == focusCategory;
    final List<String> shown = <String>[
      for (int i = 0; i < all.length; i++)
        if (i < _everyday || inUse(all[i])) all[i],
    ];
    final List<String> more = <String>[
      for (final String cat in all)
        if (!shown.contains(cat)) cat,
    ];
    // "Today" on the bars of steady day-to-day categories, this month only.
    final double? pace = BudgetPace.monthElapsed(
        ref.watch(selectedYearProvider),
        ref.watch(selectedMonthProvider),
        AppClock.now());
    double? paceFor(String cat) =>
        Catalog.steadySpending.contains(cat) ? pace : null;
    bool marked(String cat) {
      final int p = planned[cat]?.minorUnits ?? 0;
      return paceFor(cat) != null &&
          p > 0 &&
          BudgetAlert.of(actual[cat] ?? 0, p) != BudgetAlertLevel.exceeded;
    }

    Widget row(String cat) => _BudgetRow(
          category: cat,
          plannedMinor: planned[cat]?.minorUnits ?? 0,
          actualMinor: actual[cat] ?? 0,
          currency: currency,
          pace: paceFor(cat),
          highlighted: focusCategory == cat,
        );

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(l.plannedVsActual,
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: DsSpacing.xs),
          Text(l.plannedVsActualHint,
              style: Theme.of(context).textTheme.bodySmall),
          // Explains the small "today" mark, only when one is on screen.
          if (shown.any(marked)) ...<Widget>[
            const SizedBox(height: DsSpacing.xs),
            Text(l.budgetPaceHint,
                style: Theme.of(context).textTheme.labelSmall),
          ],
          const SizedBox(height: DsSpacing.lg),
          if (ramadan != null)
            _BudgetRow(
              category: RamadanMonth.budgetKey,
              label: RamadanText(appLangOf(context)).title,
              caption: RamadanText(appLangOf(context)).monthLine,
              plannedMinor: ramadan.planned,
              actualMinor: ramadan.spent,
              currency: currency,
              onOpen: () => context.push('/ramadan'),
            ),
          for (final String cat in shown) row(cat),
          if (more.isNotEmpty)
            Theme(
              data:
                  Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: EdgeInsets.zero,
                title: Text(l.budgetMoreCategories(more.length),
                    style: Theme.of(context).textTheme.titleSmall),
                children: <Widget>[for (final String cat in more) row(cat)],
              ),
            ),
        ],
      ),
    );
  }
}

class _BudgetRow extends ConsumerWidget {
  const _BudgetRow({
    required this.category,
    required this.plannedMinor,
    required this.actualMinor,
    required this.currency,
    this.pace,
    this.highlighted = false,
    this.label,
    this.caption,
    this.onOpen,
  });

  /// A line that isn't a category (Ramadan): its own name, a line under it,
  /// and a tap that opens its page instead of setting a budget.
  final String? label;
  final String? caption;
  final VoidCallback? onOpen;

  final String category;
  final int plannedMinor;
  final int actualMinor;
  final String currency;
  final double? pace;
  final bool highlighted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final bool over = plannedMinor > 0 && actualMinor > plannedMinor;
    // How far over, so 101% and 300% don't read the same ("+35%").
    final int? overPct = BudgetAlert.overPercent(actualMinor, plannedMinor);
    final String catLabel =
        label ?? Catalog.label(category, lang: appLangOf(context));

    return Padding(
      padding: const EdgeInsets.only(bottom: DsSpacing.md),
      child: InkWell(
        // The whole Ramadan line opens its page.
        onTap: onOpen,
        borderRadius: DsRadius.brMd,
        child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: highlighted
            ? const EdgeInsets.all(DsSpacing.sm)
            : EdgeInsets.zero,
        decoration: BoxDecoration(
          color: highlighted ? c.brand.withValues(alpha: 0.08) : null,
          borderRadius: DsRadius.brMd,
          border: highlighted
              ? Border.all(color: c.brand.withValues(alpha: 0.6))
              : null,
        ),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(catLabel,
                    style: Theme.of(context).textTheme.bodyMedium,
                    overflow: TextOverflow.ellipsis),
              ),
              Text(
                MoneyFormatter.format(Money(actualMinor, currency)),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: over ? c.expense : c.textPrimary,
                    ),
              ),
              if (overPct != null) ...<Widget>[
                const SizedBox(width: 4),
                Text(
                  '+$overPct%',
                  // Figures read left-to-right even in Arabic.
                  textDirection: TextDirection.ltr,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: c.expense,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
              Text('  /  ', style: Theme.of(context).textTheme.labelSmall),
              InkWell(
                onTap: onOpen ?? () => _setPlanned(context, ref, l),
                borderRadius: DsRadius.brSm,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        plannedMinor == 0
                            ? l.setBudget
                            : MoneyFormatter.format(
                                Money(plannedMinor, currency)),
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: c.brand,
                            ),
                      ),
                      const SizedBox(width: 3),
                      Icon(
                          onOpen == null
                              ? Icons.edit_outlined
                              : Icons.chevron_right_rounded,
                          size: onOpen == null ? 13 : 16,
                          color: c.brand),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          // Colour follows the shared budget alert levels (green → amber →
          // red, a deeper red only once over, with a notch where the budget
          // ended); a small mark shows today on steady categories.
          BudgetProgressBar(
              spent: actualMinor, budget: plannedMinor, pace: pace),
          if (caption != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(caption!,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: c.textMuted)),
          ],
        ],
        ),
      ),
      ),
    );
  }

  Future<void> _setPlanned(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
  ) async {
    final int year = ref.read(selectedYearProvider);
    final int month = ref.read(selectedMonthProvider);
    // A budget for one more category counts toward the plan's limit.
    if (plannedMinor == 0 &&
        !PlanLimits.allowAdd(
            context,
            Feature.categoryBudgets,
            (ProviderContainer c) =>
                (c.read(budgetsProvider).valueOrNull ?? const <BudgetTarget>[])
                    .where((BudgetTarget b) =>
                        b.year == year &&
                        b.month == month &&
                        b.planned.minorUnits > 0)
                    .length)) {
      return;
    }
    final TextEditingController ctrl = TextEditingController(
      text: plannedMinor == 0
          ? ''
          : AmountInput.text(Money(plannedMinor, currency).asDouble),
    );
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text('${l.setBudget} · ${Catalog.label(category, lang: appLangOf(context))}'),
        content: TextField(
          inputFormatters: LatinDigitsFormatter.only,
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
              labelText: l.fieldAmount,
              suffixIcon: CurrencySuffix(currency)),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l.save),
          ),
        ],
      ),
    );
    if (ok == true) {
      final double n =
          AmountInput.parse(ctrl.text) ?? 0;
      await ref.read(budgetActionsProvider).setPlanned(
            year: year,
            month: month,
            category: category,
            amount: n,
          );
    }
    ctrl.dispose();
  }
}

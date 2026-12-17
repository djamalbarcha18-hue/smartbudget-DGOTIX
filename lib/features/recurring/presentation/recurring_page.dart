import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/core/money/amount_input.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/design_system/components/ds_badge.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/ds_states.dart';
import 'package:smartbudget/design_system/components/ds_text_field.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/tokens/ds_breakpoints.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/recurring/application/recurring_controller.dart';
import 'package:smartbudget/features/recurring/domain/recurrence_engine.dart';
import 'package:smartbudget/features/recurring/domain/recurring_rule.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/transactions/presentation/transaction_editor_sheet.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/design_system/components/ds_skeleton.dart';
import 'package:smartbudget/features/sync/presentation/page_skeleton.dart';
import 'package:smartbudget/features/subscriptions/presentation/subscriptions_tab.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/core/text/ltr.dart';

/// "Subscriptions & recurring": subscriptions to be reminded of before they
/// are charged, and the recurring transactions (salary, rent…). One menu item
/// for both, so there are not two pages that look alike.
class RecurringPage extends StatelessWidget {
  const RecurringPage({super.key, this.initialTab = 0});

  /// 0 = subscriptions, 1 = recurring transactions.
  final int initialTab;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: Column(
        children: <Widget>[
          TabBar(
            labelColor: c.textPrimary,
            unselectedLabelColor: c.textMuted,
            indicatorColor: c.brand,
            tabs: <Widget>[
              Tab(text: l.featSubscriptions),
              Tab(text: l.navRecurring),
            ],
          ),
          const Expanded(
            child: TabBarView(
              children: <Widget>[
                SubscriptionsTab(),
                _RecurringRulesTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Lists the user's recurring transactions with their next date and lets them
/// pause, resume, edit or stop each one. Subscriptions' rules are in the
/// other tab.
class _RecurringRulesTab extends ConsumerWidget {
  const _RecurringRulesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final TextTheme t = Theme.of(context).textTheme;
    final DsColors c = context.dsColors;
    final AsyncValue<List<RecurringRule>> async =
        ref.watch(recurringRulesProvider);

    final List<Widget> addButtons = <Widget>[
      DsButton(
        label: l.addIncome,
        icon: Icons.south_west_rounded,
        variant: DsButtonVariant.secondary,
        onPressed: () => _addRecurring(context, TransactionType.income),
      ),
      DsButton(
        label: l.addExpense,
        icon: Icons.north_east_rounded,
        onPressed: () => _addRecurring(context, TransactionType.expense),
      ),
    ];

    return AsyncListBody<RecurringRule>(
      value: async,
      onRetry: () => ref.invalidate(recurringRulesProvider),
      skeleton: const Padding(padding: EdgeInsets.all(DsSpacing.pageGutter), child: DsSkeletonList(count: 6, gap: DsSpacing.sm, framed: true)),
      data: (List<RecurringRule> all) {
        final List<RecurringRule> rules = <RecurringRule>[
          for (final RecurringRule r in all)
            if (!r.isSubscription) r,
        ];
        return ListView(
        padding: const EdgeInsets.all(DsSpacing.pageGutter),
        children: <Widget>[
          if (context.isMobile) ...<Widget>[
            Text(l.navRecurring, style: t.headlineSmall
            ?.copyWith(color: context.dsColors.onPage)),
            const SizedBox(height: DsSpacing.md),
            Wrap(
                spacing: DsSpacing.sm,
                runSpacing: DsSpacing.sm,
                children: addButtons),
          ] else
            Row(
              children: <Widget>[
                Expanded(child: Text(l.navRecurring, style: t.headlineSmall
            ?.copyWith(color: context.dsColors.onPage))),
                for (final Widget b in addButtons) ...<Widget>[
                  b,
                  const SizedBox(width: DsSpacing.sm),
                ],
              ],
            ),
          const SizedBox(height: DsSpacing.sm),
          Text(l.recurringIntro,
              style: t.bodyMedium?.copyWith(color: c.onPageMuted)),
          const SizedBox(height: DsSpacing.lg),
          if (rules.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: DsSpacing.xl),
              child: DsEmpty(
                title: l.navRecurring,
                message: l.recurringEmpty,
                icon: Icons.event_repeat_outlined,
              ),
            )
          else ...<Widget>[
            for (final PendingOccurrence p in ref
                .watch(pendingRecurringProvider)
                .where((PendingOccurrence q) => !q.rule.isSubscription)) ...<Widget>[
              _PendingCard(pending: p),
              const SizedBox(height: DsSpacing.md),
            ],
            _Totals(rules: rules),
            const SizedBox(height: DsSpacing.lg),
            for (final RecurringRule r in rules) ...<Widget>[
              _RuleCard(rule: r),
              const SizedBox(height: DsSpacing.md),
            ],
          ],
        ],
      );
      },
    );
  }
}

class _Totals extends ConsumerWidget {
  const _Totals({required this.rules});
  final List<RecurringRule> rules;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final String currency = ref.watch(baseCurrencyProvider);
    final Money income =
        RecurrenceEngine.monthlyTotal(rules, TransactionType.income, currency);
    final Money expense =
        RecurrenceEngine.monthlyTotal(rules, TransactionType.expense, currency);
    final Money expected = RecurrenceEngine.monthlyTotal(
        rules, TransactionType.income, currency,
        variable: true);

    Widget tile(String label, Money m, Color color) => Expanded(
          child: GlassCard(
            accent: color,
            tintBorder: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(label, style: t.labelMedium?.copyWith(color: c.textMuted)),
                const SizedBox(height: DsSpacing.xs),
                Text(MoneyFormatter.format(m),
                    style: t.titleLarge
                        ?.copyWith(color: color, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            tile(l.recurringMonthlyIncome, income, c.income),
            const SizedBox(width: DsSpacing.md),
            tile(l.recurringMonthlyExpense, expense, c.expense),
          ],
        ),
        if (expected.minorUnits > 0) ...<Widget>[
          const SizedBox(height: DsSpacing.sm),
          Text(l.recurringExpectedIncome(MoneyFormatter.format(expected)),
              style: t.labelMedium?.copyWith(color: c.income)),
        ],
        const SizedBox(height: DsSpacing.sm),
        Text(l.recurringMonthlyNote,
            style: t.labelSmall?.copyWith(color: c.textFaint)),
      ],
    );
  }
}

class _RuleCard extends ConsumerWidget {
  const _RuleCard({required this.rule});
  final RecurringRule rule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLang lang = appLangOf(context);
    final Color accent = rule.isIncome ? c.income : c.expense;
    final String category = Catalog.label(rule.category, lang: lang);
    final String title = rule.description.isEmpty ? category : rule.description;
    final String next = isoDate(RecurrenceEngine.nextOccurrence(rule));
    final RecurringActions actions = ref.read(recurringActionsProvider);

    return GlassCard(
      padding: const EdgeInsets.symmetric(
          horizontal: DsSpacing.md, vertical: DsSpacing.md),
      child: Row(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: rule.active ? 0.14 : 0.06),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.event_repeat_outlined,
                color: rule.active ? accent : c.textFaint, size: 18),
          ),
          const SizedBox(width: DsSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title,
                    style: t.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text('${repeatLabel(l, rule.frequency)} · $category',
                    style: t.labelSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                if (rule.active)
                  Text(l.recurringNext(next),
                      style: t.labelSmall?.copyWith(color: c.textMuted))
                else
                  DsBadge(label: l.recurringPaused, tone: DsBadgeTone.warning),
                if (rule.variableAmount) ...<Widget>[
                  const SizedBox(height: 4),
                  DsBadge(
                      label: l.recurringVariableBadge, tone: DsBadgeTone.brand),
                ],
              ],
            ),
          ),
          const SizedBox(width: DsSpacing.sm),
          // Shrinks a long amount instead of overflowing on narrow screens.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                ltr('${rule.isIncome ? '+' : '−'} '
                    '${rule.variableAmount ? '≈ ' : ''}'
                    '${MoneyFormatter.format(rule.amount)}'),
                style: t.titleSmall?.copyWith(
                  color: rule.active ? accent : c.textFaint,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, size: 18, color: c.textFaint),
            color: c.bgElevated,
            onSelected: (String v) async {
              switch (v) {
                case 'edit':
                  await _RuleEditDialog.show(context, rule);
                case 'pause':
                  await actions.pause(rule);
                case 'resume':
                  await actions.resume(rule);
                case 'stop':
                  if (await _confirmStop(context, l)) {
                    await actions.stop(rule);
                  }
              }
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              PopupMenuItem<String>(value: 'edit', child: Text(l.edit)),
              if (rule.active)
                PopupMenuItem<String>(
                    value: 'pause', child: Text(l.recurringPause))
              else
                PopupMenuItem<String>(
                    value: 'resume', child: Text(l.recurringResume)),
              PopupMenuItem<String>(
                  value: 'stop', child: Text(l.recurringStop)),
            ],
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmStop(BuildContext context, AppLocalizations l) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l.recurringStopTitle),
        content: Text(l.recurringStopBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l.recurringStop),
          ),
        ],
      ),
    );
    return ok == true;
  }
}

/// A variable-amount occurrence that fell due: enter what was actually
/// received or paid, or mark it as not paid this time.
class _PendingCard extends ConsumerWidget {
  const _PendingCard({required this.pending});
  final PendingOccurrence pending;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLang lang = appLangOf(context);
    final RecurringRule rule = pending.rule;
    final String category = Catalog.label(rule.category, lang: lang);
    final String title = rule.description.isEmpty ? category : rule.description;
    return GlassCard(
      accent: c.warning,
      tintBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.edit_calendar_outlined, size: 20, color: c.warning),
              const SizedBox(width: DsSpacing.sm),
              Expanded(
                child: Text(l.recurringAwaitTitle,
                    style: t.labelMedium?.copyWith(color: c.warning)),
              ),
            ],
          ),
          const SizedBox(height: DsSpacing.sm),
          Text(title, style: t.titleSmall),
          const SizedBox(height: 2),
          Text(
            '${l.recurringAwaitDue(isoDate(pending.date))} · '
            '${l.recurringLastAmount(MoneyFormatter.format(rule.amount))}',
            style: t.labelSmall?.copyWith(color: c.textMuted),
          ),
          if (pending.more > 0) ...<Widget>[
            const SizedBox(height: 2),
            Text(l.recurringAwaitMore(pending.more),
                style: t.labelSmall?.copyWith(color: c.textFaint)),
          ],
          const SizedBox(height: DsSpacing.md),
          Wrap(
            spacing: DsSpacing.sm,
            runSpacing: DsSpacing.sm,
            children: <Widget>[
              DsButton(
                label: l.recurringConfirm,
                icon: rule.isIncome
                    ? Icons.south_west_rounded
                    : Icons.north_east_rounded,
                onPressed: () => _ConfirmAmountDialog.show(context, pending),
              ),
              DsButton(
                label: l.recurringSkip,
                variant: DsButtonVariant.secondary,
                onPressed: () => ref
                    .read(recurringActionsProvider)
                    .skipOccurrence(rule, pending.date),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Asks for the real amount of a variable-amount occurrence, prefilled with
/// the latest one.
class _ConfirmAmountDialog extends ConsumerStatefulWidget {
  const _ConfirmAmountDialog({required this.pending});
  final PendingOccurrence pending;

  static Future<void> show(BuildContext context, PendingOccurrence pending) =>
      showDialog<void>(
        context: context,
        builder: (_) => _ConfirmAmountDialog(pending: pending),
      );

  @override
  ConsumerState<_ConfirmAmountDialog> createState() =>
      _ConfirmAmountDialogState();
}

class _ConfirmAmountDialogState extends ConsumerState<_ConfirmAmountDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount = TextEditingController(
      text: AmountInput.text(widget.pending.rule.amount.asDouble));
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return; // a second tap while saving
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final AppLocalizations l = AppLocalizations.of(context);
    final RecurringRule rule = widget.pending.rule;
    final double amount =
        AmountInput.parse(_amount.text) ?? 0;
    await ref.read(recurringActionsProvider).confirmAmount(
          rule,
          widget.pending.date,
          Money.fromDouble(amount, rule.amount.currencyCode),
        );
    if (!mounted) return;
    Navigator.of(context).pop();
    AppNotify.success(l.recurringConfirmed);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    return AlertDialog(
      title: Text(l.recurringConfirmTitle),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              DsTextField(
                label: l.fieldAmount,
                suffixText: widget.pending.rule.amount.currencyCode,
                controller: _amount,
                prefixIcon: Icons.payments_outlined,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (String? v) {
                  final double n =
                      AmountInput.parse((v ?? '')) ??
                          0;
                  return n > 0 ? null : l.valAmountInvalid;
                },
              ),
              const SizedBox(height: DsSpacing.md),
              Text(l.recurringConfirmHint(isoDate(widget.pending.date)),
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: c.textFaint)),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        TextButton(
          onPressed: _saving ? null : _save,
          child: Text(l.save),
        ),
      ],
    );
  }
}

/// Edits the amount and description future occurrences will use.
class _RuleEditDialog extends ConsumerStatefulWidget {
  const _RuleEditDialog({required this.rule});
  final RecurringRule rule;

  static Future<void> show(BuildContext context, RecurringRule rule) =>
      showDialog<void>(
        context: context,
        builder: (_) => _RuleEditDialog(rule: rule),
      );

  @override
  ConsumerState<_RuleEditDialog> createState() => _RuleEditDialogState();
}

class _RuleEditDialogState extends ConsumerState<_RuleEditDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount =
      TextEditingController(text: AmountInput.text(widget.rule.amount.asDouble));
  late final TextEditingController _description =
      TextEditingController(text: widget.rule.description);
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return; // a second tap while saving
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final double amount =
        AmountInput.parse(_amount.text) ?? 0;
    await ref.read(recurringActionsProvider).editTemplate(
          widget.rule,
          amount: Money.fromDouble(amount, widget.rule.amount.currencyCode),
          description: _description.text.trim(),
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    return AlertDialog(
      title: Text(l.recurringEditTitle),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              DsTextField(
                label: l.fieldAmount,
                suffixText: widget.rule.amount.currencyCode,
                controller: _amount,
                prefixIcon: Icons.payments_outlined,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (String? v) {
                  final double n =
                      AmountInput.parse((v ?? '')) ??
                          0;
                  return n > 0 ? null : l.valAmountInvalid;
                },
              ),
              const SizedBox(height: DsSpacing.lg),
              DsTextField(
                label: '${l.fieldDescription} (${l.optional})',
                controller: _description,
                prefixIcon: Icons.notes_rounded,
              ),
              const SizedBox(height: DsSpacing.md),
              Text(l.recurringEditHint,
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: c.textFaint)),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        TextButton(
          onPressed: _saving ? null : _save,
          child: Text(l.save),
        ),
      ],
    );
  }
}

/// Opens the editor for a new recurring item, if the plan allows one more.
void _addRecurring(BuildContext context, TransactionType type) {
  if (!PlanLimits.allowAdd(
      context,
      Feature.recurringRules,
      (ProviderContainer c) =>
          (c.read(recurringRulesProvider).valueOrNull ?? const <RecurringRule>[])
            .where((RecurringRule r) => !r.isSubscription)
            .length)) {
    return;
  }
  TransactionEditorSheet.show(context,
      type: type, initialRepeat: RecurrenceFrequency.monthly);
}

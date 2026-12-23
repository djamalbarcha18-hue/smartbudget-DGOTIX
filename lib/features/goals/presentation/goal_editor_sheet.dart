import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/core/money/amount_input.dart';
import 'package:smartbudget/core/money/currency.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/ds_date_picker.dart';
import 'package:smartbudget/design_system/components/ds_text_field.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/goals/application/goals_controller.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/goals/domain/monthly_save.dart';
import 'package:smartbudget/features/recurring/application/recurring_controller.dart';
import 'package:smartbudget/features/recurring/domain/recurring_rule.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';

class GoalEditorSheet extends ConsumerStatefulWidget {
  const GoalEditorSheet({super.key, this.existing});
  final Goal? existing;

  static Future<void> show(BuildContext context, {Goal? existing}) async {
    if (existing == null &&
        !PlanLimits.allowAdd(context, Feature.goals,
            (ProviderContainer c) => c.read(goalsProvider).valueOrNull?.length ?? 0)) {
      return;
    }
    return showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) => GoalEditorSheet(existing: existing),
    );
  }

  @override
  ConsumerState<GoalEditorSheet> createState() => _GoalEditorSheetState();
}

class _GoalEditorSheetState extends ConsumerState<GoalEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _target;
  DateTime? _deadline;
  bool _saving = false;

  // "Remind me to save every month".
  late bool _monthly;
  late int _day;
  late final TextEditingController _monthlyAmount;

  @override
  void initState() {
    super.initState();
    final Goal? e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    _target = TextEditingController(
        text: e == null ? '' : AmountInput.text(e.target.asDouble));
    _deadline = e?.deadline;
    final MonthlySave? m = e?.monthlySave;
    _monthly = m != null;
    // Payday when a monthly salary is set up, else the 1st.
    _day = m?.day ??
        MonthlySaving.suggestedDay(ref.read(recurringRulesProvider).valueOrNull ??
            const <RecurringRule>[]);
    _monthlyAmount = TextEditingController(
        text: m?.amount == null ? '' : AmountInput.text(m!.amount!.asDouble));
    // The summary line follows what is typed.
    _target.addListener(_refresh);
    _monthlyAmount.addListener(_refresh);
  }

  void _refresh() {
    if (mounted && _monthly) setState(() {});
  }

  String get _currency =>
      widget.existing?.target.currencyCode ?? ref.read(baseCurrencyProvider);

  /// The goal as currently typed, for the monthly amount preview.
  Goal _draft() {
    final Goal? e = widget.existing;
    final String cur = _currency;
    final double typed = AmountInput.parse(_monthlyAmount.text) ?? 0;
    return Goal(
      id: e?.id ?? '',
      name: '',
      target: Money.fromDouble(AmountInput.parse(_target.text) ?? 0, cur),
      saved: e?.saved ?? Money.zero(cur),
      deadline: _deadline,
      createdAt: e?.createdAt ?? AppClock.now(),
      monthlySave: MonthlySave(
        day: _day,
        amount: typed > 0 ? Money.fromDouble(typed, cur) : null,
        since: AppClock.now(),
      ),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _monthlyAmount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return; // a second tap while saving
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    // An edited goal keeps its own currency (it may predate a change of
    // the base currency); a new one is in the base currency.
    final String currency =
        widget.existing?.target.currencyCode ?? ref.read(baseCurrencyProvider);
    final double target =
        AmountInput.parse(_target.text) ?? 0;
    final Goal? e = widget.existing;
    final double fixed = AmountInput.parse(_monthlyAmount.text) ?? 0;
    final MonthlySave? was = e?.monthlySave;
    final Goal goal = Goal(
      id: e?.id ?? GoalActions.newId(),
      name: _name.text.trim(),
      target: Money.fromDouble(target, currency),
      // Saved is derived (contributions); preserve on edit, start at 0 on create.
      saved: e?.saved ?? Money.zero(currency),
      deadline: _deadline,
      createdAt: e?.createdAt ?? AppClock.now(),
      // The funding plan's fields are not edited here: kept as they were.
      horizon: e?.horizon,
      note: e?.note,
      monthlySave: !_monthly
          ? null
          : MonthlySave(
              day: _day,
              amount: fixed > 0 ? Money.fromDouble(fixed, currency) : null,
              // Kept from before, so this month isn't asked again.
              since: was?.since ?? AppClock.now(),
              handled: was?.handled,
            ),
    );
    final GoalActions actions = ref.read(goalActionsProvider);
    if (e == null) {
      await actions.add(goal);
    } else {
      await actions.update(goal);
    }
    if (mounted) Navigator.of(context).pop();
  }

  /// One switch; when on, the day and an optional fixed amount, with a
  /// one-line summary of what will be asked each month.
  Widget _monthlySection(BuildContext context, AppLocalizations l, String code) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final Money? amount = _monthly ? MonthlySaving.amountFor(_draft()) : null;
    final String summary = !_monthly
        ? l.goalMonthlySaveHint
        : amount == null
            ? l.goalMonthlySaveNeedAmount
            : l.goalMonthlySaveSummary(_day, ltr(MoneyFormatter.format(amount)));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // Its own transparent Material: the sheet's colored box would hide
        // the tile's ink.
        Material(
          type: MaterialType.transparency,
          child: SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _monthly,
            onChanged: (bool v) => setState(() => _monthly = v),
            title: Text(l.goalMonthlySave, style: t.bodyMedium),
            subtitle: Text(summary,
                style: t.bodySmall?.copyWith(
                    color:
                        _monthly && amount == null ? c.warning : c.textMuted)),
          ),
        ),
        if (_monthly) ...<Widget>[
          const SizedBox(height: DsSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 116,
                child: DropdownButtonFormField<int>(
                  initialValue: _day,
                  dropdownColor: c.bgElevated,
                  menuMaxHeight: 320,
                  decoration:
                      InputDecoration(labelText: l.goalMonthlySaveDay),
                  items: <DropdownMenuItem<int>>[
                    for (int d = 1; d <= 31; d++)
                      DropdownMenuItem<int>(value: d, child: Text('$d')),
                  ],
                  onChanged: (int? d) {
                    if (d != null) setState(() => _day = d);
                  },
                ),
              ),
              const SizedBox(width: DsSpacing.md),
              Expanded(
                child: DsTextField(
                  label: l.goalMonthlySaveAmount,
                  hintText: l.goalMonthlySaveAuto,
                  suffixText: code,
                  controller: _monthlyAmount,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  // Empty = automatic; without a deadline an amount is needed.
                  validator: (String? v) {
                    if (!_monthly) return null;
                    final double n = AmountInput.parse(v ?? '') ?? 0;
                    if ((v ?? '').trim().isNotEmpty && n <= 0) {
                      return l.valAmountInvalid;
                    }
                    if (n <= 0 && _deadline == null) {
                      return l.goalMonthlySaveNeedAmount;
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final Currency cur = Currencies.byCode(
        widget.existing?.target.currencyCode ?? ref.watch(baseCurrencyProvider));

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: c.bgElevated,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border.all(color: c.border),
        ),
        padding: const EdgeInsets.all(DsSpacing.xl),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          widget.existing == null ? l.addGoal : l.editGoal,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.close_rounded, color: c.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: DsSpacing.lg),
                  DsTextField(
                    label: l.fieldGoalName,
                    hintText: l.fieldGoalNameHint,
                    controller: _name,
                    prefixIcon: Icons.flag_outlined,
                    validator: (String? v) =>
                        (v ?? '').trim().isEmpty ? l.valRequired : null,
                  ),
                  const SizedBox(height: DsSpacing.lg),
                  DsTextField(
                    label: l.fieldTarget,
                    suffixText: cur.code,
                    controller: _target,
                    prefixIcon: Icons.payments_outlined,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    validator: (String? v) {
                      final double n = AmountInput.parse((v ?? '')) ??
                          0;
                      return n > 0 ? null : l.valAmountInvalid;
                    },
                  ),
                  const SizedBox(height: DsSpacing.lg),
                  _DeadlineField(
                    date: _deadline,
                    onPick: () async {
                      final DateTime? p = await showDsDatePicker(
                        context,
                        initialDate: _deadline ??
                            AppClock.now().add(const Duration(days: 365)),
                        firstDate: DateTime(2015),
                        lastDate: DateTime(2100),
                      );
                      if (p != null) setState(() => _deadline = p);
                    },
                    onClear: () => setState(() => _deadline = null),
                  ),
                  const SizedBox(height: DsSpacing.md),
                  _monthlySection(context, l, cur.code),
                  const SizedBox(height: DsSpacing.xl),
                  DsButton(
                      label: l.save,
                      expand: true,
                      onPressed: _saving ? null : _save),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DeadlineField extends StatelessWidget {
  const _DeadlineField({
    required this.date,
    required this.onPick,
    required this.onClear,
  });
  final DateTime? date;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final TextTheme t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('${l.fieldDeadline} (${l.optional})',
            style: t.labelMedium?.copyWith(color: c.textMuted)),
        const SizedBox(height: 6),
        InkWell(
          onTap: onPick,
          borderRadius: DsRadius.brMd,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: c.surfaceMuted,
              borderRadius: DsRadius.brMd,
              border: Border.all(color: c.border),
            ),
            child: Row(
              children: <Widget>[
                Icon(Icons.event_outlined, size: 18, color: c.textMuted),
                const SizedBox(width: DsSpacing.md),
                Expanded(
                  child: Text(
                    date == null
                        ? '—'
                        : dayText(Localizations.localeOf(context), date!),
                    style: t.bodyMedium?.copyWith(color: c.textPrimary),
                  ),
                ),
                if (date != null)
                  InkWell(
                    onTap: onClear,
                    child:
                        Icon(Icons.clear_rounded, size: 16, color: c.textFaint),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

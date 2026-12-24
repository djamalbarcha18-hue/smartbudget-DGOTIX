import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/core/money/amount_input.dart';
import 'package:smartbudget/core/money/currency.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/currency_flag.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/ds_date_picker.dart';
import 'package:smartbudget/design_system/components/ds_text_field.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/debts/application/debts_controller.dart';
import 'package:smartbudget/features/debts/domain/debt.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';

class DebtEditorSheet extends ConsumerStatefulWidget {
  const DebtEditorSheet({super.key, this.existing});
  final Debt? existing;

  static Future<void> show(BuildContext context, {Debt? existing}) async {
    if (existing == null &&
        !PlanLimits.allowAdd(
            context,
            Feature.debts,
            (ProviderContainer c) =>
                // Shop tabs (on credit) don't count toward the limit.
                (c.read(debtsProvider).valueOrNull ?? const <Debt>[])
                    .where((Debt d) => !d.credit)
                    .length)) {
      return;
    }
    return showModalBottomSheet<void>(
      useRootNavigator: true,
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) => DebtEditorSheet(existing: existing),
    );
  }

  @override
  ConsumerState<DebtEditorSheet> createState() => _DebtEditorSheetState();
}

class _DebtEditorSheetState extends ConsumerState<DebtEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _party;
  late final TextEditingController _original;
  late final TextEditingController _paid;
  late DebtType _type;
  DateTime? _dueDate;
  bool _saving = false;

  /// The debt's currency: the base currency for a new one unless another is
  /// chosen (a friend who borrowed in euros while the app is in dinars), and
  /// the record's own for an edited one.
  String? _currency;

  bool get _credit => widget.existing?.credit ?? false;

  @override
  void initState() {
    super.initState();
    final Debt? e = widget.existing;
    _party = TextEditingController(text: e?.party ?? '');
    _original = TextEditingController(
        text: e == null ? '' : AmountInput.text(e.original.asDouble));
    _paid = TextEditingController(
        text: e == null || e.paid.isZero
            ? ''
            : AmountInput.text(e.paid.asDouble));
    _type = e?.type ?? DebtType.borrowed;
    _dueDate = e?.dueDate;
    _currency = e?.original.currencyCode;
  }

  @override
  void dispose() {
    _party.dispose();
    _original.dispose();
    _paid.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return; // a second tap while saving
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    // An edited record keeps its own currency; a new one is in the chosen
    // currency, the base currency by default.
    final String currency = _currency ?? ref.read(baseCurrencyProvider);
    final double original = AmountInput.parse(_original.text) ?? 0;
    final double paid = AmountInput.parse(_paid.text) ?? 0;
    final Debt debt = Debt(
      id: widget.existing?.id ?? DebtActions.newId(),
      party: _party.text.trim(),
      type: _type,
      original: Money.fromDouble(original, currency),
      paid: Money.fromDouble(paid, currency),
      date: widget.existing?.date ?? AppClock.now(),
      dueDate: _dueDate,
      notes: widget.existing?.notes,
      createdAt: widget.existing?.createdAt ?? AppClock.now(),
      // A shop tab stays one; its amounts come from its purchases and
      // payments (kept in step right after).
      credit: widget.existing?.credit ?? false,
    );
    final DebtActions actions = ref.read(debtActionsProvider);
    if (widget.existing == null) {
      await actions.add(debt);
    } else {
      await actions.update(debt);
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final String base = ref.watch(baseCurrencyProvider);
    final Currency cur = Currencies.byCode(_currency ?? base);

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
                          widget.existing == null ? l.addDebt : l.editDebt,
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
                  if (!_credit) ...<Widget>[
                    _TypeSelector(
                      value: _type,
                      onChanged: (DebtType v) => setState(() => _type = v),
                    ),
                    const SizedBox(height: DsSpacing.lg),
                  ],
                  DsTextField(
                    label: l.fieldParty,
                    controller: _party,
                    prefixIcon: Icons.person_outline_rounded,
                    validator: (String? v) =>
                        (v ?? '').trim().isEmpty ? l.valRequired : null,
                  ),
                  // A shop tab: its amounts come from its purchases and
                  // payments, so they aren't typed here.
                  if (_credit) ...<Widget>[
                    const SizedBox(height: DsSpacing.sm),
                    Text(l.creditEditHint,
                        style: Theme.of(context)
                            .textTheme
                            .labelMedium
                            ?.copyWith(color: c.textMuted)),
                  ] else ...<Widget>[
                  const SizedBox(height: DsSpacing.lg),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(l.currency,
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: c.textMuted)),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        // Rebuilt when the choice is put back to the base currency.
                        key: ValueKey<String>(cur.code),
                        initialValue: cur.code,
                        isExpanded: true,
                        // The same look as the other fields of this sheet.
                        decoration: InputDecoration(
                          helperText: widget.existing == null
                              ? l.debtCurrencyHint
                              : l.walletCurrencyLocked,
                          helperMaxLines: 2,
                          filled: true,
                          fillColor: c.surfaceMuted,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: DsRadius.brMd,
                            borderSide: BorderSide(color: c.border),
                          ),
                          disabledBorder: OutlineInputBorder(
                            borderRadius: DsRadius.brMd,
                            borderSide: BorderSide(color: c.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: DsRadius.brMd,
                            borderSide: BorderSide(color: c.brand),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                        ),
                        items: <DropdownMenuItem<String>>[
                          for (final Currency option in Currencies.all)
                            DropdownMenuItem<String>(
                              value: option.code,
                              child: Row(
                                children: <Widget>[
                                  CurrencyFlag(option, width: 20),
                                  const SizedBox(width: DsSpacing.sm),
                                  Text('${option.code} · ${option.symbol}'),
                                ],
                              ),
                            ),
                        ],
                        // An existing record's amounts are in its currency: changing
                        // it would silently re-label them, so it stays as created.
                        onChanged: widget.existing != null
                            ? null
                            : (String? v) {
                                // Another currency than the base one is a paid
                                // feature, as for wallets; the field goes back to
                                // the base currency.
                                if (v != null &&
                                    v != base &&
                                    !PlanLimits.allow(
                                        context, Feature.multiCurrency)) {
                                  setState(() => _currency = base);
                                  return;
                                }
                                setState(() => _currency = v);
                              },
                      ),
                    ],
                  ),
                  const SizedBox(height: DsSpacing.lg),
                  DsTextField(
                    label: l.fieldOriginal,
                    suffixText: cur.code,
                    controller: _original,
                    prefixIcon: Icons.payments_outlined,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    validator: (String? v) {
                      final double n = AmountInput.parse((v ?? '')) ?? 0;
                      return n > 0 ? null : l.valAmountInvalid;
                    },
                  ),
                  const SizedBox(height: DsSpacing.lg),
                  DsTextField(
                    label: '${l.fieldPaid} · ${l.optional}',
                    suffixText: cur.code,
                    controller: _paid,
                    prefixIcon: Icons.payments_outlined,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                  ),
                  ],
                  const SizedBox(height: DsSpacing.lg),
                  _DueDateField(
                    date: _dueDate,
                    onPick: () async {
                      final DateTime? p = await showDsDatePicker(
                        context,
                        initialDate: _dueDate ?? AppClock.now(),
                        firstDate: DateTime(2015),
                        lastDate: DateTime(2100),
                      );
                      if (p != null) setState(() => _dueDate = p);
                    },
                    onClear: () => setState(() => _dueDate = null),
                  ),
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

class _TypeSelector extends StatelessWidget {
  const _TypeSelector({required this.value, required this.onChanged});
  final DebtType value;
  final ValueChanged<DebtType> onChanged;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);

    Widget seg(String label, DebtType v, Color color) {
      final bool selected = value == v;
      return Expanded(
        child: InkWell(
          onTap: () => onChanged(v),
          borderRadius: DsRadius.brMd,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? color.withValues(alpha: 0.16) : c.surfaceMuted,
              borderRadius: DsRadius.brMd,
              border: Border.all(color: selected ? color : c.border),
            ),
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: selected ? color : c.textMuted,
                  ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: <Widget>[
        seg(l.debtLent, DebtType.lent, c.income),
        const SizedBox(width: DsSpacing.md),
        seg(l.debtBorrowed, DebtType.borrowed, c.expense),
      ],
    );
  }
}

class _DueDateField extends StatelessWidget {
  const _DueDateField({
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
        Text('${l.fieldDueDate} (${l.optional})',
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

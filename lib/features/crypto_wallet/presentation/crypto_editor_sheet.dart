import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/core/money/amount_input.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/ds_date_picker.dart';
import 'package:smartbudget/design_system/components/ds_text_field.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/billing/application/feature_gate_provider.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';
import 'package:smartbudget/features/crypto_wallet/application/crypto_wallet_controller.dart';
import 'package:smartbudget/features/crypto_wallet/domain/crypto_holding.dart';
import 'package:smartbudget/features/markets/domain/market_config.dart';
import 'package:smartbudget/features/markets/presentation/crypto_icon.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Adds or edits one coin held: which coin, how much, and optionally what it
/// cost and when.
class CryptoEditorSheet extends ConsumerStatefulWidget {
  const CryptoEditorSheet({super.key, this.existing});
  final CryptoHolding? existing;

  static Future<void> show(BuildContext context, {CryptoHolding? existing}) =>
      showModalBottomSheet<void>(
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (BuildContext ctx) => CryptoEditorSheet(existing: existing),
      );

  @override
  ConsumerState<CryptoEditorSheet> createState() => _CryptoEditorSheetState();
}

class _CryptoEditorSheetState extends ConsumerState<CryptoEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late final TextEditingController _paid;
  late String _symbol;
  late String _paidCurrency;
  DateTime? _boughtOn;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final CryptoHolding? e = widget.existing;
    _symbol = e?.symbol ?? 'BTC';
    _amount = TextEditingController(
        text: e == null ? '' : CryptoValuation.amountText(e.amount));
    _note = TextEditingController(text: e?.note ?? '');
    _paid = TextEditingController(
        text: e?.paid == null ? '' : AmountInput.text(e!.paid!.asDouble));
    // A cost already entered stays in its currency; a new one is in the
    // user's own.
    _paidCurrency = e?.paid?.currencyCode ?? ref.read(baseCurrencyProvider);
    _boughtOn = e?.boughtOn;
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _paid.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    // BTC, ETH and USDT are free; the other coins are PRO. A holding kept as
    // it already is stays editable: what the person has is never taken away.
    if (!CryptoPlan.isFree(_symbol) &&
        _symbol != widget.existing?.symbol &&
        !PlanLimits.allow(context, Feature.portfolioFull)) {
      return;
    }
    setState(() => _saving = true);
    final double amount = CryptoValuation.parseAmount(_amount.text) ?? 0;
    final double? paid = AmountInput.parse(_paid.text);
    final CryptoHolding? e = widget.existing;
    await ref.read(cryptoActionsProvider).save(CryptoHolding(
          id: e?.id ?? CryptoActions.newId(),
          symbol: _symbol,
          amount: amount,
          note: _note.text.trim(),
          paid: paid != null && paid > 0
              ? Money.fromDouble(paid, _paidCurrency)
              : null,
          boughtOn: _boughtOn,
          createdAt: e?.createdAt ?? AppClock.now(),
        ));
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final TextTheme t = Theme.of(context).textTheme;
    final bool pro =
        ref.watch(featureGateProvider(Feature.portfolioFull)).allowed;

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
                          widget.existing == null
                              ? l.cryptoAdd
                              : l.cryptoEditTitle,
                          style: t.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip:
                            MaterialLocalizations.of(context).closeButtonTooltip,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.close_rounded, color: c.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: DsSpacing.lg),
                  Wrap(
                    spacing: DsSpacing.sm,
                    runSpacing: DsSpacing.sm,
                    children: <Widget>[
                      for (final CryptoAsset a in MarketConfig.crypto)
                        _CoinChoice(
                          symbol: a.symbol,
                          selected: a.symbol == _symbol,
                          locked: !pro && !CryptoPlan.isFree(a.symbol),
                          onTap: () => setState(() => _symbol = a.symbol),
                        ),
                    ],
                  ),
                  const SizedBox(height: DsSpacing.lg),
                  DsTextField(
                    label: l.cryptoFieldAmount,
                    controller: _amount,
                    suffixText: _symbol,
                    prefixIcon: Icons.pin_outlined,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    validator: (String? v) =>
                        (CryptoValuation.parseAmount(v) ?? 0) > 0
                            ? null
                            : l.valAmountInvalid,
                  ),
                  const SizedBox(height: DsSpacing.lg),
                  DsTextField(
                    label: '${l.cryptoFieldNote} (${l.optional})',
                    hintText: l.cryptoFieldNoteHint,
                    controller: _note,
                    prefixIcon: Icons.label_outline_rounded,
                  ),
                  const SizedBox(height: DsSpacing.lg),
                  DsTextField(
                    label:
                        '${l.cryptoFieldPaid(_paidCurrency)} (${l.optional})',
                    controller: _paid,
                    suffixText: _paidCurrency,
                    prefixIcon: Icons.payments_outlined,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                  ),
                  const SizedBox(height: DsSpacing.lg),
                  Text('${l.metalsFieldBoughtOn} (${l.optional})',
                      style: t.labelMedium?.copyWith(color: c.textMuted)),
                  const SizedBox(height: 6),
                  InkWell(
                    borderRadius: DsRadius.brMd,
                    onTap: () async {
                      final DateTime? d = await showDsDatePicker(
                        context,
                        initialDate: _boughtOn ?? AppClock.now(),
                        firstDate: DateTime(2009),
                        lastDate: AppClock.now(),
                      );
                      if (d != null) setState(() => _boughtOn = d);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: c.surfaceMuted,
                        borderRadius: DsRadius.brMd,
                        border: Border.all(color: c.border),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(Icons.event_outlined, color: c.textMuted),
                          const SizedBox(width: DsSpacing.md),
                          Expanded(
                            child: Text(
                              _boughtOn == null
                                  ? '—'
                                  : dayText(Localizations.localeOf(context),
                                      _boughtOn!),
                              style: t.bodyMedium,
                            ),
                          ),
                          if (_boughtOn == null)
                            const SizedBox(height: 40)
                          else
                            IconButton(
                              tooltip: MaterialLocalizations.of(context)
                                  .closeButtonTooltip,
                              icon:
                                  Icon(Icons.close_rounded, color: c.textMuted),
                              onPressed: () => setState(() => _boughtOn = null),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: DsSpacing.xl),
                  DsButton(
                    label: l.save,
                    expand: true,
                    onPressed: _saving ? null : _save,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CoinChoice extends StatelessWidget {
  const _CoinChoice({
    required this.symbol,
    required this.selected,
    required this.locked,
    required this.onTap,
  });
  final String symbol;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return InkWell(
      onTap: onTap,
      borderRadius: DsRadius.brMd,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? c.brand.withValues(alpha: 0.12) : c.surfaceMuted,
          borderRadius: DsRadius.brMd,
          border: Border.all(
              color: selected ? c.brand : c.border, width: selected ? 1.5 : 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CryptoIcon(symbol, size: 22),
            const SizedBox(width: 6),
            Text(symbol,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: selected ? c.textPrimary : c.textMuted,
                    fontWeight: selected ? FontWeight.w800 : null)),
            if (locked) ...<Widget>[
              const SizedBox(width: 4),
              Icon(Icons.lock_outline_rounded, size: 14, color: c.textFaint),
            ],
          ],
        ),
      ),
    );
  }
}

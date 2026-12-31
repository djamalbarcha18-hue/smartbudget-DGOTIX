import 'package:flutter/material.dart';

import 'package:smartbudget/core/money/amount_input.dart';
import 'package:smartbudget/design_system/components/currency_suffix.dart';
import 'package:smartbudget/design_system/components/latin_digits_formatter.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Asks for one positive amount, in [currency] when given (shown in the
/// field). Returns null when cancelled or invalid.
Future<double?> showAmountDialog(
  BuildContext context, {
  required String title,
  double? initial,
  String? currency,
}) async {
  final String? typed = await showDialog<String>(
    context: context,
    builder: (_) => _AmountDialog(
        title: title, initial: initial, currency: currency),
  );
  final double n = typed == null ? 0 : AmountInput.parse(typed) ?? 0;
  return n > 0 ? n : null;
}

/// Owns its controller: the dialog is still on screen, closing, after
/// [showDialog] returns.
class _AmountDialog extends StatefulWidget {
  const _AmountDialog({required this.title, this.initial, this.currency});
  final String title;
  final double? initial;
  final String? currency;

  @override
  State<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends State<_AmountDialog> {
  late final TextEditingController _amount = TextEditingController(
      text: widget.initial == null ? '' : _plain(widget.initial!));

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final String? currency = widget.currency;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        inputFormatters: LatinDigitsFormatter.only,
        controller: _amount,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: l.fieldAmount,
          suffixIcon: currency == null ? null : CurrencySuffix(currency),
        ),
        onSubmitted: (String v) => Navigator.of(context).pop(v),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_amount.text),
          child: Text(l.save),
        ),
      ],
    );
  }
}

/// Parses a user-typed amount ("1 250,5" → 1250.5); null when not positive.
double? parseAmount(String raw) {
  final double? n =
      AmountInput.parse(raw);
  return n != null && n > 0 ? n : null;
}

String _plain(double v) =>
    AmountInput.text(v);

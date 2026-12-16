import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/calculator/domain/calculator_engine.dart';
import 'package:smartbudget/features/calculator/presentation/calculator_page.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The calculator, opened from an amount field: work the amount out (three
/// prices added, a bill split, a discount) and drop the result in the field.
class AmountCalculatorSheet extends StatefulWidget {
  const AmountCalculatorSheet({super.key, this.start});

  /// The field's amount, to carry on from (null or 0: start empty).
  final double? start;

  /// Opens the calculator; returns the amount to use, or null when closed
  /// without one (nothing, zero or less, or an error on the screen).
  static Future<double?> show(BuildContext context, {double? start}) =>
      showModalBottomSheet<double>(
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: context.dsColors.surface,
        builder: (_) => AmountCalculatorSheet(start: start),
      );

  @override
  State<AmountCalculatorSheet> createState() => _AmountCalculatorSheetState();
}

class _AmountCalculatorSheetState extends State<AmountCalculatorSheet> {
  late final ValueNotifier<CalcState> _state = ValueNotifier<CalcState>(
    widget.start != null && widget.start! > 0
        ? CalcState(entry: _plain(widget.start!))
        : CalcState.initial,
  );

  static String _plain(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  void _press(CalcState Function(CalcState) key) {
    HapticFeedback.selectionClick();
    _state.value = key(_state.value);
  }

  /// The amount the screen holds now: '=' is applied first when a sum is
  /// still open.
  double? _value() {
    CalcState s = _state.value;
    if (s.pending != null && !s.result) s = Calculator.equals(s);
    if (s.error != null) return null;
    final double? v = double.tryParse(Calculator.display(s));
    return v != null && v > 0 ? v : null;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          DsSpacing.lg, DsSpacing.sm, DsSpacing.lg, DsSpacing.lg),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.calculate_outlined),
                const SizedBox(width: DsSpacing.sm),
                Expanded(
                  child: Text(l.navCalculator,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            CalcDisplay(state: _state),
            const SizedBox(height: DsSpacing.md),
            CalcKeypad(onPress: _press, keyRatio: 1.45),
            const SizedBox(height: DsSpacing.lg),
            ValueListenableBuilder<CalcState>(
              valueListenable: _state,
              builder: (BuildContext context, CalcState _, Widget? __) {
                final double? v = _value();
                return DsButton(
                  label: l.calcUse,
                  icon: Icons.check_rounded,
                  expand: true,
                  onPressed:
                      v == null ? null : () => Navigator.of(context).pop(v),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

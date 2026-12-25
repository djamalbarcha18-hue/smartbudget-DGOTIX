import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smartbudget/design_system/components/currency_suffix.dart';
import 'package:smartbudget/design_system/components/latin_digits_formatter.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Standardized text input for the DGOTIX design system.
class DsTextField extends StatefulWidget {
  const DsTextField({
    super.key,
    required this.label,
    this.controller,
    this.hintText,
    this.prefixIcon,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.onSubmitted,
    this.autofillHints,
    this.inputFormatters,
    this.suffixText,
    this.onPaste,
    this.minLines,
    this.maxLines = 1,
    this.autofocus = false,
  });

  final String label;
  final TextEditingController? controller;
  final String? hintText;
  final IconData? prefixIcon;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onSubmitted;
  final List<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;

  /// Currency code shown at the end of the field (always visible).
  final String? suffixText;

  /// Shows a paste button in the field (codes: the long-press menu is
  /// unreliable on some phones while the keyboard opens).
  final VoidCallback? onPaste;

  /// Multi-line fields (notes): grows from [minLines] up to [maxLines].
  final int? minLines;
  final int maxLines;

  /// Ready to type as soon as it shows (the one field a form starts with).
  final bool autofocus;

  @override
  State<DsTextField> createState() => _DsTextFieldState();
}

class _DsTextFieldState extends State<DsTextField> {
  late bool _obscured = widget.obscure;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;

    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: DsRadius.brMd,
          borderSide: BorderSide(color: color),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Screen readers get the label on the field itself.
        ExcludeSemantics(
          child: Text(widget.label,
              style: t.labelMedium?.copyWith(color: c.textMuted)),
        ),
        const SizedBox(height: 6),
        Semantics(
          label: widget.label,
          child: TextFormField(
          controller: widget.controller,
          autofocus: widget.autofocus,
          obscureText: _obscured,
          minLines: widget.obscure ? null : widget.minLines,
          maxLines: widget.obscure ? 1 : widget.maxLines,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          validator: widget.validator,
          autofillHints: widget.autofillHints,
          inputFormatters: <TextInputFormatter>[
            const LatinDigitsFormatter(),
            ...?widget.inputFormatters,
          ],
          onFieldSubmitted: widget.onSubmitted,
          style: t.bodyMedium?.copyWith(color: c.textPrimary),
          decoration: InputDecoration(
            hintText: widget.hintText,
            hintStyle: t.bodyMedium?.copyWith(color: c.textFaint),
            filled: true,
            fillColor: c.surfaceMuted,
            prefixIcon: widget.prefixIcon == null
                ? null
                : Icon(widget.prefixIcon, size: 18, color: c.textMuted),
            suffixIcon: widget.obscure
                ? IconButton(
                    tooltip:
                        AppLocalizations.of(context).passwordToggle,
                    onPressed: () => setState(() => _obscured = !_obscured),
                    icon: Icon(
                      _obscured
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 18,
                      color: c.textMuted,
                    ),
                  )
                : widget.onPaste != null
                    ? IconButton(
                        onPressed: widget.onPaste,
                        tooltip: MaterialLocalizations.of(context).pasteButtonLabel,
                        icon: Icon(Icons.content_paste_rounded,
                            size: 18, color: c.textMuted),
                      )
                    : widget.suffixText == null
                        ? null
                        : CurrencySuffix(widget.suffixText!),
            enabledBorder: border(c.border),
            focusedBorder: border(c.brand),
            errorBorder: border(c.expense),
            focusedErrorBorder: border(c.expense),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          ),
        ),
        ),
      ],
    );
  }
}

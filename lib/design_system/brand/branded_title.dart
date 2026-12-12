import 'package:flutter/material.dart';

import 'package:smartbudget/design_system/tokens/ds_colors.dart';

/// Renders a title where every occurrence of a brand wordmark ("DGOTIX", or
/// the assistant's name "SmartBudget AI") is tinted with the brand color,
/// while the rest uses the base text color.
///
/// Used sparingly to badge the premium "intelligence" surfaces (Insights,
/// Analytics, AI) as DGOTIX products — brand presence without repetition.
class BrandedTitle extends StatelessWidget {
  const BrandedTitle(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  static const List<String> _tokens = <String>['SmartBudget AI', 'DGOTIX'];

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextStyle base =
        (style ?? Theme.of(context).textTheme.headlineSmall ?? const TextStyle())
            .copyWith(color: style?.color ?? c.textPrimary);
    final TextStyle brand = base.copyWith(
      color: c.brand,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.5,
    );

    final List<TextSpan> spans = <TextSpan>[];
    int i = 0;
    while (i < text.length) {
      // The nearest wordmark from here (the longer one first on a tie).
      int idx = -1;
      String token = '';
      for (final String t in _tokens) {
        final int at = text.indexOf(t, i);
        if (at >= 0 && (idx < 0 || at < idx)) {
          idx = at;
          token = t;
        }
      }
      if (idx < 0) {
        spans.add(TextSpan(text: text.substring(i), style: base));
        break;
      }
      if (idx > i) {
        spans.add(TextSpan(text: text.substring(i, idx), style: base));
      }
      spans.add(TextSpan(text: token, style: brand));
      i = idx + token.length;
    }

    return Text.rich(
      TextSpan(children: spans),
      style: base,
      overflow: TextOverflow.ellipsis,
    );
  }
}

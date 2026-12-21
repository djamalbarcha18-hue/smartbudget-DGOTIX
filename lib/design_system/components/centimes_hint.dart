import 'package:flutter/material.dart';

import 'package:smartbudget/core/money/centimes.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/design_system/components/money_privacy.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// [money] in millions or thousands of centimes ("≈ 4.01 million"), or null
/// when it has no such reading (see [Centimes.read]).
String? centimesText(AppLocalizations l, Money money) {
  final CentimesReading? r = Centimes.read(money);
  if (r == null) return null;
  final String n = ltr(r.number);
  // Arabic counts 3 to 10 in the plural: "7 ملايين", but "12 مليون" and
  // "4.5 مليون".
  final int? whole = int.tryParse(r.number);
  final bool few = l.localeName.startsWith('ar') &&
      whole != null &&
      whole >= 3 &&
      whole <= 10;
  final String s = r.unit == CentimesUnit.million
      ? (few ? '$n ملايين' : l.centimesMillion(n))
      : l.centimesThousand(n);
  return r.approx ? '≈ $s' : s;
}

/// The small line under a big dinar amount that says it in centimes. Shows
/// nothing for other currencies, small amounts, a hidden (masked) figure or
/// when the user turned it off in Settings.
class CentimesHint extends StatelessWidget {
  const CentimesHint(this.money, {super.key, this.style, this.padding});

  final Money money;
  final TextStyle? style;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final bool masked = MoneyPrivacy.maybeOf(context)?.masked ?? false;
    return ValueListenableBuilder<bool>(
      valueListenable: Centimes.enabled,
      builder: (BuildContext context, bool _, Widget? __) {
        final String? text =
            masked ? null : centimesText(AppLocalizations.of(context), money);
        if (text == null) return const SizedBox.shrink();
        final Widget line = Text(text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style ?? Theme.of(context).textTheme.labelMedium);
        return padding == null ? line : Padding(padding: padding!, child: line);
      },
    );
  }
}

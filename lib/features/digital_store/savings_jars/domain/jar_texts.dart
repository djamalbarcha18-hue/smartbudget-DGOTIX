import 'package:intl/intl.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_card.dart';

/// The words printed on a savings card, in one language: the same set feeds
/// the screen preview and the PDF, so both read alike.
class JarCardTexts {
  const JarCardTexts({
    required this.heading,
    required this.jarsLabel,
    required this.saved,
    required this.remaining,
    required this.nameLine,
    required this.notesLine,
    required this.tagline,
    required this.rtl,
  });

  /// "Savings Challenge".
  final String heading;

  /// "100 jars".
  final String jarsLabel;
  final String saved;
  final String remaining;

  /// "Name", "Notes": the lines to write on by hand when left empty.
  final String nameLine;
  final String notesLine;

  /// "Save smart, reach your goals".
  final String tagline;
  final bool rtl;
}

/// Amounts on a card: Latin digits, the user's separators, no decimals
/// when the amount is whole (a jar reads "100,000", not "100,000.00").
abstract final class JarMoney {
  static String plain(Money m) {
    final int per = m.currency.minorPerUnit;
    final bool whole = m.minorUnits % per == 0;
    final NumberFormat f = NumberFormat.decimalPatternDigits(
      locale: 'en',
      decimalDigits: whole ? 0 : m.currency.decimals,
    );
    return MoneyFormatter.style.apply(f.format(m.asDouble));
  }

  /// With the currency's symbol in front, kept left-to-right inside an
  /// RTL line by a leading LRM (the app's MoneyFormatter rule).
  static String withSymbol(Money m) => '\u200E${m.currency.symbol} ${plain(m)}';

  static String jar(JarCard c, int i) => plain(Money(c.jars[i], c.currencyCode));

  static String percent(double ratio) {
    final NumberFormat f = NumberFormat.decimalPatternDigits(
        locale: 'en', decimalDigits: ratio > 0 && ratio < 0.1 ? 1 : 0);
    return '${MoneyFormatter.style.apply(f.format(ratio * 100))}%';
  }
}

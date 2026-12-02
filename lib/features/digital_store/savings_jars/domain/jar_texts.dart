import 'package:intl/intl.dart';

import 'package:smartbudget/core/l10n/latin_digits.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_card.dart';

/// The words printed on a savings card, in the card's language: the same
/// set feeds the screen preview and the PDF, so both read alike.
class JarCardTexts {
  const JarCardTexts({
    required this.title,
    required this.toSave,
    required this.jarsLabel,
    required this.saved,
    required this.remaining,
    required this.nameLine,
    required this.notesLine,
    required this.footer,
    required this.promo,
    required this.tagline,
    required this.rtl,
  });

  /// The big title: the card's name, or "10 million challenge".
  final String title;

  /// The ribbon under it: "Save 10,000,000 DZD".
  final String toSave;

  /// "100 jars".
  final String jarsLabel;
  final String saved;
  final String remaining;

  /// "Name", "Notes": lines to write on by hand when left empty.
  final String nameLine;
  final String notesLine;

  /// The footer pill: "Savings jar challenge with DGOTIX".
  final String footer;

  /// Beside the QR code: "Track it in SmartBudget".
  final String promo;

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
  static String withSymbol(Money m) => '‎${m.currency.symbol} ${plain(m)}';

  /// As a card says it in a sentence: "10,000,000 د.ج" in a right-to-left
  /// language (the number read first), "$ 10,000,000" otherwise.
  /// No direction mark: the line already runs the card's way, and a PDF
  /// font has no glyph for one.
  static String inLine(Money m, {required bool rtl}) => rtl
      ? '${plain(m)} ${m.currency.symbol}'
      : '${m.currency.symbol} ${plain(m)}';

  static String jar(JarCard c, int i) => plain(Money(c.jars[i], c.currencyCode));

  static String percent(double ratio) {
    final NumberFormat f = NumberFormat.decimalPatternDigits(
        locale: 'en', decimalDigits: ratio > 0 && ratio < 0.1 ? 1 : 0);
    return '${MoneyFormatter.style.apply(f.format(ratio * 100))}%';
  }

  /// A round target of a million or more in words of [lang] ("10 million",
  /// "10 ملايين"), for an automatic title; any other target in full
  /// ("12,345,678", "1,000"). Digits are always Latin.
  static String short(Money m, String lang) {
    final int units = m.minorUnits ~/ m.currency.minorPerUnit;
    // Words for millions and up ("10 million"); smaller targets read best
    // as the figure ("1,000").
    if (units >= 1000000 && roundish(units)) {
      try {
        return LatinDigits.normalize(
            NumberFormat.compactLong(locale: lang).format(units));
      } catch (_) {
        // A language intl can't spell numbers in: the figure instead.
      }
    }
    return plain(m);
  }

  /// At most two significant digits (10,000,000 or 2,500,000).
  static bool roundish(int n) {
    int x = n;
    while (x >= 100) {
      if (x % 10 != 0) return false;
      x ~/= 10;
    }
    return true;
  }
}

/// A title split into its numbers and its words, so the numbers can stand
/// out in the title ("تحدي 10 مليون" with the 10 in gold).
class TitleRun {
  const TitleRun(this.text, {required this.number});
  final String text;
  final bool number;

  static List<TitleRun> split(String title) {
    final List<TitleRun> out = <TitleRun>[];
    final RegExp numbers = RegExp(r'[0-9](?:[0-9.,  ]*[0-9])?');
    int at = 0;
    for (final RegExpMatch m in numbers.allMatches(title)) {
      if (m.start > at) {
        out.add(TitleRun(title.substring(at, m.start), number: false));
      }
      out.add(TitleRun(m[0]!, number: true));
      at = m.end;
    }
    if (at < title.length) {
      out.add(TitleRun(title.substring(at), number: false));
    }
    return out;
  }
}

/// Which bundled typefaces a report is set in, by language and currency.
///
/// Pure path logic, so a test can load the same files from disk and prove
/// every language the app offers produces a document. The widget turns these
/// paths into fonts through the asset bundle; nothing here touches Flutter.
library;

import 'package:flutter/foundation.dart';

import 'package:smartbudget/core/l10n/app_lang.dart';

@immutable
class ReportFontSet {
  const ReportFontSet({
    required this.base,
    required this.bold,
    required this.fallback,
  });

  final String base;
  final String bold;

  /// Only where letters would otherwise be missing: every extra font is
  /// bytes in the exported file.
  final List<String> fallback;

  List<String> get all => <String>[base, bold, ...fallback];
}

abstract final class ReportFonts {
  /// The app's typeface (pubspec fonts): IBM Plex Sans Arabic for Arabic,
  /// Latin and digits; IBM Plex Sans for extended Latin and Cyrillic.
  static const String _plexArabic = 'assets/fonts/plex/IBMPlexSansArabic';
  static const String _plexSans = 'assets/fonts/plex/IBMPlexSans';
  static const String _naskh = 'assets/fonts/NotoNaskhArabic';
  static const String _inter = 'assets/google_fonts/Inter';

  /// A currency sign with a letter IBM Plex Sans Arabic lacks (the č of
  /// "Kč", the Cyrillic of "сом", the manat ₼): IBM Plex Sans draws it.
  static bool needsPlexSans(String symbol) => symbol.runes.any((int r) =>
      (r >= 0x0400 && r <= 0x04FF) || r == 0x010D || r == 0x20BC);

  /// [currencySymbol] is the base currency's sign as the report will print
  /// it: a č or a ₼ decides a fallback on its own, whatever the language.
  static ReportFontSet forLanguage(AppLang lang, {String currencySymbol = ''}) {
    // Cyrillic is not in Plex Sans Arabic: Russian reports are set in Plex
    // Sans, the same design.
    if (lang == AppLang.ru) {
      return const ReportFontSet(
        base: '$_plexSans-Regular.ttf',
        bold: '$_plexSans-Bold.ttf',
        // Arabic can still appear in a Russian report — a category the
        // reader typed, or an Arabic currency sign.
        fallback: <String>['$_plexArabic-Regular.ttf'],
      );
    }

    // Urdu and Persian keep Noto Naskh for their letters.
    final String family = lang.naskh ? _naskh : _plexArabic;

    // Turkish ğ ş İ, Bosnian č ć đ.
    final bool plexSansLetters = lang == AppLang.tr || lang == AppLang.bs;

    return ReportFontSet(
      base: '$family-Regular.ttf',
      bold: '$family-Bold.ttf',
      fallback: <String>[
        // Digits and Latin for Urdu and Persian reports.
        if (lang.naskh) '$_plexArabic-Regular.ttf',
        if (plexSansLetters || needsPlexSans(currencySymbol))
          '$_plexSans-Regular.ttf',
        // Hausa ɓ ɗ ƙ ƴ are in neither Plex.
        if (lang == AppLang.ha) '$_inter-Regular.ttf',
      ],
    );
  }
}

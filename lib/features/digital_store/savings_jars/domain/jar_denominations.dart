/// Values a jar commonly holds in each currency, in whole units: the notes
/// and coins people actually drop in, offered as one-tap choices. Any other
/// value can still be typed.
library;

abstract final class JarDenominations {
  static const Map<String, List<int>> _byCurrency = <String, List<int>>{
    // Algerian dinar: the owner's choice (coins 50, 100, 200; notes 200,
    // 500, 1000, 2000 — Bank of Algeria).
    'DZD': <int>[50, 100, 200, 500, 1000, 2000],
    'USD': <int>[1, 5, 10, 20, 50, 100],
    'EUR': <int>[5, 10, 20, 50, 100, 200],
    'GBP': <int>[5, 10, 20, 50],
    'CAD': <int>[5, 10, 20, 50, 100],
    'AUD': <int>[5, 10, 20, 50, 100],
    'CHF': <int>[10, 20, 50, 100, 200],
    'SAR': <int>[5, 10, 50, 100, 200, 500],
    'AED': <int>[5, 10, 20, 50, 100, 200, 500],
    'QAR': <int>[1, 5, 10, 50, 100, 500],
    'KWD': <int>[1, 5, 10, 20],
    'BHD': <int>[1, 5, 10, 20],
    'OMR': <int>[1, 5, 10, 20, 50],
    'JOD': <int>[1, 5, 10, 20, 50],
    'EGP': <int>[10, 20, 50, 100, 200],
    'MAD': <int>[20, 50, 100, 200],
    'TND': <int>[5, 10, 20, 50],
    'LYD': <int>[1, 5, 10, 20, 50],
    'TRY': <int>[5, 10, 20, 50, 100, 200],
    'MYR': <int>[1, 5, 10, 20, 50, 100],
    'IDR': <int>[2000, 5000, 10000, 20000, 50000, 100000],
    'PKR': <int>[10, 20, 50, 100, 500, 1000],
    'INR': <int>[10, 20, 50, 100, 200, 500],
  };

  /// A plain 1-2-5 ladder for any other currency.
  static const List<int> _ladder = <int>[1, 2, 5, 10, 20, 50, 100, 200, 500];

  static List<int> of(String currencyCode) =>
      _byCurrency[currencyCode] ?? _ladder;

  static bool isKnown(String currencyCode) =>
      _byCurrency.containsKey(currencyCode);
}

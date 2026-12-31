/// The exchange rate of a trip's expense. It is kept as [Trip.localRate]
/// (local units for 1 base unit) but shown the way people quote it, with the
/// stronger currency as the "1": "1 EUR = 151.5 DZD", never
/// "1 DZD = 0.0066 EUR".
abstract final class TripRate {
  /// Local units for 1 base unit at [ratesVsUsd] (units per 1 USD), or null
  /// when a rate is missing. Never goes through Money, which keeps only the
  /// currency's decimals (1 DZD would become 0.01 EUR).
  static double? market(
      String base, String local, Map<String, double> ratesVsUsd) {
    final double? b = ratesVsUsd[base];
    final double? l = ratesVsUsd[local];
    if (b == null || l == null || b <= 0 || l <= 0) return null;
    return l / b;
  }

  /// True when the field should read "1 local = … base".
  static bool inverted(double? localPerBase) =>
      localPerBase != null && localPerBase > 0 && localPerBase < 1;

  /// The number shown in the field, to 4 decimals.
  static double shown(double localPerBase, {required bool inverted}) {
    final double v = inverted ? 1 / localPerBase : localPerBase;
    return (v * 10000).roundToDouble() / 10000;
  }

  /// Local units for 1 base unit, from the number in the field.
  static double? fromShown(double? value, {required bool inverted}) {
    if (value == null || value <= 0) return null;
    return inverted ? 1 / value : value;
  }
}

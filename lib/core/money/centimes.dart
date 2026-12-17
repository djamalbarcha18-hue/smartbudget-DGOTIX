import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';

/// The big unit an amount in centimes is read in.
enum CentimesUnit {
  /// 1 million centimes = 10,000 DA.
  million,

  /// 1 thousand centimes = 10 DA.
  thousand,
}

/// An amount of Algerian dinars as people in Algeria say it: in millions or
/// thousands of centimes (40,100 DA → "4.01 million").
@immutable
class CentimesReading {
  const CentimesReading(this.number, this.unit, {required this.approx});

  /// The figure, Latin digits in the user's number style ("4.01").
  final String number;
  final CentimesUnit unit;

  /// True when [number] was rounded (shown with "≈").
  final bool approx;
}

/// "Show millions and centimes" (Settings → Region & currency), kept on this
/// device and on by default. Only ever applies to the Algerian dinar: every
/// other currency is shown exactly as before. Amounts are always stored in
/// dinars; centimes are only a way of reading and typing them.
abstract final class Centimes {
  static const String _key = 'sb_dzd_centimes';
  static const String _typingKey = 'sb_dzd_type_centimes';

  /// The currency this is for.
  static const String dzd = 'DZD';

  static final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);

  /// True when the user last typed a dinar amount in centimes (the amount
  /// field starts that way next time).
  static bool typing = false;

  /// Read once at start, before the first frame.
  static Future<void> load() async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      enabled.value = p.getBool(_key) ?? true;
      typing = p.getBool(_typingKey) ?? false;
    } catch (_) {
      // Keep the default.
    }
  }

  static Future<void> set(bool on) async {
    enabled.value = on;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setBool(_key, on);
    } catch (_) {
      // Shown for this session; saved next time.
    }
  }

  /// Remembers whether amounts are typed in centimes.
  static Future<void> setTyping(bool on) async {
    typing = on;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setBool(_typingKey, on);
    } catch (_) {
      // Kept for this session.
    }
  }

  /// True when amounts in [currencyCode] get the centimes reading.
  static bool appliesTo(String currencyCode) =>
      enabled.value && currencyCode == dzd;

  /// The reading of [money], or null when there is none: not dinars, the
  /// setting is off, or the amount is under 1,000 DA (small amounts are
  /// clear as they are).
  static CentimesReading? read(Money money) =>
      appliesTo(money.currencyCode) ? readMinor(money.minorUnits) : null;

  /// [minor] dinar minor units — which are centimes — read in millions
  /// (from 10,000 DA, up to two decimals) or thousands (1,000 to 9,999 DA,
  /// whole). The sign is left to the amount shown beside it.
  static CentimesReading? readMinor(int minor) {
    final int c = minor.abs();
    if (c < 100000) return null;
    if (c >= 1000000) {
      final NumberFormat f = NumberFormat('#,##0.##', 'en');
      return CentimesReading(
          MoneyFormatter.style.apply(f.format(c / 1000000)),
          CentimesUnit.million,
          approx: c % 10000 != 0);
    }
    final NumberFormat f = NumberFormat('#,##0', 'en');
    return CentimesReading(
        MoneyFormatter.style.apply(f.format((c / 1000).round())),
        CentimesUnit.thousand,
        approx: c % 1000 != 0);
  }
}

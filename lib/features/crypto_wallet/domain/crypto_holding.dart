import 'package:flutter/foundation.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/wallets/domain/wallet.dart';

/// One coin the user holds (an amount of BTC, ETH, USDT…), kept as savings
/// next to the wallets, like the precious metals. Prices are never stored:
/// the value is worked out from the live quote each time.
@immutable
class CryptoHolding {
  const CryptoHolding({
    required this.id,
    required this.symbol,
    required this.amount,
    this.note = '',
    this.paid,
    this.boughtOn,
    required this.createdAt,
  });

  final String id;

  /// The coin's ticker, upper case ("BTC").
  final String symbol;

  /// How much of the coin is held (up to 8 decimals).
  final double amount;

  /// «Binance», «cold wallet»… optional.
  final String note;

  /// What it all cost, in the user's currency at the time (optional).
  final Money? paid;
  final DateTime? boughtOn;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'symbol': symbol,
        'amount': amount,
        if (note.isNotEmpty) 'note': note,
        if (paid != null) 'paidMinor': paid!.minorUnits,
        if (paid != null) 'paidCurrency': paid!.currencyCode,
        if (boughtOn != null) 'boughtOn': boughtOn!.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory CryptoHolding.fromJson(Map<String, dynamic> json) => CryptoHolding(
        id: json['id'] as String,
        symbol: ((json['symbol'] as String?) ?? 'BTC').toUpperCase(),
        amount: (json['amount'] as num?)?.toDouble() ?? 0,
        note: (json['note'] as String?) ?? '',
        paid: json['paidMinor'] is num
            ? Money((json['paidMinor'] as num).toInt(),
                (json['paidCurrency'] as String?) ?? 'USD')
            : null,
        boughtOn: DateTime.tryParse((json['boughtOn'] as String?) ?? ''),
        createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
            DateTime(2000),
      );
}

/// Which coins are free and which need Pro.
abstract final class CryptoPlan {
  /// Free for everyone; the other coins are PRO.
  static const Set<String> freeCoins = <String>{'BTC', 'ETH', 'USDT'};

  static bool isFree(String symbol) => freeCoins.contains(symbol.toUpperCase());
}

/// A holding's worth and how it moved since it was bought.
@immutable
class CryptoValue {
  const CryptoValue({required this.value, this.cost});

  /// Today's value in the user's currency.
  final Money value;

  /// What was paid, in the same currency (null when not entered or no rate).
  final Money? cost;

  Money? get gain => cost == null
      ? null
      : Money(value.minorUnits - cost!.minorUnits, value.currencyCode);

  /// +0.12 for +12 %; null without a cost.
  double? get gainRatio => cost == null || cost!.minorUnits <= 0
      ? null
      : (value.minorUnits - cost!.minorUnits) / cost!.minorUnits;
}

/// The total of every holding that has a price.
@immutable
class CryptoSummary {
  const CryptoSummary({
    required this.total,
    this.cost,
    this.unpriced = const <String>[],
  });

  final Money total;

  /// What the priced holdings with a known cost were paid, and what those
  /// same holdings are worth now (so the gain compares like with like).
  final ({Money paid, Money value})? cost;

  /// Coins without a price right now (left out of [total], never guessed).
  final List<String> unpriced;

  double? get gainRatio => cost == null || cost!.paid.minorUnits <= 0
      ? null
      : (cost!.value.minorUnits - cost!.paid.minorUnits) /
          cost!.paid.minorUnits;
}

/// Pure valuation (unit-tested).
abstract final class CryptoValuation {
  /// [h] at [usdPrice] in [base], or null without a price or a rate.
  static CryptoValue? value(CryptoHolding h, double? usdPrice, String base,
      Map<String, double> ratesVsUsd) {
    if (usdPrice == null || usdPrice <= 0) return null;
    final Money usd = Money.fromDouble(h.amount * usdPrice, 'USD');
    final Money? v = WalletMath.convert(usd, base, ratesVsUsd);
    if (v == null) return null;
    final Money? p = h.paid;
    final Money? cost = p == null || p.minorUnits <= 0
        ? null
        : WalletMath.convert(p, base, ratesVsUsd);
    return CryptoValue(value: v, cost: cost);
  }

  static CryptoSummary summary(
    List<CryptoHolding> holdings,
    Map<String, double> usdPrices,
    String base,
    Map<String, double> ratesVsUsd,
  ) {
    int total = 0;
    int paid = 0;
    int paidValue = 0;
    bool anyCost = false;
    final List<String> unpriced = <String>[];
    for (final CryptoHolding h in holdings) {
      final CryptoValue? v =
          value(h, usdPrices[h.symbol], base, ratesVsUsd);
      if (v == null) {
        if (!unpriced.contains(h.symbol)) unpriced.add(h.symbol);
        continue;
      }
      total += v.value.minorUnits;
      if (v.cost != null) {
        anyCost = true;
        paid += v.cost!.minorUnits;
        paidValue += v.value.minorUnits;
      }
    }
    return CryptoSummary(
      total: Money(total, base),
      cost: anyCost
          ? (paid: Money(paid, base), value: Money(paidValue, base))
          : null,
      unpriced: unpriced,
    );
  }

  /// A coin amount as typed or shown: up to 8 decimals, no trailing zeros,
  /// a dot as the decimal mark ("0.05", "1200").
  static String amountText(double amount) {
    String s = amount.toStringAsFixed(8);
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '');
      if (s.endsWith('.')) s = s.substring(0, s.length - 1);
    }
    return s;
  }

  /// A typed coin amount. Coins are read with a dot or a comma as the
  /// decimal mark ("0,05" = "0.05"), and never with thousands separators
  /// unless both marks are used ("1,250.5").
  static double? parseAmount(String? text) {
    if (text == null) return null;
    String s = text
        .replaceAll(RegExp(r'[\s  ٬]'), '')
        .replaceAll('٫', '.');
    // Eastern Arabic and Persian digits.
    const String east = '٠١٢٣٤٥٦٧٨٩';
    const String persian = '۰۱۲۳۴۵۶۷۸۹';
    final StringBuffer b = StringBuffer();
    for (final int r in s.runes) {
      final String ch = String.fromCharCode(r);
      final int i = east.indexOf(ch);
      final int j = persian.indexOf(ch);
      b.write(i >= 0 ? '$i' : (j >= 0 ? '$j' : ch));
    }
    s = b.toString();
    if (s.isEmpty) return null;
    final bool dot = s.contains('.');
    final bool comma = s.contains(',');
    if (dot && comma) {
      final String decimal =
          s.lastIndexOf('.') > s.lastIndexOf(',') ? '.' : ',';
      s = s.replaceAll(decimal == '.' ? ',' : '.', '');
      s = s.replaceAll(',', '.');
    } else if (comma) {
      if (','.allMatches(s).length > 1) return null;
      s = s.replaceAll(',', '.');
    } else if ('.'.allMatches(s).length > 1) {
      return null;
    }
    if (!RegExp(r'^\d*\.?\d+$').hasMatch(s) && !RegExp(r'^\d+\.?$').hasMatch(s)) {
      return null;
    }
    return double.tryParse(s);
  }
}

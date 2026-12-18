import 'package:flutter/foundation.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/time/app_clock.dart';

/// Income or expense — the two transaction kinds (mirrors SmartBudget).
enum TransactionType { income, expense }

/// A single financial transaction (domain entity).
///
/// `amount` carries its own currency; an amount in another currency than the
/// base one also carries its base value ([baseAmount]) for totals.
@immutable
class Transaction {
  const Transaction({
    required this.id,
    required this.date,
    required this.type,
    required this.category,
    required this.amount,
    this.description = '',
    this.paymentMethod,
    this.notes,
    this.walletId,
    this.tripId,
    this.splitId,
    this.debtId,
    this.baseAmount,
    this.pastBase = const <String, int>{},
    required this.createdAt,
  });

  final String id;
  final DateTime date;
  final TransactionType type;
  final String category;
  final Money amount;
  final String description;
  final String? paymentMethod;
  final String? notes;

  /// The wallet it moved money in or out of; null = the "General" wallet.
  final String? walletId;

  /// The trip it was spent on, if any (SmartTrip).
  final String? tripId;

  /// One receipt split across categories (food, cleaning, a gift): its
  /// lines are separate transactions sharing this id, so every category's
  /// total and budget stays right.
  final String? splitId;

  /// Bought on credit ("on the tab"): the credit [Debt] it adds to. It
  /// counts as an expense the day it was bought but takes nothing from the
  /// wallet; paying the debt does.
  final String? debtId;

  bool get onCredit => debtId != null;

  /// For an amount in a foreign currency: its value in the base currency at
  /// the rate of the day it was recorded, so reports can include it without
  /// shifting every time exchange rates move. Null when the amount is
  /// already in the base currency (or no rate was known).
  final Money? baseAmount;

  /// Its values in earlier base currencies (code -> minor units), kept when
  /// the base currency changes so [baseAmount] can be replaced without losing
  /// them: switching back finds the value recorded on the day again, instead
  /// of revaluing the past at today's rate.
  final Map<String, int> pastBase;
  final DateTime createdAt;

  bool get isIncome => type == TransactionType.income;

  /// This transaction expressed in [currency] for totals: itself, a copy
  /// carrying its recorded [baseAmount], or null when it has no value there.
  Transaction? inCurrency(String currency) {
    if (amount.currencyCode == currency) return this;
    Money? b = baseAmount;
    if (b == null || b.currencyCode != currency) {
      final int? past = pastBase[currency];
      if (past == null) return null;
      b = Money(past, currency);
    }
    return Transaction(
      id: id,
      date: date,
      type: type,
      category: category,
      amount: b,
      description: description,
      paymentMethod: paymentMethod,
      notes: notes,
      walletId: walletId,
      tripId: tripId,
      splitId: splitId,
      debtId: debtId,
      createdAt: createdAt,
    );
  }
  bool get isExpense => type == TransactionType.expense;

  Transaction copyWith({
    DateTime? date,
    TransactionType? type,
    String? category,
    Money? amount,
    String? description,
    String? paymentMethod,
    String? notes,
    String? walletId,
    bool clearWallet = false,
    String? tripId,
    bool clearTrip = false,
    Money? baseAmount,
    bool clearBase = false,
    Map<String, int>? pastBase,
    String? debtId,
    bool clearDebt = false,
  }) {
    // Values in other currencies only hold for the amount they were taken of.
    final bool sameAmount = amount == null || amount == this.amount;
    return Transaction(
      id: id,
      date: date ?? this.date,
      type: type ?? this.type,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
      walletId: clearWallet ? null : walletId ?? this.walletId,
      tripId: clearTrip ? null : tripId ?? this.tripId,
      splitId: splitId,
      debtId: clearDebt ? null : debtId ?? this.debtId,
      baseAmount: clearBase ? null : baseAmount ?? this.baseAmount,
      pastBase: pastBase ?? (sameAmount ? this.pastBase : const <String, int>{}),
      createdAt: createdAt,
    );
  }

  /// This transaction valued in a new base currency at [value], the value it
  /// had in the previous one kept in [pastBase].
  Transaction revaluedIn(Money value) {
    final Money? old = baseAmount;
    return copyWith(
      baseAmount: value,
      pastBase: <String, int>{
        ...pastBase,
        if (old != null && old.currencyCode != value.currencyCode)
          old.currencyCode: old.minorUnits,
      }..remove(value.currencyCode),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'date': date.toIso8601String(),
        'type': type.name,
        'category': category,
        'amountMinor': amount.minorUnits,
        'currency': amount.currencyCode,
        'description': description,
        'paymentMethod': paymentMethod,
        'notes': notes,
        if (walletId != null) 'walletId': walletId,
        if (tripId != null) 'tripId': tripId,
        if (splitId != null) 'splitId': splitId,
        if (debtId != null) 'debtId': debtId,
        if (baseAmount != null) 'baseMinor': baseAmount!.minorUnits,
        if (baseAmount != null) 'baseCurrency': baseAmount!.currencyCode,
        if (pastBase.isNotEmpty) 'pastBase': pastBase,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      type: TransactionType.values.firstWhere(
        (TransactionType t) => t.name == json['type'],
        orElse: () => TransactionType.expense,
      ),
      category: (json['category'] as String?) ?? '',
      amount: Money(
        (json['amountMinor'] as num?)?.toInt() ?? 0,
        (json['currency'] as String?) ?? 'USD',
      ),
      description: (json['description'] as String?) ?? '',
      paymentMethod: json['paymentMethod'] as String?,
      notes: json['notes'] as String?,
      walletId: json['walletId'] as String?,
      // Absent in records made before trips: they simply have none.
      tripId: json['tripId'] as String?,
      splitId: json['splitId'] as String?,
      debtId: json['debtId'] as String?,
      baseAmount: json['baseMinor'] == null
          ? null
          : Money((json['baseMinor'] as num).toInt(),
              (json['baseCurrency'] as String?) ?? 'USD'),
      pastBase: <String, int>{
        for (final MapEntry<dynamic, dynamic> e
            in ((json['pastBase'] as Map<dynamic, dynamic>?) ??
                    const <dynamic, dynamic>{})
                .entries)
          if (e.key is String && e.value is num)
            e.key as String: (e.value as num).toInt(),
      },
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          AppClock.now(),
    );
  }
}

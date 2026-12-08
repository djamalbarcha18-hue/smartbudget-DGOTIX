import 'dart:convert';

import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/budget/domain/budget_target.dart';
import 'package:smartbudget/features/challenges/domain/challenges.dart';
import 'package:smartbudget/features/daret/domain/daret.dart';
import 'package:smartbudget/features/debts/domain/debt.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/portfolio/domain/project.dart';
import 'package:smartbudget/features/recurring/domain/recurring_rule.dart';
import 'package:smartbudget/features/seasons/domain/season.dart';
import 'package:smartbudget/features/subscriptions/domain/subscription.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/metals/domain/metal_holding.dart';
import 'package:smartbudget/features/metals/domain/metal_sale.dart';
import 'package:smartbudget/features/crypto_wallet/domain/crypto_holding.dart';
import 'package:smartbudget/features/trips/domain/trip.dart';
import 'package:smartbudget/features/wallets/domain/wallet.dart';

/// A complete, portable snapshot of one user's data.
///
/// This is the on-disk backup format. It is deliberately backend-agnostic and
/// pure (no Flutter/IO deps) so it can be unit-tested and reused when a real
/// backend replaces the local dev store.
class BackupData {
  const BackupData({
    required this.exportedAt,
    required this.baseCurrency,
    required this.transactions,
    required this.budgets,
    required this.customIncome,
    required this.customExpense,
    this.goals = const <Goal>[],
    this.debts = const <Debt>[],
    this.projects = const <Project>[],
    this.recurring = const <RecurringRule>[],
    this.seasons = const <SeasonPlan>[],
    this.darets = const <Daret>[],
    this.challenges = const <Challenge>[],
    this.wallets = const <Wallet>[],
    this.walletMoves = const <WalletMove>[],
    this.trips = const <Trip>[],
    this.metals = const <MetalHolding>[],
    this.metalSales = const <MetalSale>[],
    this.crypto = const <CryptoHolding>[],
    this.subscriptions = const <Subscription>[],
    this.skipped = 0,
  });

  /// Records of a backup FILE that couldn't be read and were left out (see
  /// [BackupData.fromJson] with `skipUnreadable`). Never written to a file.
  final int skipped;

  /// Bump when the on-disk shape changes in a breaking way. Adding optional
  /// sections (goals, debts, projects, recurring) is not breaking: older files simply
  /// don't have them and load with those lists empty.
  static const int schemaVersion = 1;

  final DateTime exportedAt;
  final String baseCurrency;
  final List<Transaction> transactions;
  final List<BudgetTarget> budgets;
  final List<String> customIncome;
  final List<String> customExpense;
  final List<Goal> goals;
  final List<Debt> debts;
  final List<Project> projects;
  final List<RecurringRule> recurring;
  final List<SeasonPlan> seasons;
  final List<Daret> darets;
  final List<Challenge> challenges;
  final List<Wallet> wallets;
  final List<WalletMove> walletMoves;
  final List<Trip> trips;

  /// Gold, silver, platinum and palladium kept as savings.
  final List<MetalHolding> metals;
  final List<MetalSale> metalSales;

  /// Coins kept as savings (amounts only; prices are live).
  final List<CryptoHolding> crypto;

  /// Subscriptions to be reminded of (their money is in [recurring]).
  final List<Subscription> subscriptions;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'schemaVersion': schemaVersion,
        'app': 'SmartBudget',
        'exportedAt': exportedAt.toIso8601String(),
        'baseCurrency': baseCurrency,
        'transactions':
            transactions.map((Transaction t) => t.toJson()).toList(),
        'budgets': budgets.map((BudgetTarget b) => b.toJson()).toList(),
        'goals': goals.map((Goal g) => g.toJson()).toList(),
        'debts': debts.map((Debt d) => d.toJson()).toList(),
        'projects': projects.map((Project p) => p.toJson()).toList(),
        'recurring': recurring.map((RecurringRule r) => r.toJson()).toList(),
        'seasons': seasons.map((SeasonPlan p) => p.toJson()).toList(),
        'darets': darets.map((Daret d) => d.toJson()).toList(),
        'challenges': challenges.map((Challenge c) => c.toJson()).toList(),
        'wallets': wallets.map((Wallet w) => w.toJson()).toList(),
        'walletMoves': walletMoves.map((WalletMove m) => m.toJson()).toList(),
        'trips': trips.map((Trip t) => t.toJson()).toList(),
        'metals': metals.map((MetalHolding h) => h.toJson()).toList(),
        'metalSales': metalSales.map((MetalSale s) => s.toJson()).toList(),
        'crypto': crypto.map((CryptoHolding h) => h.toJson()).toList(),
        'subscriptions':
            subscriptions.map((Subscription s) => s.toJson()).toList(),
        'customCategories': <String, dynamic>{
          'income': customIncome,
          'expense': customExpense,
        },
      };

  /// [skipUnreadable] is for a backup file the user imports: one damaged
  /// record is left out (and counted in [skipped]) instead of failing the
  /// whole restore. Cloud sync keeps the strict default: a record it dropped
  /// silently would later look deleted and be removed from every device.
  factory BackupData.fromJson(Map<String, dynamic> json,
      {bool skipUnreadable = false}) {
    int skipped = 0;
    List<T> list<T>(Object? v, T Function(Map<String, dynamic>) from) {
      if (!skipUnreadable) return _list<T>(v, from);
      final List<T> out = <T>[];
      if (v is! List) return out;
      for (final Object? e in v) {
        if (e is! Map<dynamic, dynamic>) continue;
        try {
          out.add(from(e.cast<String, dynamic>()));
        } catch (_) {
          skipped++;
        }
      }
      return out;
    }

    final Map<String, dynamic> cc =
        (json['customCategories'] as Map<dynamic, dynamic>?)
                ?.cast<String, dynamic>() ??
            const <String, dynamic>{};
    return BackupData(
      exportedAt:
          DateTime.tryParse((json['exportedAt'] as String?) ?? '') ??
              AppClock.now(),
      baseCurrency: (json['baseCurrency'] as String?) ?? 'USD',
      transactions: list<Transaction>(
          json['transactions'], Transaction.fromJson),
      budgets: list<BudgetTarget>(json['budgets'], BudgetTarget.fromJson),
      customIncome: _strings(cc['income']),
      customExpense: _strings(cc['expense']),
      goals: list<Goal>(json['goals'], Goal.fromJson),
      debts: list<Debt>(json['debts'], Debt.fromJson),
      projects: list<Project>(json['projects'], Project.fromJson),
      recurring:
          list<RecurringRule>(json['recurring'], RecurringRule.fromJson),
      seasons: list<SeasonPlan>(json['seasons'], SeasonPlan.fromJson),
      darets: list<Daret>(json['darets'], Daret.fromJson),
      challenges: list<Challenge>(json['challenges'], Challenge.fromJson),
      wallets: list<Wallet>(json['wallets'], Wallet.fromJson),
      walletMoves: list<WalletMove>(json['walletMoves'], WalletMove.fromJson),
      trips: list<Trip>(json['trips'], Trip.fromJson),
      metals: list<MetalHolding>(json['metals'], MetalHolding.fromJson),
      metalSales: list<MetalSale>(json['metalSales'], MetalSale.fromJson),
      crypto: list<CryptoHolding>(json['crypto'], CryptoHolding.fromJson),
      subscriptions:
          list<Subscription>(json['subscriptions'], Subscription.fromJson),
      skipped: skipped,
    );
  }

  static List<String> _strings(Object? v) =>
      v is List ? v.whereType<String>().toList() : const <String>[];

  static List<T> _list<T>(
    Object? v,
    T Function(Map<String, dynamic>) from,
  ) =>
      v is List
          ? v
              .whereType<Map<dynamic, dynamic>>()
              .map((Map<dynamic, dynamic> e) => from(e.cast<String, dynamic>()))
              .toList()
          : <T>[];
}

/// Pure (de)serialization for [BackupData] and a CSV view of transactions.
abstract final class BackupCodec {
  static String encodeJson(BackupData data) =>
      const JsonEncoder.withIndent('  ').convert(data.toJson());

  static BackupData decodeJson(String raw) {
    final Object? obj = jsonDecode(raw);
    if (obj is! Map<String, dynamic>) {
      throw const FormatException('Not a SmartBudget backup file.');
    }
    const List<String> sections = <String>[
      'transactions',
      'budgets',
      'goals',
      'debts',
      'projects',
      'recurring',
      'seasons',
      'darets',
      'challenges',
      'wallets',
      'trips',
      'metals',
      'crypto',
      'subscriptions',
    ];
    if (!sections.any(obj.containsKey)) {
      throw const FormatException('Backup file is missing expected data.');
    }
    // A file written by a newer app version may hold things this version
    // would misread: refuse it whole instead of restoring half of it.
    final Object? version = obj['schemaVersion'];
    if (version is num && version > BackupData.schemaVersion) {
      throw const FormatException('Backup file is from a newer app version.');
    }
    return BackupData.fromJson(obj, skipUnreadable: true);
  }

  /// A spreadsheet-friendly export of transactions (RFC 4180 quoting).
  static String transactionsToCsv(List<Transaction> txns) {
    const List<String> header = <String>[
      'id',
      'date',
      'type',
      'category',
      'amount',
      'currency',
      'description',
      'paymentMethod',
      'notes',
    ];
    final StringBuffer b = StringBuffer()
      ..writeln(header.map(_csvField).join(','));
    for (final Transaction t in txns) {
      b.writeln(<String>[
        t.id,
        t.date.toIso8601String(),
        t.type.name,
        t.category,
        t.amount.asDouble.toString(),
        t.amount.currencyCode,
        t.description,
        t.paymentMethod ?? '',
        t.notes ?? '',
      ].map(_csvField).join(','));
    }
    return b.toString();
  }

  static String _csvField(String v) {
    if (v.contains(',') ||
        v.contains('"') ||
        v.contains('\n') ||
        v.contains('\r')) {
      return '"${v.replaceAll('"', '""')}"';
    }
    return v;
  }
}

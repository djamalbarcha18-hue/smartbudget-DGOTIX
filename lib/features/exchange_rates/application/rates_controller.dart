import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/money/currency.dart';
import 'package:smartbudget/features/markets/application/markets_controllers.dart';
import 'package:smartbudget/features/markets/domain/market_models.dart';

/// Live-FX status for the exchange-rates screen (never fabricated).
///
/// [liveCodes] are currencies whose value comes from the live mid-market feed,
/// [manualCodes] are currencies the user overrode by hand. Anything in neither
/// set is an indicative seed value.
class FxStatus {
  const FxStatus({
    this.loading = false,
    this.live = false,
    this.error = false,
    this.asOf,
    this.source,
    this.liveCodes = const <String>{},
    this.manualCodes = const <String>{},
  });

  final bool loading;
  final bool live;
  final bool error;
  final DateTime? asOf;
  final String? source;
  final Set<String> liveCodes;
  final Set<String> manualCodes;

  /// Currencies officially pegged to the US dollar. Their seed value is the
  /// peg itself, so it is exact without the network (the Kuwaiti dinar follows
  /// a basket and is not here).
  static const Set<String> usdPegs = <String>{
    'SAR',
    'AED',
    'QAR',
    'BHD',
    'OMR',
    'JOD',
  };

  /// Whether amounts in [code] can be valued from the current rates: USD (the
  /// reference), a USD peg, a rate typed by the user, or one from the live
  /// feed — never a rough indicative default.
  bool trusts(String code) =>
      code == 'USD' ||
      usdPegs.contains(code) ||
      manualCodes.contains(code) ||
      (live && liveCodes.contains(code));

  FxStatus copyWith({
    bool? loading,
    bool? live,
    bool? error,
    DateTime? asOf,
    String? source,
    Set<String>? liveCodes,
    Set<String>? manualCodes,
  }) =>
      FxStatus(
        loading: loading ?? this.loading,
        live: live ?? this.live,
        error: error ?? this.error,
        asOf: asOf ?? this.asOf,
        source: source ?? this.source,
        liveCodes: liveCodes ?? this.liveCodes,
        manualCodes: manualCodes ?? this.manualCodes,
      );
}

/// Live-FX status, published by [RatesController] and read by the UI.
final fxStatusProvider = StateProvider<FxStatus>((ref) => const FxStatus());

/// Exchange rates as "units per 1 USD" (USD = 1.0).
///
/// The map merges three layers, in increasing priority:
///   1. indicative seed defaults (offline-safe),
///   2. live mid-market rates from the keyless FX feed (open.er-api.com),
///   3. the user's manual overrides.
/// Live rates refresh on open (cached ~1h) and via a manual refresh; anything
/// the feed doesn't cover stays indicative rather than fabricated.
final ratesProvider =
    NotifierProvider<RatesController, Map<String, double>>(RatesController.new);

/// All supported currencies ordered strongest → weakest by their value against
/// the US dollar (fewer units per USD = stronger). Uses the live/seed rate map,
/// so the order refines as live rates load. Currencies with no known rate go
/// last (stable order otherwise).
final currenciesByStrengthProvider = Provider<List<Currency>>((ref) {
  final Map<String, double> rates = ref.watch(ratesProvider);
  final List<Currency> list = List<Currency>.of(Currencies.all);
  list.sort((Currency a, Currency b) {
    final double? ra = rates[a.code];
    final double? rb = rates[b.code];
    if (ra == null && rb == null) return a.code.compareTo(b.code);
    if (ra == null) return 1;
    if (rb == null) return -1;
    if (ra <= 0 && rb <= 0) return a.code.compareTo(b.code);
    if (ra <= 0) return 1;
    if (rb <= 0) return -1;
    return ra.compareTo(rb); // ascending units-per-USD → strongest first
  });
  return list;
});

class RatesController extends Notifier<Map<String, double>> {
  /// Persisted user overrides (code -> rate). A dedicated key so we never
  /// mistake a full cached snapshot for hand-entered values.
  static const String _overridesKey = 'sb_rate_overrides';

  /// Persisted last-known live snapshot, for instant display before the network
  /// returns (and as an offline fallback).
  static const String _liveKey = 'sb_rate_live';

  Map<String, double> _overrides = <String, double>{};
  Map<String, double> _live = <String, double>{};

  /// True once the container is gone. The start-up load and the live refresh
  /// finish after awaits, so they must not touch providers or state then
  /// (an account switch, or a test, can end the container mid-refresh).
  bool _gone = false;

  /// Indicative defaults (mirror SmartBudget V1 CURRENCIES).
  static const Map<String, double> _seed = <String, double>{
    'USD': 1.0,
    // Arab currencies (units per 1 USD).
    'DZD': 134.5,
    'SAR': 3.75,
    'AED': 3.6725,
    'QAR': 3.64,
    'KWD': 0.307,
    'BHD': 0.376,
    'OMR': 0.3845,
    'JOD': 0.709,
    'EGP': 48.0,
    'MAD': 9.95,
    'TND': 3.12,
    'LYD': 4.85,
    'IQD': 1310.0,
    'LBP': 89500.0,
    'SYP': 13000.0,
    'SDG': 600.0,
    'YER': 250.0,
    'MRU': 39.7,
    // Global currencies.
    'EUR': 0.92,
    'GBP': 0.79,
    'JPY': 150.0,
    'CNY': 7.2,
    'CHF': 0.88,
    'CAD': 1.36,
    'AUD': 1.52,
    'INR': 83.3,
    'IDR': 16200.0,
    'TRY': 34.0,
    'RUB': 92.0,
    'BRL': 5.4,
    'ZAR': 18.5,
    'SGD': 1.34,
    'KRW': 1350.0,
    'SEK': 10.6,
    'PLN': 3.7,
    'CZK': 21.0,
    'HUF': 360.0,
    'VND': 26000.0,
    'THB': 33.0,
    'PHP': 57.0,
    'BAM': 1.8, // fixed to the euro (1.95583 per euro)
    'ALL': 92.0,
    'KZT': 520.0,
    'UZS': 12500.0,
    'KGS': 87.5,
    'TJS': 9.5,
    'AZN': 1.7, // fixed to the dollar
    'BYN': 3.2,
    'NZD': 1.68,
    'NGN': 1500.0,
    'KES': 129.0,
    'GHS': 12.0,
    'XOF': 600.0, // fixed to the euro (655.957 per euro)
    'XAF': 600.0, // fixed to the euro (655.957 per euro)
    'MXN': 18.5,
    'ARS': 1350.0,
    'COP': 4000.0,
    'CLP': 950.0,
    'PEN': 3.75,
    'MYR': 4.2,
    'PKR': 281.0,
    'IRR': 42000.0, // official rate; the street rate is far higher
    'AFN': 70.0,
    'HKD': 7.8, // pegged to the dollar
    'TWD': 32.0,
  };

  @override
  Map<String, double> build() {
    // Kicks off async load + live refresh; state updates as data arrives.
    _gone = false;
    ref.onDispose(() => _gone = true);
    _init();
    return Map<String, double>.from(_seed);
  }

  Future<void> _init() async {
    await _loadOverrides();
    await _loadCachedLive();
    if (_gone) return;
    _recompute();
    await refresh();
  }

  /// Recomputes the merged rate map: seed < live < manual overrides.
  void _recompute() {
    final Map<String, double> merged = Map<String, double>.from(_seed);
    _live.forEach((String k, double v) {
      if (v > 0) merged[k] = v;
    });
    _overrides.forEach((String k, double v) {
      if (v > 0) merged[k] = v;
    });
    merged['USD'] = 1.0;
    state = merged;
  }

  Future<void> _loadOverrides() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_overridesKey);
      if (raw != null && raw.isNotEmpty) {
        _overrides = _parseRates(jsonDecode(raw));
      }
    } catch (_) {
      // Keep empty overrides.
    }
  }

  Future<void> _loadCachedLive() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_liveKey);
      if (raw == null || raw.isEmpty) return;
      final Map<String, dynamic> m = jsonDecode(raw) as Map<String, dynamic>;
      _live = _parseRates(m['rates']);
      if (_gone) return;
      if (_live.isNotEmpty) {
        // The rates first, then "live": never the built-in ones as live.
        _recompute();
        _publishStatus((FxStatus s) => s.copyWith(
              live: true,
              asOf: DateTime.tryParse('${m['asOf']}'),
              source: m['source'] as String?,
              liveCodes: _live.keys.toSet(),
              manualCodes: _overrides.keys.toSet(),
            ));
      }
    } catch (_) {
      // Non-fatal.
    }
  }

  /// Fetches fresh live rates. [force] bypasses the FX cache (manual refresh).
  Future<void> refresh({bool force = false}) async {
    if (_gone) return;
    _publishStatus((FxStatus s) => s.copyWith(loading: true, error: false));
    if (force) {
      await ref.read(rateCacheProvider).clearAll();
      if (_gone) return;
    }
    try {
      final FxSnapshot snap =
          await ref.read(fxRatesRepositoryProvider).latestVsUsd();
      if (_gone) return;
      _live = Map<String, double>.from(snap.ratesPerUsd)
        ..removeWhere((String k, double v) => v <= 0);
      await _persistLive(snap);
      if (_gone) return;
      _recompute(); // before they are announced as live
      _publishStatus((FxStatus s) => s.copyWith(
            loading: false,
            live: _live.isNotEmpty,
            error: false,
            asOf: snap.updatedAt,
            source: snap.source,
            liveCodes: _live.keys.toSet(),
            manualCodes: _overrides.keys.toSet(),
          ));
    } catch (_) {
      // Keep whatever we have (cached live or indicative); flag the error.
      _publishStatus((FxStatus s) => s.copyWith(loading: false, error: true));
    }
  }

  /// Sets a manual override for [code] (USD is the fixed reference).
  Future<void> setRate(String code, double rate) async {
    if (code == 'USD' || rate <= 0) return;
    _overrides = <String, double>{..._overrides, code: rate};
    _recompute();
    _publishStatus(
        (FxStatus s) => s.copyWith(manualCodes: _overrides.keys.toSet()));
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_overridesKey, jsonEncode(_overrides));
    } catch (_) {
      // Non-fatal.
    }
  }

  /// Removes a manual override for [code], reverting to the live/indicative value.
  Future<void> clearOverride(String code) async {
    if (!_overrides.containsKey(code)) return;
    _overrides = <String, double>{..._overrides}..remove(code);
    _recompute();
    _publishStatus(
        (FxStatus s) => s.copyWith(manualCodes: _overrides.keys.toSet()));
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_overridesKey, jsonEncode(_overrides));
    } catch (_) {
      // Non-fatal.
    }
  }

  Future<void> _persistLive(FxSnapshot snap) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _liveKey,
        jsonEncode(<String, dynamic>{
          'rates': _live,
          'asOf': snap.updatedAt.toIso8601String(),
          'source': snap.source,
        }),
      );
    } catch (_) {
      // Non-fatal.
    }
  }

  void _publishStatus(FxStatus Function(FxStatus) update) {
    if (_gone) return;
    final StateController<FxStatus> ctrl = ref.read(fxStatusProvider.notifier);
    ctrl.state = update(ctrl.state);
  }

  static Map<String, double> _parseRates(Object? raw) {
    final Map<String, double> out = <String, double>{};
    if (raw is Map) {
      raw.forEach((Object? k, Object? v) {
        final double? d = (v is num) ? v.toDouble() : double.tryParse('$v');
        if (k is String && d != null && d > 0) out[k] = d;
      });
    }
    return out;
  }
}

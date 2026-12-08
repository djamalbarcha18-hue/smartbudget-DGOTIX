import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/features/markets/domain/market_config.dart';

/// The coins shown in Markets › Crypto, chosen by the user and kept on this
/// device only (no account, no server).
final cryptoWatchlistProvider =
    NotifierProvider<CryptoWatchlist, List<String>>(CryptoWatchlist.new);

class CryptoWatchlist extends Notifier<List<String>> {
  static const String _key = 'sb_crypto_watch';

  /// Shown until the user picks their own.
  static const List<String> defaults = <String>[
    'BTC',
    'ETH',
    'USDT',
    'USDC',
    'BNB',
    'SOL',
  ];

  @override
  List<String> build() {
    _load();
    return defaults;
  }

  Future<void> _load() async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      final List<String>? saved = p.getStringList(_key);
      if (saved != null) state = normalize(saved);
    } catch (_) {
      // Storage unavailable: the default coins stay.
    }
  }

  /// Shows or hides [symbol]. At least one coin always stays.
  Future<void> toggle(String symbol) async {
    final List<String> next = state.contains(symbol)
        ? (<String>[...state]..remove(symbol))
        : <String>[...state, symbol];
    if (next.isEmpty) return;
    state = normalize(next);
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setStringList(_key, state);
    } catch (_) {}
  }

  /// Known coins only, in the app's order, never empty.
  static List<String> normalize(Iterable<String> symbols) {
    final Set<String> wanted =
        symbols.map((String s) => s.toUpperCase()).toSet();
    final List<String> out = <String>[
      for (final CryptoAsset a in MarketConfig.crypto)
        if (wanted.contains(a.symbol)) a.symbol,
    ];
    return out.isEmpty ? defaults : out;
  }
}

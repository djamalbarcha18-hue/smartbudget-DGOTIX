import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/features/auth/application/auth_controller.dart';

/// How the home card shows the month (the figures are the same in each).
enum HomeCardStyle {
  /// The dark bank-card style (the default).
  premium,

  /// Two rings: spent share and month share.
  ring,

  /// Four figures with the change from last month.
  tiles,
}

/// The premium card's colour. [theme] follows the app theme; the others are
/// deep solid colours, the same in light and dark mode.
enum HomeCardColor {
  theme(null),
  midnight(Color(0xFF14161B)),
  emerald(Color(0xFF0B3B2E)),
  amethyst(Color(0xFF2B1D4E)),
  gold(Color(0xFF3A2C12)),
  burgundy(Color(0xFF4A1426));

  const HomeCardColor(this.base);
  final Color? base;
}

/// The quiet rows under the home card.
enum HomeRow { health, goals, due }

@immutable
class HomeCardPrefs {
  const HomeCardPrefs({
    this.style = HomeCardStyle.premium,
    this.color = HomeCardColor.theme,
    this.rows = HomeRow.values,
    this.hiddenRows = const <HomeRow>{},
  });

  final HomeCardStyle style;
  final HomeCardColor color;

  /// The rows in the order they are shown.
  final List<HomeRow> rows;
  final Set<HomeRow> hiddenRows;

  static const HomeCardPrefs defaults = HomeCardPrefs();

  HomeCardPrefs copyWith({
    HomeCardStyle? style,
    HomeCardColor? color,
    List<HomeRow>? rows,
    Set<HomeRow>? hiddenRows,
  }) =>
      HomeCardPrefs(
        style: style ?? this.style,
        color: color ?? this.color,
        rows: rows ?? this.rows,
        hiddenRows: hiddenRows ?? this.hiddenRows,
      );

  /// Stored as one short text: "style|color|rows|hidden".
  String encode() => <String>[
        style.name,
        color.name,
        rows.map((HomeRow r) => r.name).join(','),
        hiddenRows.map((HomeRow r) => r.name).join(','),
      ].join('|');

  /// Unknown or damaged values fall back to the defaults, part by part.
  static HomeCardPrefs decode(String? raw) {
    if (raw == null || raw.isEmpty) return defaults;
    final List<String> p = raw.split('|');
    T? pick<T extends Enum>(List<T> values, String? name) {
      for (final T v in values) {
        if (v.name == name) return v;
      }
      return null;
    }

    List<HomeRow> listOf(String? s) => <HomeRow>[
          for (final String n in (s ?? '').split(','))
            if (pick(HomeRow.values, n) != null) pick(HomeRow.values, n)!,
        ];
    final List<HomeRow> order = listOf(p.length > 2 ? p[2] : null);
    // Every row once: the stored order, then any row it does not have.
    final List<HomeRow> rows = <HomeRow>[
      ...order.toSet(),
      ...HomeRow.values.where((HomeRow r) => !order.contains(r)),
    ];
    return HomeCardPrefs(
      style: pick(HomeCardStyle.values, p.isNotEmpty ? p[0] : null) ??
          HomeCardStyle.premium,
      color: pick(HomeCardColor.values, p.length > 1 ? p[1] : null) ??
          HomeCardColor.theme,
      rows: rows,
      hiddenRows: listOf(p.length > 3 ? p[3] : null).toSet(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HomeCardPrefs && other.encode() == encode();

  @override
  int get hashCode => encode().hashCode;
}

/// The user's choices for the home card, kept on the device per account
/// (nothing is sent anywhere).
final homeCardPrefsProvider =
    NotifierProvider<HomeCardPrefsController, HomeCardPrefs>(
        HomeCardPrefsController.new);

class HomeCardPrefsController extends Notifier<HomeCardPrefs> {
  late String _key;

  @override
  HomeCardPrefs build() {
    final String userId = ref.watch(authControllerProvider).user?.id ?? 'guest';
    _key = 'sb_home_card_$userId';
    _load();
    return HomeCardPrefs.defaults;
  }

  Future<void> _load() async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      state = HomeCardPrefs.decode(p.getString(_key));
    } catch (_) {
      // Unavailable storage: the defaults.
    }
  }

  Future<void> set(HomeCardPrefs next) async {
    state = next;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setString(_key, next.encode());
    } catch (_) {
      // Non-fatal: kept for this session.
    }
  }
}

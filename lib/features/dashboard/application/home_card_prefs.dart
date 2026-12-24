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

/// The home card's colour (HomeCardPalette draws it). [theme] follows the app
/// theme; the others are deep colours, the same in light and dark mode.
enum HomeCardColor { theme, midnight, forest, emerald, amethyst, gold, burgundy }

/// The quiet rows under the home card.
/// The rows under the home card. (The financial health score moved to the
/// Performance tab; a stored "health" is ignored.)
enum HomeRow { goals, due }

/// The big figure on the home card.
enum HomeHead { safeToday, balance, net, budgetLeft }

/// The small figures on the home card. The first three are the essentials
/// (chosen by default); the rest are extras.
enum HomeFigure {
  income,
  expense,
  net,
  savingsRate,
  spentToday,
  dailyAverage,
  topCategory,
  goals,
  balance,
  budgetLeft;

  bool get essential => index < 3;

  /// The same figure as [head], so never both on the card.
  bool sameAs(HomeHead head) => switch (this) {
        HomeFigure.net => head == HomeHead.net,
        HomeFigure.balance => head == HomeHead.balance,
        HomeFigure.budgetLeft => head == HomeHead.budgetLeft,
        _ => false,
      };

  /// Shown by a row under the card, so not on the card while it is on.
  HomeRow? get row => this == HomeFigure.goals ? HomeRow.goals : null;
}

@immutable
class HomeCardPrefs {
  const HomeCardPrefs({
    this.style = HomeCardStyle.premium,
    this.color = HomeCardColor.theme,
    this.rows = HomeRow.values,
    this.hiddenRows = const <HomeRow>{},
    this.head = HomeHead.safeToday,
    this.figures = defaultFigures,
  });

  /// Three on the premium and ring cards, four on the figures card.
  static const List<HomeFigure> defaultFigures = <HomeFigure>[
    HomeFigure.income,
    HomeFigure.expense,
    HomeFigure.net,
    HomeFigure.savingsRate,
  ];

  final HomeCardStyle style;
  final HomeCardColor color;

  /// The rows in the order they are shown.
  final List<HomeRow> rows;
  final Set<HomeRow> hiddenRows;
  final HomeHead head;

  /// Four slots in order; the premium and ring cards use the first three.
  final List<HomeFigure> figures;

  /// How many slots the style shows.
  int get slots => style == HomeCardStyle.tiles ? 4 : 3;

  static const HomeCardPrefs defaults = HomeCardPrefs();

  HomeCardPrefs copyWith({
    HomeCardStyle? style,
    HomeCardColor? color,
    List<HomeRow>? rows,
    Set<HomeRow>? hiddenRows,
    HomeHead? head,
    List<HomeFigure>? figures,
  }) =>
      HomeCardPrefs(
        style: style ?? this.style,
        color: color ?? this.color,
        rows: rows ?? this.rows,
        hiddenRows: hiddenRows ?? this.hiddenRows,
        head: head ?? this.head,
        figures: figures ?? this.figures,
      );

  /// Stored as one short text: "style|color|rows|hidden|head|figures".
  String encode() => <String>[
        style.name,
        color.name,
        rows.map((HomeRow r) => r.name).join(','),
        hiddenRows.map((HomeRow r) => r.name).join(','),
        head.name,
        figures.map((HomeFigure f) => f.name).join(','),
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
    // Four different figures: the stored ones, then the defaults to fill.
    final List<HomeFigure> stored = <HomeFigure>[
      for (final String n in (p.length > 5 ? p[5] : '').split(','))
        if (pick(HomeFigure.values, n) != null) pick(HomeFigure.values, n)!,
    ];
    final List<HomeFigure> figures = <HomeFigure>{
      ...stored,
      ...defaultFigures,
      ...HomeFigure.values,
    }.take(4).toList();
    return HomeCardPrefs(
      head: pick(HomeHead.values, p.length > 4 ? p[4] : null) ??
          HomeHead.safeToday,
      figures: figures,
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

  /// Goes up with every choice and every account: a read from storage that
  /// started before one never writes over it.
  int _turn = 0;

  @override
  HomeCardPrefs build() {
    _turn++;
    final String userId = ref.watch(authControllerProvider).user?.id ?? 'guest';
    _key = 'sb_home_card_$userId';
    _load();
    return HomeCardPrefs.defaults;
  }

  Future<void> _load() async {
    final int turn = _turn;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      if (turn != _turn) return;
      state = HomeCardPrefs.decode(p.getString(_key));
    } catch (_) {
      // Unavailable storage: the defaults.
    }
  }

  Future<void> set(HomeCardPrefs next) async {
    _turn++;
    state = next;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setString(_key, next.encode());
    } catch (_) {
      // Non-fatal: kept for this session.
    }
  }
}

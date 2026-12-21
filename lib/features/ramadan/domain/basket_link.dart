import 'dart:convert';

import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_basket.dart';

/// A shopping list carried whole by its own link, for the page web/list/.
///
/// It sits after the "#", which browsers never send to a server: nothing is
/// stored anywhere. Only what is in the list goes in: no name, no budget.
///
/// Fields are joined by "-" and use only a-z, 0-9 and ".", so messaging apps
/// keep the link in one piece: version, language, title, currency symbol,
/// then the items ("oil", "oil.2", "oil.2.1400"). Ready-made items go by key
/// (the page has their names); words typed by the user go as "x" + the hex of
/// their UTF-8. The word "home" starts the second kind of items.
abstract final class BasketLink {
  static const String page = '${AppConfig.fallbackUrl}list/';

  /// The most the page reads; far more than a real list.
  static const int maxItems = 150;

  /// [symbol]: the currency's, only when prices go along.
  static String of(
    RamadanBasket basket, {
    required String lang,
    required String title,
    String? symbol,
    int minorPerUnit = 100,
  }) {
    final List<BasketItem> items =
        RamadanBasket.shown(basket.toBuy).take(maxItems).toList();
    final List<String> out = <String>['1', lang, _hex(title), _hex(symbol ?? '')];
    BasketGroup group = BasketGroup.food;
    for (final BasketItem i in items) {
      if (i.group != group) {
        group = i.group;
        out.add(group.name);
      }
      final int? total = symbol == null ? null : i.totalMinor;
      final StringBuffer f =
          StringBuffer(i.name.isEmpty ? i.key : 'x${_hex(i.name)}');
      if (i.quantity != 1 || total != null) f.write('.${_num(i.quantity)}');
      if (total != null) f.write('.${_num(total / minorPerUnit)}');
      out.add('$f');
    }
    return '$page#${out.join('-')}';
  }

  /// 1.5 -> "1p5": the dot is the separator.
  static String _num(double v) => (v == v.roundToDouble()
          ? v.toStringAsFixed(0)
          : v.toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), ''))
      .replaceFirst('.', 'p');

  static String _hex(String s) => <String>[
        for (final int b in utf8.encode(s))
          b.toRadixString(16).padLeft(2, '0'),
      ].join();
}

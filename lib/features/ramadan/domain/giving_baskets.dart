import 'package:smartbudget/features/ramadan/domain/ramadan_basket.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

/// Baskets prepared for families: what goes in one, how many, and how far
/// the work is. No family is ever named.
///
/// An item's quantity and price are those of one basket.
class GivingBaskets {
  const GivingBaskets({
    required this.items,
    this.count = 10,
    this.ready = 0,
    this.given = 0,
    this.fundMinor,
    this.txnIds = const <String>{},
  });

  final List<BasketItem> items;
  final int count;

  /// Baskets filled, and those of them handed over.
  final int ready;
  final int given;

  /// The money at hand, to see how many baskets it makes (null: not said).
  final int? fundMinor;

  /// The expenses recorded for them.
  final Set<String> txnIds;

  static const int maxCount = 9999;

  static List<String> keysFor(BasketRegion r) => <String>[
        if (r == BasketRegion.algeria) 'semolina' else 'flour',
        'oil', 'sugar', 'coffee', 'tea', 'rice', 'tomato', 'lentils',
        'chickpeas', 'dates',
        if (r == BasketRegion.algeria) 'frik',
      ];

  /// The usual dry food. Prices already typed for the home basket are
  /// offered on each item, never counted by themselves.
  factory GivingBaskets.start(BasketRegion region, RamadanBasket? home) {
    final Map<String, int?> typed = <String, int?>{
      if (home != null)
        for (final BasketItem i in home.items)
          i.key: i.priceMinor ?? i.lastPriceMinor,
    };
    return GivingBaskets(items: <BasketItem>[
      for (final String k in keysFor(region))
        BasketItem(key: k, group: BasketGroup.food, lastPriceMinor: typed[k]),
    ]);
  }

  /// The cost of one basket and how many of its items have a price.
  ({int minor, int priced}) get each => RamadanBasket.total(items);

  bool get allPriced => items.isNotEmpty && each.priced == items.length;

  int get totalMinor => each.minor * count;

  /// How many whole baskets [money] makes; null without any price.
  int? affordable(int money) => each.minor <= 0 ? null : money ~/ each.minor;

  /// Everything to buy, for all the baskets together.
  RamadanBasket shopping(BasketRegion region) =>
      RamadanBasket(region: region, items: <BasketItem>[
        for (final BasketItem i in items)
          i.copyWith(quantity: i.quantity * count, state: BasketState.need),
      ]);

  int recorded(List<Transaction> txns, String currency) {
    int sum = 0;
    for (final Transaction t in txns) {
      if (!txnIds.contains(t.id)) continue;
      sum += t.inCurrency(currency)?.amount.minorUnits ?? 0;
    }
    return sum;
  }

  /// Handed over never passes ready, ready never passes the count.
  GivingBaskets copyWith({
    List<BasketItem>? items,
    int? count,
    int? ready,
    int? given,
    int? fundMinor,
    Set<String>? txnIds,
  }) {
    final int n = (count ?? this.count).clamp(1, maxCount);
    final int done = (ready ?? this.ready).clamp(0, n);
    return GivingBaskets(
      items: items ?? this.items,
      count: n,
      ready: done,
      given: (given ?? this.given).clamp(0, done),
      fundMinor: fundMinor ?? this.fundMinor,
      txnIds: txnIds ?? this.txnIds,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'n': count,
        'items': <Map<String, dynamic>>[
          for (final BasketItem i in items) i.toJson(),
        ],
        if (ready > 0) 'ready': ready,
        if (given > 0) 'given': given,
        if (fundMinor != null) 'fund': fundMinor,
        if (txnIds.isNotEmpty) 'txns': txnIds.toList(),
      };

  static GivingBaskets fromJson(Map<dynamic, dynamic> j) {
    int n(String k, int or) => (j[k] as num?)?.toInt() ?? or;
    return GivingBaskets(
      items: <BasketItem>[
        for (final Object? i
            in (j['items'] as List<dynamic>?) ?? const <dynamic>[])
          if (i is Map) BasketItem.fromJson(i),
      ],
      fundMinor: (j['fund'] as num?)?.toInt(),
      txnIds: <String>{
        for (final Object? t
            in (j['txns'] as List<dynamic>?) ?? const <dynamic>[])
          '$t',
      },
    ).copyWith(count: n('n', 1), ready: n('ready', 0), given: n('given', 0));
  }
}

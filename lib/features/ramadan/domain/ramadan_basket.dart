/// The Ramadan basket: a shopping list kept with the Ramadan plan.
///
/// The app never suggests a price: every price is one the user typed. The
/// names of the ready-made items are in the presentation layer, by [key].
library;

enum BasketGroup { food, home }

/// Which local extras the list starts with.
enum BasketRegion {
  common,
  algeria,
  gulf;

  /// Suggested from the currency; the user can change it.
  static BasketRegion ofCurrency(String code) => switch (code) {
        'DZD' => BasketRegion.algeria,
        'SAR' || 'AED' || 'KWD' || 'QAR' || 'BHD' || 'OMR' => BasketRegion.gulf,
        _ => BasketRegion.common,
      };
}

enum BasketState {
  /// To buy.
  need,

  /// Already at home: not bought, not counted.
  have,
  bought,
}

class BasketItem {
  const BasketItem({
    required this.key,
    required this.group,
    this.name = '',
    this.quantity = 1,
    this.priceMinor,
    this.lastPriceMinor,
    this.state = BasketState.need,
    this.txnId,
  });

  /// A ready-made item's key, or "own-…" for one the user added.
  final String key;
  final BasketGroup group;

  /// Only for the user's own items.
  final String name;
  final double quantity;

  /// The price of one, as typed by the user (null: none).
  final int? priceMinor;

  /// The price typed for an earlier list, offered but never counted.
  final int? lastPriceMinor;
  final BasketState state;

  /// The expense it was recorded in.
  final String? txnId;

  int? get totalMinor =>
      priceMinor == null ? null : (priceMinor! * quantity).round();

  BasketItem copyWith({
    double? quantity,
    int? priceMinor,
    bool clearPrice = false,
    int? lastPriceMinor,
    BasketState? state,
    String? txnId,
    bool clearTxn = false,
  }) =>
      BasketItem(
        key: key,
        group: group,
        name: name,
        quantity: quantity ?? this.quantity,
        priceMinor: clearPrice ? null : priceMinor ?? this.priceMinor,
        lastPriceMinor: lastPriceMinor ?? this.lastPriceMinor,
        state: state ?? this.state,
        txnId: clearTxn ? null : txnId ?? this.txnId,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'k': key,
        'g': group.name,
        if (name.isNotEmpty) 'n': name,
        if (quantity != 1) 'q': quantity,
        if (priceMinor != null) 'p': priceMinor,
        if (lastPriceMinor != null) 'l': lastPriceMinor,
        if (state != BasketState.need) 's': state.name,
        if (txnId != null) 't': txnId,
      };

  static BasketItem fromJson(Map<dynamic, dynamic> j) => BasketItem(
        key: '${j['k']}',
        group: BasketGroup.values.asNameMap()[j['g']] ?? BasketGroup.food,
        name: (j['n'] as String?) ?? '',
        quantity: (j['q'] as num?)?.toDouble() ?? 1,
        priceMinor: (j['p'] as num?)?.toInt(),
        lastPriceMinor: (j['l'] as num?)?.toInt(),
        state: BasketState.values.asNameMap()[j['s']] ?? BasketState.need,
        txnId: j['t'] as String?,
      );
}

class RamadanBasket {
  const RamadanBasket({required this.region, required this.items});

  final BasketRegion region;
  final List<BasketItem> items;

  static const List<String> commonFood = <String>[
    'dates', 'rice', 'flour', 'oil', 'sugar', 'tea', 'coffee', 'lentils',
    'chickpeas', 'tomato', 'spices', 'nuts', 'meat', 'milk', 'veg',
  ];
  static const List<String> commonHome = <String>[
    'dish', 'laundry', 'floor', 'bags', 'boxes',
  ];
  static const List<String> algeriaFood = <String>[
    'frik', 'diouls', 'semolina', 'prunes', 'blossom', 'raselhanout',
  ];
  static const List<String> gulfFood = <String>[
    'cardamom', 'samosa', 'harees', 'jareesh', 'laban',
  ];

  static List<String> extrasOf(BasketRegion r) => switch (r) {
        BasketRegion.common => const <String>[],
        BasketRegion.algeria => algeriaFood,
        BasketRegion.gulf => gulfFood,
      };

  factory RamadanBasket.start(BasketRegion region) => RamadanBasket(
        region: region,
        items: <BasketItem>[
          for (final String k in extrasOf(region))
            BasketItem(key: k, group: BasketGroup.food),
          for (final String k in commonFood)
            BasketItem(key: k, group: BasketGroup.food),
          for (final String k in commonHome)
            BasketItem(key: k, group: BasketGroup.home),
        ],
      );

  RamadanBasket withItems(List<BasketItem> items) =>
      RamadanBasket(region: region, items: items);

  RamadanBasket withItem(BasketItem item) => withItems(<BasketItem>[
        for (final BasketItem i in items) i.key == item.key ? item : i,
      ]);

  /// Other local extras. Anything the user touched (a price, a state) stays.
  RamadanBasket inRegion(BasketRegion next) {
    final Set<String> local = <String>{...algeriaFood, ...gulfFood};
    final List<BasketItem> kept = <BasketItem>[
      for (final BasketItem i in items)
        if (!local.contains(i.key) ||
            i.priceMinor != null ||
            i.lastPriceMinor != null ||
            i.state != BasketState.need)
          i,
    ];
    final Set<String> has = <String>{for (final BasketItem i in kept) i.key};
    return RamadanBasket(region: next, items: <BasketItem>[
      for (final String k in extrasOf(next))
        if (!has.contains(k)) BasketItem(key: k, group: BasketGroup.food),
      ...kept,
    ]);
  }

  /// A new list: the same items to buy again, their prices only remembered.
  RamadanBasket restarted() => withItems(<BasketItem>[
        for (final BasketItem i in items)
          BasketItem(
            key: i.key,
            group: i.group,
            name: i.name,
            quantity: i.quantity,
            lastPriceMinor: i.priceMinor ?? i.lastPriceMinor,
          ),
      ]);

  /// Bought again every week; the rest is bought once.
  static const Set<String> fresh = <String>{'meat', 'milk', 'veg', 'laban'};

  /// A new week: only the fresh items go back on the list.
  RamadanBasket freshAgain() => withItems(<BasketItem>[
        for (final BasketItem i in items)
          fresh.contains(i.key) && i.state == BasketState.bought
              ? BasketItem(
                  key: i.key,
                  group: i.group,
                  quantity: i.quantity,
                  lastPriceMinor: i.priceMinor ?? i.lastPriceMinor,
                )
              : i,
      ]);

  /// Everything but what is already at home.
  List<BasketItem> get wanted => <BasketItem>[
        for (final BasketItem i in items)
          if (i.state != BasketState.have) i,
      ];

  List<BasketItem> get toBuy => <BasketItem>[
        for (final BasketItem i in items)
          if (i.state == BasketState.need) i,
      ];

  /// What is sent to the family: what is left to buy, or, once everything is
  /// bought, the whole list (empty only when nothing was ever to buy).
  RamadanBasket get toSend => toBuy.isNotEmpty
      ? this
      : withItems(<BasketItem>[
          for (final BasketItem i in wanted)
            i.copyWith(state: BasketState.need),
        ]);

  int get boughtCount =>
      items.where((BasketItem i) => i.state == BasketState.bought).length;

  /// Bought and not in a recorded expense. An expense deleted since then
  /// ([known] holds the ones that exist) makes its items unrecorded again.
  List<BasketItem> unrecorded(Set<String> known) => <BasketItem>[
        for (final BasketItem i in items)
          if (i.state == BasketState.bought &&
              (i.txnId == null || !known.contains(i.txnId)))
            i,
      ];

  /// The expenses the bought items were recorded in.
  Set<String> get txnIds => <String>{
        for (final BasketItem i in items)
          if (i.state == BasketState.bought && i.txnId != null) i.txnId!,
      };

  /// In the order the list is shown: one kind of item after the other.
  static List<BasketItem> shown(Iterable<BasketItem> of) => <BasketItem>[
        for (final BasketGroup g in BasketGroup.values)
          for (final BasketItem i in of)
            if (i.group == g) i,
      ];

  /// The sum of [of] and how many of them have a price.
  static ({int minor, int priced}) total(Iterable<BasketItem> of) {
    int minor = 0, priced = 0;
    for (final BasketItem i in of) {
      final int? t = i.totalMinor;
      if (t == null) continue;
      minor += t;
      priced++;
    }
    return (minor: minor, priced: priced);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'region': region.name,
        'items': <Map<String, dynamic>>[
          for (final BasketItem i in items) i.toJson(),
        ],
      };

  static RamadanBasket fromJson(Map<dynamic, dynamic> j) => RamadanBasket(
        region:
            BasketRegion.values.asNameMap()[j['region']] ?? BasketRegion.common,
        items: <BasketItem>[
          for (final Object? i in (j['items'] as List<dynamic>?) ?? const <dynamic>[])
            if (i is Map) BasketItem.fromJson(i),
        ],
      );
}

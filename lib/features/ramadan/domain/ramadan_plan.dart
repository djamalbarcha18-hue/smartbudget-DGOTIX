import 'dart:math';

import 'package:smartbudget/features/ramadan/domain/giving_baskets.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_basket.dart';
import 'package:smartbudget/features/seasons/domain/season.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

/// Calendar days from [a] to [b], whatever the clock changes in between.
int daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day)
        .difference(DateTime.utc(a.year, a.month, a.day))
        .inDays;

DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// What a Ramadan plan adds to its [SeasonPlan] (kept inside it, so it syncs
/// and is backed up with the seasons): the budget split in five stages
/// (before Ramadan, then its four weeks) and the basket.
class RamadanDetails {
  const RamadanDetails({
    required this.shares,
    required this.categories,
    this.included = const <String>{},
    this.excluded = const <String>{},
    this.from,
    this.basket,
    this.giving,
    this.dailyPrices = const <String, int>{},
    this.ownDaily = const <String, String>{},
    this.eid = 0,
  });

  /// The money set aside for Eid (minor units; 0: none). It is part of the
  /// season's budget, next to the stages: [shares] plus [eid] make it.
  /// Clothes and gifts ([eidCategories]) and whatever is spent on the days of
  /// Eid count here, not in the weeks.
  final int eid;

  /// What Eid money is for: the children's clothes and the gifts.
  static const List<String> eidCategories = <String>['الملابس', 'الهدايا'];

  /// The stages and Eid together: the season's budget.
  int get total => shares.fold(eid, (int a, int b) => a + b);

  /// Minor units per stage; they add up to the season's budget.
  final List<int> shares;

  /// Expense categories counted from the first day of Ramadan.
  final List<String> categories;

  /// Transactions counted, or left out, by the user's choice.
  final Set<String> included;
  final Set<String> excluded;

  /// A plan made during Ramadan counts from this day (null: from its start).
  final DateTime? from;
  final RamadanBasket? basket;

  /// Baskets prepared for families (null: none).
  final GivingBaskets? giving;

  /// Small daily buys (bread, qalb el louz…): the last amount typed for
  /// each, and the ones the user added (key -> name).
  final Map<String, int> dailyPrices;
  final Map<String, String> ownDaily;

  /// Food, clothes, giving and gifts: what Ramadan and Eid change. Never
  /// rent or bills.
  static const List<String> defaultCategories = <String>[
    'الطعام',
    'المنظفات ومستلزمات المنزل',
    'الملابس',
    'صدقة وتبرّعات',
    'زكاة',
    'الهدايا',
  ];

  RamadanDetails copyWith({
    List<int>? shares,
    List<String>? categories,
    Set<String>? included,
    Set<String>? excluded,
    RamadanBasket? basket,
    GivingBaskets? giving,
    Map<String, int>? dailyPrices,
    Map<String, String>? ownDaily,
    int? eid,
  }) =>
      RamadanDetails(
        shares: shares ?? this.shares,
        categories: categories ?? this.categories,
        included: included ?? this.included,
        excluded: excluded ?? this.excluded,
        from: from,
        basket: basket ?? this.basket,
        giving: giving ?? this.giving,
        dailyPrices: dailyPrices ?? this.dailyPrices,
        ownDaily: ownDaily ?? this.ownDaily,
        eid: eid ?? this.eid,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'shares': shares,
        'categories': categories,
        if (included.isNotEmpty) 'in': included.toList(),
        if (excluded.isNotEmpty) 'out': excluded.toList(),
        if (from != null) 'from': from!.toIso8601String(),
        if (basket != null) 'basket': basket!.toJson(),
        if (giving != null) 'giving': giving!.toJson(),
        if (dailyPrices.isNotEmpty) 'daily': dailyPrices,
        if (ownDaily.isNotEmpty) 'ownDaily': ownDaily,
        if (eid > 0) 'eid': eid,
      };

  /// Null when [v] isn't a usable plan.
  static RamadanDetails? tryParse(Object? v) {
    if (v is! Map) return null;
    final Object? raw = v['shares'];
    if (raw is! List || raw.length != RamadanMath.stages) return null;
    Set<String> ids(Object? x) =>
        x is List ? <String>{for (final Object? i in x) '$i'} : <String>{};
    final Object? b = v['basket'];
    final Object? g = v['giving'];
    final Object? daily = v['daily'];
    final Object? own = v['ownDaily'];
    return RamadanDetails(
      shares: <int>[for (final Object? s in raw) s is num ? s.toInt() : 0],
      categories: ids(v['categories']).toList(),
      included: ids(v['in']),
      excluded: ids(v['out']),
      from: DateTime.tryParse('${v['from']}'),
      basket: b is Map ? RamadanBasket.fromJson(b) : null,
      giving: g is Map ? GivingBaskets.fromJson(g) : null,
      dailyPrices: <String, int>{
        if (daily is Map)
          for (final MapEntry<dynamic, dynamic> e in daily.entries)
            if (e.value is num) '${e.key}': (e.value as num).toInt(),
      },
      ownDaily: <String, String>{
        if (own is Map)
          for (final MapEntry<dynamic, dynamic> e in own.entries)
            '${e.key}': '${e.value}',
      },
      eid: v['eid'] is num ? (v['eid'] as num).toInt().clamp(0, 1 << 52) : 0,
    );
  }
}

/// How one stage stands.
class RamadanStage {
  const RamadanStage({
    required this.index,
    required this.share,
    required this.budget,
    required this.spent,
    required this.done,
    required this.current,
  });

  /// 0 = before Ramadan, 1..4 = its weeks.
  final int index;
  final int share;

  /// The share, plus what the stage before left (or minus what it overspent)
  /// once this stage has begun.
  final int budget;
  final int spent;
  final bool done;
  final bool current;

  int get left => budget - spent;
}

abstract final class RamadanMath {
  static const int stages = 5;

  /// The suggested split (percent): a starting point the user edits.
  static const List<int> weights = <int>[20, 22, 16, 18, 24];

  /// A season runs to the third day of Eid (see [SeasonCalendar]).
  static const int eidDays = 3;

  static int daysOf(DateTime start, DateTime end) =>
      daysBetween(start, end) + 1 - eidDays;

  static DateTime endOf(DateTime start, int days) =>
      addDays(start, days - 1 + eidDays);

  /// 1..30 in Ramadan, 0 or less before it, more than its days after it.
  static int dayNumber(DateTime start, DateTime today) =>
      daysBetween(start, today) + 1;

  static int stageOfDay(int day) => day < 1
      ? 0
      : day <= 7
          ? 1
          : day <= 14
              ? 2
              : day <= 21
                  ? 3
                  : 4;

  /// [total] over the stages from [from] on, in proportion to [by]. Rounding
  /// goes to the last week, so the shares always add up to [total].
  static List<int> split(int total, {int from = 0, List<int> by = weights}) {
    final List<int> out = List<int>.filled(stages, 0);
    int sum = 0;
    for (int i = from; i < stages; i++) {
      sum += by[i];
    }
    final List<int> w = sum > 0 ? by : weights;
    if (sum <= 0) {
      for (int i = from; i < stages; i++) {
        sum += w[i];
      }
    }
    int given = 0;
    for (int i = from; i < stages - 1; i++) {
      out[i] = total * w[i] ~/ sum;
      given += out[i];
    }
    out[stages - 1] = total - given;
    return out;
  }

  /// A new [total], stages before [from] left as they are. Null when they
  /// already hold more than it.
  static List<int>? rescale(List<int> shares, int total, {int from = 0}) {
    int kept = 0;
    for (int i = 0; i < from; i++) {
      kept += shares[i];
    }
    if (total < kept) return null;
    final List<int> out = split(total - kept, from: from, by: shares);
    for (int i = 0; i < from; i++) {
      out[i] = shares[i];
    }
    return out;
  }

  /// Stage [index] set to [value]; the other open stages share the rest.
  static List<int>? withShare(List<int> shares, int index, int value,
      {int from = 0}) {
    final int total = shares.fold(0, (int a, int b) => a + b);
    final List<int> open = <int>[
      for (int i = from; i < stages; i++)
        if (i != index) i,
    ];
    int kept = value;
    for (int i = 0; i < from; i++) {
      kept += shares[i];
    }
    final int rest = total - kept;
    if (rest < 0 || (open.isEmpty && rest != 0)) return null;
    final List<int> out = List<int>.of(shares)..[index] = value;
    int sum = 0;
    for (final int i in open) {
      sum += shares[i];
    }
    int given = 0;
    for (int n = 0; n < open.length; n++) {
      final int i = open[n];
      if (n == open.length - 1) {
        out[i] = rest - given;
      } else {
        out[i] = sum == 0 ? rest ~/ open.length : rest * shares[i] ~/ sum;
        given += out[i];
      }
    }
    return out;
  }
}

/// The small things bought before iftar, recorded with one tap. Which one an
/// expense was is kept in its id, so its month total needs no extra record.
abstract final class RamadanDaily {
  static const String _mark = '-daily-';
  static const String fitrMark = '-fitr';

  static List<String> keysFor(BasketRegion r) => switch (r) {
        BasketRegion.algeria => const <String>[
            'bread', 'milk1', 'flan', 'qalb', 'zlabia', 'juice',
          ],
        BasketRegion.gulf => const <String>[
            'bread', 'laban1', 'samosa1', 'luqaimat', 'juice',
          ],
        BasketRegion.common => const <String>[
            'bread', 'milk1', 'sweets', 'juice',
          ],
      };

  static String txnId(String base, String key) => '$base$_mark$key';

  static String? keyOf(String txnId) {
    final int at = txnId.indexOf(_mark);
    return at < 0 ? null : txnId.substring(at + _mark.length);
  }

  /// What each one cost over the plan, counted expenses only.
  static Map<String, int> totals(
      List<Transaction> txns, Set<String> counted, String currency) {
    final Map<String, int> out = <String, int>{};
    for (final Transaction t in txns) {
      final String? k = keyOf(t.id);
      if (k == null || !counted.contains(t.id)) continue;
      final Transaction? own = t.inCurrency(currency);
      if (own == null) continue;
      out[k] = (out[k] ?? 0) + own.amount.minorUnits;
    }
    return out;
  }
}

/// A Ramadan plan against the user's own transactions. It only reads them:
/// nothing is recorded twice and the monthly budget doesn't change.
class RamadanReport {
  RamadanReport._({
    required this.stages,
    required this.current,
    required this.day,
    required this.days,
    required this.total,
    required this.spent,
    required this.spentToday,
    required this.available,
    required this.exhausted,
    required this.counted,
    required this.eidBudget,
    required this.eidSpent,
    required this.byCategory,
  });

  /// The Eid money and what went on it (both 0 without an Eid share).
  final int eidBudget;
  final int eidSpent;

  /// Every counted expense by category, largest first.
  final Map<String, int> byCategory;

  bool get hasEid => eidBudget > 0;

  final List<RamadanStage> stages;

  /// 0..4, or 5 once Ramadan is over.
  final int current;

  /// The day of Ramadan (0 or less before it).
  final int day;
  final int days;
  final int total;
  final int spent;
  final int spentToday;

  /// What can still be spent today; negative when today went over. Null
  /// outside Ramadan and when the week's money is gone.
  final int? available;

  /// The week's budget was used up before today.
  final bool exhausted;

  /// Ids of the transactions counted.
  final Set<String> counted;

  bool get ended => current >= RamadanMath.stages;
  int get left => total - spent;

  /// Whether [t], counted, goes to the Eid money rather than to a week:
  /// with an Eid share, clothes and gifts, and anything spent on Eid days.
  static bool forEid(SeasonPlan p, RamadanDetails r, Transaction t) {
    if (r.eid <= 0) return false;
    return RamadanMath.dayNumber(p.start, t.date) >
            RamadanMath.daysOf(p.start, p.end) ||
        RamadanDetails.eidCategories.contains(t.category);
  }

  /// Whether [t] counts by itself, before the user's own choices.
  static bool countsByDefault(SeasonPlan p, RamadanDetails r, Transaction t) {
    if (!t.isExpense) return false;
    final int d = daysBetween(p.start, t.date);
    if (d < 0 || daysBetween(t.date, p.end) < 0) return false;
    if (r.from != null && daysBetween(r.from!, t.date) < 0) return false;
    return r.categories.contains(t.category);
  }

  static bool counts(SeasonPlan p, RamadanDetails r, Transaction t) {
    if (!t.isExpense || r.excluded.contains(t.id)) return false;
    if (daysBetween(t.date, p.end) < 0) return false;
    return r.included.contains(t.id) || countsByDefault(p, r, t);
  }

  factory RamadanReport.of(
      SeasonPlan p, RamadanDetails r, List<Transaction> txns, DateTime today) {
    final int days = RamadanMath.daysOf(p.start, p.end);
    final int day = RamadanMath.dayNumber(p.start, today);
    final int current =
        day > days ? RamadanMath.stages : RamadanMath.stageOfDay(day);

    final List<int> spent = List<int>.filled(RamadanMath.stages, 0);
    final Set<String> counted = <String>{};
    final Map<String, int> byCategory = <String, int>{};
    int spentToday = 0;
    int eidSpent = 0;
    for (final Transaction t in txns) {
      if (!counts(p, r, t)) continue;
      final Transaction? own = t.inCurrency(p.budget.currencyCode);
      if (own == null) continue;
      counted.add(t.id);
      final int amount = own.amount.minorUnits;
      byCategory.update(t.category, (int v) => v + amount,
          ifAbsent: () => amount);
      if (forEid(p, r, t)) {
        eidSpent += amount;
        continue;
      }
      final int n = RamadanMath.dayNumber(p.start, t.date);
      spent[RamadanMath.stageOfDay(n)] += amount;
      if (n == day) spentToday += amount;
    }

    final List<RamadanStage> stages = <RamadanStage>[];
    for (int i = 0; i < RamadanMath.stages; i++) {
      final int carry = i > 0 && i <= current ? stages[i - 1].left : 0;
      stages.add(RamadanStage(
        index: i,
        share: r.shares[i],
        budget: r.shares[i] + carry,
        spent: spent[i],
        done: i < current,
        current: i == current,
      ));
    }

    int? available;
    bool exhausted = false;
    if (current >= 1 && current < RamadanMath.stages) {
      final int lastDay = current == 4 ? days : current * 7;
      final int daysLeft = max(1, lastDay - day + 1);
      final int before = stages[current].left + spentToday;
      if (before <= 0) {
        exhausted = true;
      } else {
        // Rounded down, to whole units once it is a real sum: "1,946", not
        // "1,946.66".
        final int unit = p.budget.currency.minorPerUnit;
        int share = before ~/ daysLeft;
        if (share >= 100 * unit) share -= share % unit;
        available = share - spentToday;
      }
    }

    return RamadanReport._(
      stages: stages,
      current: current,
      day: day,
      days: days,
      total: r.total,
      spent: spent.fold(eidSpent, (int a, int b) => a + b),
      spentToday: spentToday,
      available: available,
      exhausted: exhausted,
      counted: counted,
      eidBudget: r.eid,
      eidSpent: eidSpent,
      byCategory: Map<String, int>.fromEntries(byCategory.entries.toList()
        ..sort((MapEntry<String, int> a, MapEntry<String, int> b) =>
            b.value.compareTo(a.value))),
    );
  }
}

/// Ramadan in one month's budget: the plan's money for that month's days,
/// and the expenses Ramadan counts that month. Those expenses move out of
/// their own categories onto this one line, so the monthly budget follows
/// them once: nothing is stored twice and the month's totals don't change.
class RamadanMonth {
  const RamadanMonth._({
    required this.plan,
    required this.report,
    required this.planned,
    required this.spent,
    required this.ids,
    required this.byCategory,
  });

  /// The key of the line among the budget's categories: not a category name
  /// anyone can type.
  static const String budgetKey = '\u0000ramadan';

  /// Days before Ramadan when its preparation is planned: the three weeks
  /// the feature shows before it.
  static const int prepDays = 21;

  final SeasonPlan plan;

  /// The whole season, for the line's caption.
  final RamadanReport report;

  /// This month's share of the plan.
  final int planned;

  /// What Ramadan counted in this month.
  final int spent;

  /// The expenses on the line (dated in the month).
  final Set<String> ids;

  /// How much each category gives up to the line.
  final Map<String, int> byCategory;

  /// Null when the plan has nothing in [year]/[month].
  static RamadanMonth? of(SeasonPlan p, RamadanDetails r,
      List<Transaction> txns, int year, int month, DateTime today) {
    final DateTime first = DateTime(year, month);
    final DateTime last = DateTime(year, month + 1, 0);
    final int days = RamadanMath.daysOf(p.start, p.end);
    final DateTime start = p.start;

    // A part of [share] spread evenly over [len] days from [from]; summed
    // over the months it gives back [share] exactly.
    int part(int share, DateTime from, int len) {
      if (share == 0 || len <= 0) return 0;
      final int before = daysBetween(from, first).clamp(0, len);
      final int through = (daysBetween(from, last) + 1).clamp(0, len);
      return share * through ~/ len - share * before ~/ len;
    }

    int planned = part(r.shares[0], addDays(start, -prepDays), prepDays);
    for (int w = 1; w <= 3; w++) {
      planned += part(r.shares[w], addDays(start, 7 * (w - 1)), 7);
    }
    planned += part(r.shares[4], addDays(start, 21), days - 21);
    // Eid money: the last week, when Eid clothes are bought, and Eid itself.
    planned += part(r.eid, addDays(start, days - 7), 7 + RamadanMath.eidDays);

    final RamadanReport report = RamadanReport.of(p, r, txns, today);
    int spent = 0;
    final Set<String> ids = <String>{};
    final Map<String, int> byCategory = <String, int>{};
    for (final Transaction t in txns) {
      if (!report.counted.contains(t.id)) continue;
      if (t.date.year != year || t.date.month != month) continue;
      final Transaction? own = t.inCurrency(p.budget.currencyCode);
      if (own == null) continue;
      spent += own.amount.minorUnits;
      ids.add(t.id);
      byCategory.update(t.category, (int v) => v + own.amount.minorUnits,
          ifAbsent: () => own.amount.minorUnits);
    }
    if (planned == 0 && spent == 0) return null;
    return RamadanMonth._(
      plan: p,
      report: report,
      planned: planned,
      spent: spent,
      ids: ids,
      byCategory: byCategory,
    );
  }
}

import 'package:flutter/foundation.dart';

import 'package:smartbudget/core/money/currency.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/print/print_layout.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_allocator.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_cells.dart';

/// The paper a card prints on: A5, A4, A3 or US Letter, for a full-page
/// card (it fills the sheet, proportions kept) as for real-size jars.
enum JarPaper {
  a5,
  a4,
  a3,
  letter;

  String get label => size.label;

  PaperSize get size => switch (this) {
        JarPaper.a5 => PaperSize.a5,
        JarPaper.a4 => PaperSize.a4,
        JarPaper.a3 => PaperSize.a3,
        JarPaper.letter => PaperSize.letter,
      };

  /// ISO proportions (√2): a full-page card fills these to the edge;
  /// Letter is a little wider, so the card is centred on it.
  bool get iso => this != JarPaper.letter;
}

/// A printable savings card: a target split into numbered jars, each ticked
/// off as it is saved (DGOTIX Digital Store · Savings Jars).
///
/// The jars' amounts are stored, not recomputed on every read, so a saved
/// card never changes by itself; only [JarCard.resplit] (asked for by the
/// user) lays them out again.
@immutable
class JarCard {
  const JarCard({
    required this.id,
    required this.name,
    required this.currencyCode,
    required this.targetMinor,
    required this.split,
    required this.seed,
    required this.jars,
    required this.createdAt,
    required this.updatedAt,
    this.done = const <int>{},
    this.themeId = 'classicBlue',
    this.owner = '',
    this.note = '',
    this.paper = JarPaper.a4,
    this.landscape = false,
    this.lang,
    this.accent,
    this.decor = true,
    this.build = JarBuild.fromTarget,
    this.groups = const <JarGroup>[],
    this.order = JarOrder.ascending,
    this.jarMm,
    this.pen = true,
    this.shape,
    this.goal = JarGoal.none,
    this.goalText = '',
    this.layout = const PrintSetup(),
  });

  /// Ids start with this prefix.
  static const String idPrefix = 'jar-';

  final String id;

  /// The challenge's own name (e.g. "New car"). Empty: the card is titled
  /// from its target in its own language ("10 million challenge").
  final String name;
  final String currencyCode;
  final int targetMinor;
  final JarSplit split;

  /// Orders the varied jars (kept so the layout never reshuffles).
  final int seed;

  /// Each jar's amount, in minor units; they add up to [targetMinor].
  final List<int> jars;

  /// Indexes (0-based) of the jars already saved.
  final Set<int> done;
  final String themeId;

  /// Optional, printed on the card.
  final String owner;
  final String note;
  final JarPaper paper;
  final bool landscape;

  /// The card's language code (one of the app's languages), or null: the
  /// app's language. A card can be printed in another language than the app.
  final String? lang;

  /// The user's own colour for the template (ARGB), or null: the template's.
  final int? accent;

  /// The template's hearts, sparkles or coins.
  final bool decor;

  /// How the jars were built; [groups] and [order] are the user's values
  /// for [JarBuild.perJar] (one group) and [JarBuild.mix].
  final JarBuild build;
  final List<JarGroup> groups;
  final JarOrder order;

  /// Each jar's square on paper in millimetres (10 = 1 cm), the card cut out
  /// at that size; null: the jars fill an A4 or A3 page ([paper]).
  final int? jarMm;

  /// Filled in with a pen on the printed card (it prints blank, nothing is
  /// tracked in the app), or tracked in the app (false).
  final bool pen;

  /// The jars' shape, or null: the template's own ([JarCellShape.defaultFor]).
  final JarCellShape? shape;

  /// The little picture beside the title.
  final JarGoal goal;

  /// The user's own goal, when [goal] is [JarGoal.other].
  final String goalText;

  /// How the card sits on its sheet: fit, margins, scale ([PrintLayout]).
  /// A full-page card always fills its sheet inside the margins.
  final PrintSetup layout;

  JarCellShape get cellShape => shape ?? JarCellShape.defaultFor(themeId);

  /// The sizes offered for real-size jars.
  static const List<int> jarSizesMm = <int>[10, 15, 20];
  final DateTime createdAt;
  final DateTime updatedAt;

  Currency get currency => Currencies.byCode(currencyCode);
  int get count => jars.length;
  Money get target => Money(targetMinor, currencyCode);

  int get savedMinor {
    int s = 0;
    for (final int i in done) {
      if (i >= 0 && i < jars.length) s += jars[i];
    }
    return s;
  }

  Money get saved => Money(savedMinor, currencyCode);
  Money get remaining => Money(targetMinor - savedMinor, currencyCode);
  double get progress => targetMinor == 0 ? 0 : savedMinor / targetMinor;
  bool get complete => jars.isNotEmpty && done.length >= jars.length;

  /// The average jar, rounded down to the minor unit.
  Money get average =>
      Money(jars.isEmpty ? 0 : targetMinor ~/ jars.length, currencyCode);

  /// A new card, its jars split from the target.
  factory JarCard.create({
    required String id,
    required String name,
    required String currencyCode,
    required int targetMinor,
    required int count,
    required JarSplit split,
    required int seed,
    required DateTime now,
    String themeId = 'classicBlue',
    int? jarMm,
  }) =>
      JarCard(
        id: id,
        name: name,
        currencyCode: currencyCode,
        targetMinor: targetMinor,
        split: split,
        seed: seed,
        jars: JarAllocator.split(
          targetMinor: targetMinor,
          count: count,
          minorPerUnit: Currencies.byCode(currencyCode).minorPerUnit,
          mode: split,
          seed: seed,
        ),
        themeId: themeId,
        jarMm: jarMm,
        createdAt: now,
        updatedAt: now,
      );

  /// The same card with its jars split again for a new target, count,
  /// currency or split. Ticked jars keep their numbers where they still
  /// exist (the caller asks the user first when any would be lost).
  /// Throws [JarSplitException].
  JarCard resplit({
    int? targetMinor,
    int? count,
    String? currencyCode,
    JarSplit? split,
    int? seed,
    required DateTime now,
  }) {
    final String code = currencyCode ?? this.currencyCode;
    final int n = count ?? jars.length;
    final JarSplit mode = split ?? this.split;
    final int s = seed ?? this.seed;
    final int target = targetMinor ?? this.targetMinor;
    return JarCard(
      id: id,
      name: name,
      currencyCode: code,
      targetMinor: target,
      split: mode,
      seed: s,
      jars: JarAllocator.split(
        targetMinor: target,
        count: n,
        minorPerUnit: Currencies.byCode(code).minorPerUnit,
        mode: mode,
        seed: s,
      ),
      done: done.where((int i) => i < n).toSet(),
      themeId: themeId,
      owner: owner,
      note: note,
      paper: paper,
      landscape: landscape,
      lang: lang,
      accent: accent,
      decor: decor,
      groups: groups,
      order: order,
      jarMm: jarMm,
      pen: pen,
      shape: shape,
      goal: goal,
      goalText: goalText,
      layout: layout,
      createdAt: createdAt,
      updatedAt: now,
    );
  }

  /// The same card built from the user's own values: [groups] (one group
  /// for the same value in every jar), in [order]. The target becomes
  /// what the jars add up to. Throws [JarSplitException].
  JarCard regroup({
    required JarBuild build,
    required List<JarGroup> groups,
    JarOrder? order,
    String? currencyCode,
    int? seed,
    required DateTime now,
  }) {
    final JarOrder o = order ?? this.order;
    final int s = seed ?? this.seed;
    final List<int> list = JarGroups.jars(groups, order: o, seed: s);
    return JarCard(
      id: id,
      name: name,
      currencyCode: currencyCode ?? this.currencyCode,
      targetMinor: JarGroups.totalOf(groups),
      split: split,
      seed: s,
      jars: list,
      done: done.where((int i) => i < list.length).toSet(),
      themeId: themeId,
      owner: owner,
      note: note,
      paper: paper,
      landscape: landscape,
      lang: lang,
      accent: accent,
      decor: decor,
      build: build,
      groups: List<JarGroup>.unmodifiable(groups),
      order: o,
      jarMm: jarMm,
      pen: pen,
      shape: shape,
      goal: goal,
      goalText: goalText,
      layout: layout,
      createdAt: createdAt,
      updatedAt: now,
    );
  }

  /// Jar [index] holding [valueMinor] instead (a long-press edit); the
  /// target follows. Its tick stays.
  JarCard withJar(int index, int valueMinor, DateTime now) {
    if (index < 0 || index >= jars.length || valueMinor <= 0) return this;
    final List<int> next = List<int>.of(jars)..[index] = valueMinor;
    return JarCard(
      id: id,
      name: name,
      currencyCode: currencyCode,
      targetMinor: next.fold<int>(0, (int a, int b) => a + b),
      split: split,
      seed: seed,
      jars: next,
      done: done,
      themeId: themeId,
      owner: owner,
      note: note,
      paper: paper,
      landscape: landscape,
      lang: lang,
      accent: accent,
      decor: decor,
      build: build,
      groups: groups,
      order: order,
      jarMm: jarMm,
      pen: pen,
      shape: shape,
      goal: goal,
      goalText: goalText,
      layout: layout,
      createdAt: createdAt,
      updatedAt: now,
    );
  }

  /// [minor] of this card's currency as the same number in [code]
  /// (100 DZD → 100 USD): only the decimals differ.
  int amountIn(int minor, String code) {
    final int from = currency.minorPerUnit;
    final int to = Currencies.byCode(code).minorPerUnit;
    if (from == to) return minor;
    return (minor * to / from).round();
  }

  /// How many ticked jars a resplit to [count] jars would drop.
  int lostBy(int count) => done.where((int i) => i >= count).length;

  /// The target in another currency, the same number on the card
  /// (10,000 DZD → 10,000 USD): only the decimals differ.
  int targetIn(String code) => amountIn(targetMinor, code);

  JarCard toggle(int index, DateTime now) {
    if (index < 0 || index >= jars.length) return this;
    final Set<int> next = Set<int>.of(done);
    if (!next.remove(index)) next.add(index);
    return copyWith(done: next, updatedAt: now);
  }

  JarCard copyWith({
    String? name,
    Set<int>? done,
    String? themeId,
    String? owner,
    String? note,
    JarPaper? paper,
    bool? landscape,
    String? lang,
    int? accent,
    bool clearAccent = false,
    bool? decor,
    int? jarMm,
    bool fullPage = false,
    bool? pen,
    JarCellShape? shape,
    JarGoal? goal,
    String? goalText,
    PrintSetup? layout,
    DateTime? updatedAt,
  }) =>
      JarCard(
        id: id,
        name: name ?? this.name,
        currencyCode: currencyCode,
        targetMinor: targetMinor,
        split: split,
        seed: seed,
        jars: jars,
        done: done ?? this.done,
        themeId: themeId ?? this.themeId,
        owner: owner ?? this.owner,
        note: note ?? this.note,
        paper: paper ?? this.paper,
        landscape: landscape ?? this.landscape,
        lang: lang ?? this.lang,
        accent: clearAccent ? null : (accent ?? this.accent),
        decor: decor ?? this.decor,
        build: build,
        groups: groups,
        order: order,
        jarMm: fullPage ? null : (jarMm ?? this.jarMm),
        pen: pen ?? this.pen,
        shape: shape ?? this.shape,
        goal: goal ?? this.goal,
        goalText: goalText ?? this.goalText,
        layout: layout ?? this.layout,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'currency': currencyCode,
        'target': targetMinor,
        'split': split.name,
        'seed': seed,
        'jars': jars,
        'done': (done.toList()..sort()),
        'theme': themeId,
        'owner': owner,
        'note': note,
        'paper': paper.name,
        'landscape': landscape,
        if (lang != null) 'lang': lang,
        if (accent != null) 'accent': accent,
        'decor': decor,
        'build': build.name,
        if (groups.isNotEmpty)
          'groups': <Map<String, dynamic>>[
            for (final JarGroup g in groups) g.toJson(),
          ],
        'order': order.name,
        if (jarMm != null) 'jarMm': jarMm,
        'pen': pen,
        if (shape != null) 'shape': shape!.name,
        'goal': goal.name,
        if (goalText.isNotEmpty) 'goalText': goalText,
        if (layout != const PrintSetup()) 'print': layout.toJson(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory JarCard.fromJson(Map<String, dynamic> j) {
    final DateTime created =
        DateTime.tryParse('${j['createdAt']}') ?? DateTime(2026);
    final List<int> jars = <int>[
      for (final Object? v in (j['jars'] as List<dynamic>? ?? const <Object?>[]))
        (v as num).toInt(),
    ];
    return JarCard(
      id: j['id'] as String,
      name: (j['name'] as String?) ?? '',
      currencyCode: (j['currency'] as String?) ?? 'USD',
      targetMinor: (j['target'] as num).toInt(),
      split: JarSplit.values.asNameMap()[j['split']] ?? JarSplit.equal,
      seed: (j['seed'] as num?)?.toInt() ?? 1,
      jars: jars,
      done: <int>{
        for (final Object? v in (j['done'] as List<dynamic>? ?? const <Object?>[]))
          if (v is num && v.toInt() >= 0 && v.toInt() < jars.length) v.toInt(),
      },
      themeId: (j['theme'] as String?) ?? 'classicBlue',
      owner: (j['owner'] as String?) ?? '',
      note: (j['note'] as String?) ?? '',
      paper: JarPaper.values.asNameMap()[j['paper']] ?? JarPaper.a4,
      landscape: j['landscape'] == true,
      lang: j['lang'] as String?,
      accent: (j['accent'] as num?)?.toInt(),
      // Absent in cards made before these options: on.
      decor: j['decor'] != false,
      build: JarBuild.values.asNameMap()[j['build']] ?? JarBuild.fromTarget,
      groups: <JarGroup>[
        for (final Object? g in (j['groups'] as List<dynamic>? ?? const <Object?>[]))
          if (JarGroup.fromJson(g) case final JarGroup x) x,
      ],
      order: JarOrder.values.asNameMap()[j['order']] ?? JarOrder.ascending,
      jarMm: (j['jarMm'] as num?)?.toInt(),
      pen: j['pen'] != false,
      shape: JarCellShape.values.asNameMap()[j['shape']],
      goal: JarGoal.values.asNameMap()[j['goal']] ?? JarGoal.none,
      goalText: (j['goalText'] as String?) ?? '',
      layout: PrintSetup.fromJson(j['print']),
      createdAt: created,
      updatedAt: DateTime.tryParse('${j['updatedAt']}') ?? created,
    );
  }
}

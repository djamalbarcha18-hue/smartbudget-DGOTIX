/// How a savings target is split across the jars of a printable savings
/// card (DGOTIX Digital Store · Savings Jars).
///
/// Pure Dart, in integer minor units: the jars always add up to the target
/// exactly, whatever the currency, the count or the rounding.
library;

enum JarSplit {
  /// Every jar holds the same amount (the remainder spread a step at a time).
  equal,

  /// Jars of different sizes, in round amounts, adding up to the target.
  varied,
}

/// Why a target can't be split.
enum JarSplitError {
  /// No target, or a negative one.
  noTarget,

  /// Fewer than [JarAllocator.minCount] or more than [JarAllocator.maxCount].
  badCount,

  /// Less than one whole unit of the currency per jar.
  tooSmall,
}

class JarSplitException implements Exception {
  const JarSplitException(this.error);
  final JarSplitError error;

  @override
  String toString() => 'JarSplitException($error)';
}

abstract final class JarAllocator {
  /// The sizes offered as presets, and the range a custom count can take.
  static const List<int> presets = <int>[25, 50, 100];
  static const int minCount = 5;
  static const int maxCount = 200;

  /// The mix of jar sizes in [JarSplit.varied], as multiples of the average
  /// jar. The pattern averages exactly 1, so the rounding left to settle at
  /// the end stays small.
  static const List<double> _pattern = <double>[
    0.5, 1.5, 0.75, 1.25, 0.25, 1.75, 1.0, 1.0, //
  ];

  /// Why [targetMinor] can't be split into [count] jars, or null.
  static JarSplitError? check(
      int targetMinor, int count, int minorPerUnit) {
    if (targetMinor <= 0) return JarSplitError.noTarget;
    if (count < minCount || count > maxCount) return JarSplitError.badCount;
    if (targetMinor < count * minorPerUnit) return JarSplitError.tooSmall;
    return null;
  }

  /// A round step for jars worth about [averageMinor] each: a power of ten
  /// about a tenth of the average, never under one whole unit of the
  /// currency. 100,000 DZD a jar → steps of 10,000; 40 USD → steps of 1.
  static int stepFor(int averageMinor, int minorPerUnit) {
    final int averageUnits = averageMinor ~/ minorPerUnit;
    int step = 1;
    while (step * 100 <= averageUnits) {
      step *= 10;
    }
    return step * minorPerUnit;
  }

  /// The step of varied jars: the largest 1 or 5 × a power of ten within an
  /// eighth of the average jar, never under one whole unit. Jars then read
  /// 15, 25, 40… (not 13, 38, 88), or 10,000s for 100,000 DZD jars.
  static int variedStepFor(int averageMinor, int minorPerUnit) {
    final int limit = averageMinor ~/ minorPerUnit ~/ 8;
    int best = 1;
    for (int p = 1; p <= limit; p *= 10) {
      if (p <= limit) best = p;
      if (5 * p <= limit) best = 5 * p;
    }
    return best * minorPerUnit;
  }

  /// The amounts of [count] jars that add up to [targetMinor] exactly.
  ///
  /// [seed] orders the varied jars (the same seed gives the same card, so a
  /// saved card never reshuffles itself). Throws [JarSplitException].
  static List<int> split({
    required int targetMinor,
    required int count,
    required int minorPerUnit,
    JarSplit mode = JarSplit.equal,
    int seed = 1,
  }) {
    final JarSplitError? error = check(targetMinor, count, minorPerUnit);
    if (error != null) throw JarSplitException(error);
    final int average = targetMinor ~/ count;
    final List<int> jars = switch (mode) {
      JarSplit.equal =>
        _equal(targetMinor, count, stepFor(average, minorPerUnit)),
      JarSplit.varied => _varied(targetMinor, count,
          variedStepFor(average, minorPerUnit), seed),
    };
    assert(_sum(jars) == targetMinor);
    return jars;
  }

  static int _sum(List<int> xs) => xs.fold<int>(0, (int a, int b) => a + b);

  /// Floor division (Dart's ~/ rounds toward zero).
  static int _floorDiv(int a, int b) => (a - (a % b)) ~/ b;

  static List<int> _equal(int target, int count, int step) {
    if (target % (count * step) == 0) {
      // A clean split: every jar the same round amount.
      return List<int>.filled(count, target ~/ count);
    }
    final int base = _floorDiv(target, count * step) * step;
    final int rest = target - base * count; // < count * step
    final int bumped = rest ~/ step; // < count
    final int left = rest - bumped * step; // < step
    final List<int> jars = <int>[
      for (int i = 0; i < count; i++) base + (i < bumped ? step : 0),
    ];
    // The few units that don't make a whole step go on the last jar.
    jars[count - 1] += left;
    return jars;
  }

  static List<int> _varied(int target, int count, int step, int seed) {
    final double average = target / count;
    final List<int> jars = <int>[
      for (int i = 0; i < count; i++)
        _roundTo(average * _pattern[i % _pattern.length], step)
            .clamp(step, target),
    ];

    // Settle the difference in round increments (ten steps, five, then
    // one): smallest jars grow first, largest shrink first, never below one
    // step. The jars stay round numbers.
    for (final int inc in <int>[10 * step, 5 * step, step]) {
      int k = _floorDiv(target - _sum(jars), inc);
      while (k != 0) {
        final bool grow = k > 0;
        final List<int> order = List<int>.generate(count, (int i) => i)
          ..sort((int a, int b) =>
              grow ? jars[a].compareTo(jars[b]) : jars[b].compareTo(jars[a]));
        bool moved = false;
        for (final int i in order) {
          if (k == 0) break;
          if (grow) {
            jars[i] += inc;
            k--;
            moved = true;
          } else if (jars[i] - inc >= step) {
            jars[i] -= inc;
            k++;
            moved = true;
          }
        }
        if (!moved) break; // the next, smaller increment takes over
      }
    }
    // What is left (under one step) goes on the largest jar.
    int largest = 0;
    for (int i = 1; i < count; i++) {
      if (jars[i] > jars[largest]) largest = i;
    }
    jars[largest] += target - _sum(jars);

    shuffle(jars, seed);
    return jars;
  }

  static int _roundTo(double v, int step) => (v / step).round() * step;

  /// A small, stable shuffle (the same on every device and every version):
  /// Fisher–Yates driven by a 31-bit LCG.
  static void shuffle(List<int> xs, int seed) {
    int s = (seed & 0x7fffffff) | 1;
    for (int i = xs.length - 1; i > 0; i--) {
      s = (s * 1103515245 + 12345) & 0x7fffffff;
      final int j = s % (i + 1);
      final int t = xs[i];
      xs[i] = xs[j];
      xs[j] = t;
    }
  }
}

/// How a card's jars are built.
enum JarBuild {
  /// A target split into a number of jars ([JarSplit]).
  fromTarget,

  /// The same value in every jar; the target is what they add up to.
  perJar,

  /// The user's own mix: "20 jars of 1,000 + 10 of 2,000…".
  mix,
}

/// The order of a mix's jars on the card.
enum JarOrder { ascending, mixed }

/// [count] jars of [valueMinor] each.
class JarGroup {
  const JarGroup(this.valueMinor, this.count);

  final int valueMinor;
  final int count;

  int get totalMinor => valueMinor * count;

  JarGroup copyWith({int? valueMinor, int? count}) =>
      JarGroup(valueMinor ?? this.valueMinor, count ?? this.count);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'v': valueMinor,
        'n': count,
      };

  static JarGroup? fromJson(Object? j) {
    if (j is! Map) return null;
    final Object? v = j['v'];
    final Object? n = j['n'];
    if (v is! num || n is! num) return null;
    return JarGroup(v.toInt(), n.toInt());
  }

  @override
  bool operator ==(Object other) =>
      other is JarGroup &&
      other.valueMinor == valueMinor &&
      other.count == count;

  @override
  int get hashCode => Object.hash(valueMinor, count);
}

/// Jars from values the user chose ([JarBuild.perJar] and [JarBuild.mix]).
abstract final class JarGroups {
  static int countOf(List<JarGroup> groups) =>
      groups.fold<int>(0, (int a, JarGroup g) => a + g.count);

  static int totalOf(List<JarGroup> groups) =>
      groups.fold<int>(0, (int a, JarGroup g) => a + g.totalMinor);

  /// Why [groups] can't make a card, or null.
  static JarSplitError? check(List<JarGroup> groups) {
    if (groups.isEmpty ||
        groups.any((JarGroup g) => g.valueMinor <= 0 || g.count < 0)) {
      return JarSplitError.noTarget;
    }
    final int n = countOf(groups);
    if (n < JarAllocator.minCount || n > JarAllocator.maxCount) {
      return JarSplitError.badCount;
    }
    return null;
  }

  /// The jars, smallest first or mixed (the same [seed] gives the same
  /// order). Throws [JarSplitException].
  static List<int> jars(List<JarGroup> groups,
      {JarOrder order = JarOrder.ascending, int seed = 1}) {
    final JarSplitError? error = check(groups);
    if (error != null) throw JarSplitException(error);
    final List<int> out = <int>[
      for (final JarGroup g in groups)
        for (int i = 0; i < g.count; i++) g.valueMinor,
    ]..sort();
    if (order == JarOrder.mixed) JarAllocator.shuffle(out, seed);
    return out;
  }
}

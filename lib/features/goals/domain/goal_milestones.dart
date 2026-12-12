import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';

/// goal id → milestone (50, 100) → when it was reached.
typedef MilestoneLog = Map<String, Map<int, DateTime>>;

/// Goal milestones (half way, done): pure, so it is tested on its own.
abstract final class GoalMilestones {
  static const List<int> levels = <int>[50, 100];

  /// How long the news stays in the bell and Smart Focus.
  static const int showDays = 14;

  /// Stands for "reached before this was recorded": never announced, so a
  /// goal already past half way does not suddenly report it as news.
  static final DateTime before = DateTime(2000);

  static int _pct(Goal g) {
    if (g.target.minorUnits <= 0 ||
        g.saved.currencyCode != g.target.currencyCode) {
      return 0;
    }
    return (g.saved.minorUnits * 100 / g.target.minorUnits).floor();
  }

  /// [log] after looking at [goals] at [now]: a milestone crossed now gets
  /// [now]; a goal seen for the first time gets what it has already reached
  /// marked [before]. Deleted goals drop out; a milestone once reached stays.
  static MilestoneLog update(MilestoneLog log, List<Goal> goals, DateTime now) {
    final MilestoneLog out = <String, Map<int, DateTime>>{};
    for (final Goal g in goals) {
      final int pct = _pct(g);
      final Map<int, DateTime>? had = log[g.id];
      final Map<int, DateTime> m = <int, DateTime>{...?had};
      for (final int level in levels) {
        if (pct >= level && !m.containsKey(level)) {
          m[level] = had == null ? before : now;
        }
      }
      out[g.id] = m;
    }
    return out;
  }

  /// The milestones reached within the last [showDays] days, the highest
  /// per goal (done wins over half way).
  static List<AppAlert> alerts(
      List<Goal> goals, MilestoneLog log, DateTime now) {
    final DateTime today = DateTime(now.year, now.month, now.day);
    final List<AppAlert> out = <AppAlert>[];
    for (final Goal g in goals) {
      final Map<int, DateTime>? m = log[g.id];
      if (m == null) continue;
      for (final int level in levels.reversed) {
        final DateTime? at = m[level];
        if (at == null) continue;
        final DateTime day = DateTime(at.year, at.month, at.day);
        if (today.difference(day).inDays < showDays &&
            !day.isBefore(DateTime(2001))) {
          out.add(AppAlert(
            kind: AlertKind.goalMilestone,
            severity: AlertSeverity.success,
            subject: g.name,
            amount: Money(g.saved.minorUnits, g.saved.currencyCode),
            route: '/goals',
            focusKey: '${g.id}:$level',
            date: day,
            ratio: level / 100,
          ));
        }
        break; // the highest reached only
      }
    }
    return out;
  }

  static bool same(MilestoneLog a, MilestoneLog b) {
    if (a.length != b.length) return false;
    for (final MapEntry<String, Map<int, DateTime>> e in a.entries) {
      final Map<int, DateTime>? o = b[e.key];
      if (o == null || o.length != e.value.length) return false;
      for (final MapEntry<int, DateTime> l in e.value.entries) {
        if (o[l.key] != l.value) return false;
      }
    }
    return true;
  }

  static Map<String, dynamic> encode(MilestoneLog log) => <String, dynamic>{
        for (final MapEntry<String, Map<int, DateTime>> e in log.entries)
          e.key: <String, String>{
            for (final MapEntry<int, DateTime> l in e.value.entries)
              '${l.key}': l.value.toIso8601String(),
          },
      };

  static MilestoneLog decode(Object? json) {
    final MilestoneLog out = <String, Map<int, DateTime>>{};
    if (json is! Map) return out;
    for (final MapEntry<dynamic, dynamic> e in json.entries) {
      final Object? v = e.value;
      if (e.key is! String || v is! Map) continue;
      final Map<int, DateTime> m = <int, DateTime>{};
      for (final MapEntry<dynamic, dynamic> l in v.entries) {
        final int? level = int.tryParse('${l.key}');
        final DateTime? at = DateTime.tryParse('${l.value}');
        if (level != null && at != null) m[level] = at;
      }
      out[e.key as String] = m;
    }
    return out;
  }
}

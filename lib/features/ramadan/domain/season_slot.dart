import 'package:smartbudget/features/ramadan/domain/ramadan_plan.dart';
import 'package:smartbudget/features/seasons/domain/season.dart';

enum RamadanPhase {
  /// The three weeks before it.
  before,
  during,

  /// The week from Eid: the result.
  after,

  /// Two more weeks: what was learnt becomes a savings goal.
  next,
}

/// One Ramadan as the app sees it: its first day and length (the user's, when
/// a plan sets them) and the plan itself.
class RamadanMoment {
  const RamadanMoment({
    required this.start,
    required this.end,
    required this.phase,
    this.plan,
  });

  final DateTime start;
  final DateTime end;

  /// Null out of season: the feature is then nowhere in the app.
  final RamadanPhase? phase;
  final SeasonPlan? plan;

  /// How long before it the feature appears.
  static const int leadDays = 21;
  static const int resultDays = 7;
  static const int nextDays = 14;

  /// In the menu: from three weeks before to a week after.
  bool get inSeason => phase != null && phase != RamadanPhase.next;

  static RamadanPhase? phaseOf(DateTime start, DateTime end, DateTime today) {
    final int day = RamadanMath.dayNumber(start, today);
    final int days = RamadanMath.daysOf(start, end);
    if (day <= -leadDays) return null;
    if (day < 1) return RamadanPhase.before;
    if (day <= days) return RamadanPhase.during;
    if (day <= days + resultDays) return RamadanPhase.after;
    if (day <= days + resultDays + nextDays) return RamadanPhase.next;
    return null;
  }

  /// When Home puts the basket forward: from two weeks before Ramadan until
  /// the greeting takes its place.
  static bool basketTime(DateTime start, DateTime today) {
    final int until = daysBetween(today, start);
    return until <= 14 && until > 3;
  }

  /// When the Ramadan greeting is offered: its last three days of waiting
  /// and its first day.
  static bool greets(DateTime start, DateTime today) {
    final int day = RamadanMath.dayNumber(start, today);
    return day >= -2 && day <= 1;
  }

  /// The Ramadan in season on [today], or the next one.
  static RamadanMoment of(List<SeasonPlan> plans, DateTime today) {
    final int year = SeasonCalendar.hijriYear(today);
    RamadanMoment? upcoming;
    for (int y = year - 1; y <= year + 1; y++) {
      final SeasonWindow w = SeasonCalendar.window(SeasonKind.ramadan, y);
      SeasonPlan? plan;
      for (final SeasonPlan p in plans) {
        // The user may have moved the first day (moon sighting).
        if (p.kind != SeasonKind.ramadan ||
            daysBetween(w.start, p.start).abs() > 5) {
          continue;
        }
        if (plan == null || (plan.ramadan == null && p.ramadan != null)) {
          plan = p;
        }
      }
      final DateTime start = plan?.start ?? w.start;
      final DateTime end = plan?.end ?? w.end;
      final RamadanPhase? phase = phaseOf(start, end, today);
      final RamadanMoment m =
          RamadanMoment(start: start, end: end, phase: phase, plan: plan);
      if (phase != null) return m;
      if (upcoming == null && !start.isBefore(today)) upcoming = m;
    }
    return upcoming!;
  }
}

/// What the home page's one seasonal place shows now, if anything. The year
/// goes round it: Ramadan, then Eid al-Adha, summer, back to school.
sealed class SeasonSlot {
  const SeasonSlot(this.key);

  /// Hiding a card hides this key: this season, this year only.
  final String key;

  static const int leadDays = 21;

  static SeasonSlot? pick({
    required List<SeasonPlan> plans,
    required DateTime today,
    required bool islamic,
    required bool islamicChosen,
    required Set<String> hidden,
  }) {
    final RamadanMoment m = RamadanMoment.of(plans, today);
    final RamadanPhase? phase = m.phase;
    if (phase != null) {
      if (!islamicChosen) {
        // Never guessed: the one neutral question, only near the season.
        if (phase == RamadanPhase.before || phase == RamadanPhase.during) {
          return const AskIslamicSlot();
        }
      } else if (islamic) {
        // The three days of Eid: the greeting, whether or not there is a
        // plan (its result stays on the Ramadan page and comes back after).
        final int day = RamadanMath.dayNumber(m.start, today);
        final int days = RamadanMath.daysOf(m.start, m.end);
        final EidSlot eid = EidSlot(m.start.year);
        if (day > days &&
            day <= days + RamadanMath.eidDays &&
            !hidden.contains(eid.key)) {
          return eid;
        }
        final bool planned = m.plan?.ramadan != null;
        final bool late =
            phase == RamadanPhase.after || phase == RamadanPhase.next;
        final RamadanSlot slot = RamadanSlot(m, phase);
        if ((planned || !late) && !hidden.contains(slot.key)) return slot;
      }
    }

    OtherSeasonSlot? best;
    for (final SeasonKind k in <SeasonKind>[
      if (islamic && islamicChosen) SeasonKind.eidAdha,
      SeasonKind.summer,
      SeasonKind.schoolStart,
    ]) {
      final SeasonWindow w = SeasonCalendar.next(k, today);
      final int until = daysBetween(today, w.start);
      // From three weeks before to the end of its first week.
      if (until > leadDays || until < -6) continue;
      final bool planned = plans.any((SeasonPlan p) =>
          p.kind == k && daysBetween(p.start, w.start).abs() <= 5);
      final OtherSeasonSlot s = OtherSeasonSlot(k, w, until);
      if (planned || hidden.contains(s.key)) continue;
      if (best == null || s.daysUntil < best.daysUntil) best = s;
    }
    return best;
  }
}

/// "Show Islamic features?", not answered yet.
class AskIslamicSlot extends SeasonSlot {
  const AskIslamicSlot() : super('ask-islamic');
}

/// Eid al-Fitr: a greeting to send.
class EidSlot extends SeasonSlot {
  EidSlot(int year) : super('eid-$year');
}

class RamadanSlot extends SeasonSlot {
  RamadanSlot(this.moment, this.phase)
      : super('ramadan-${moment.start.year}-'
            '${phase == RamadanPhase.before || phase == RamadanPhase.during ? 'plan' : phase.name}');
  final RamadanMoment moment;
  final RamadanPhase phase;
}

class OtherSeasonSlot extends SeasonSlot {
  OtherSeasonSlot(this.kind, this.window, this.daysUntil)
      : super('${kind.name}-${window.start.year}');
  final SeasonKind kind;
  final SeasonWindow window;
  final int daysUntil;
}

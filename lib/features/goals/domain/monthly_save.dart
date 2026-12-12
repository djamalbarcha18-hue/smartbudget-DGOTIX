import 'package:flutter/foundation.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/goals/domain/goal_calculator.dart';
import 'package:smartbudget/features/recurring/domain/recurring_rule.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

/// "Remind me to save every month" on a goal.
///
/// A reminder, never an automatic deposit: on [day] the user is asked to put
/// the month's amount aside and confirms it with one tap (or another amount,
/// or skips the month). A goal never fills up with money that was not
/// actually saved. A confirmed saving is an ordinary contribution: it adds
/// to the goal only, no transaction, so every balance, budget, savings rate
/// and report stays as it is.
///
/// Kept inside the goal's own record, so it syncs with it (no new table).
@immutable
class MonthlySave {
  const MonthlySave({
    required this.day,
    this.amount,
    required this.since,
    this.handled,
  });

  /// Day of the month (1–31; a short month uses its last day).
  final int day;

  /// A fixed amount the user chose; null = the goal's own monthly instalment
  /// (what is left over the months left), recomputed every month.
  final Money? amount;

  /// When it was turned on: a day already gone that month waits for next
  /// month (no reminder for the past).
  final DateTime since;

  /// The month ("2026-12") already saved or skipped, so it asks once a month.
  final String? handled;

  MonthlySave copyWith({int? day, Money? amount, bool clearAmount = false,
          String? handled}) =>
      MonthlySave(
        day: day ?? this.day,
        amount: clearAmount ? null : (amount ?? this.amount),
        since: since,
        handled: handled ?? this.handled,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'day': day,
        if (amount != null) 'amountMinor': amount!.minorUnits,
        'since': since.toIso8601String(),
        if (handled != null) 'handled': handled,
      };

  static MonthlySave? fromJson(Object? json, String currency) {
    if (json is! Map) return null;
    final int day = (json['day'] as num?)?.toInt() ?? 1;
    final num? amount = json['amountMinor'] as num?;
    return MonthlySave(
      day: day.clamp(1, 31),
      amount: amount == null ? null : Money(amount.toInt(), currency),
      since: DateTime.tryParse('${json['since']}') ?? DateTime(2000),
      handled: json['handled'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MonthlySave &&
      other.day == day &&
      other.amount == amount &&
      other.since == since &&
      other.handled == handled;

  @override
  int get hashCode => Object.hash(day, amount, since, handled);
}

/// Pure rules of the monthly saving reminder (no Flutter, no IO).
abstract final class MonthlySaving {
  static String _two(int v) => v.toString().padLeft(2, '0');

  /// "2026-12".
  static String monthKey(DateTime d) => '${d.year}-${_two(d.month)}';

  /// The reminder's date in [year]/[month]: [day], or the month's last day.
  static DateTime dateIn(int day, int year, int month) {
    final int last = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day > last ? last : day);
  }

  /// This month's amount for [g]: the fixed one, else its instalment, never
  /// more than what is left; null when there is nothing to ask (no amount
  /// and no deadline to compute one, or nothing left).
  static Money? amountFor(Goal g, {DateTime? now}) {
    final MonthlySave? s = g.monthlySave;
    if (s == null) return null;
    final int left = g.target.minorUnits - g.saved.minorUnits;
    if (left <= 0) return null;
    final int want = s.amount?.minorUnits ??
        (g.deadline == null
            ? 0
            : GoalCalculator.monthlyInstallment(g, now: now).minorUnits);
    if (want <= 0) return null;
    return Money(want > left ? left : want, g.target.currencyCode);
  }

  /// True when [g] asks for this month's saving today: turned on, not
  /// reached, deadline not passed, not yet saved or skipped this month, its
  /// day has come, and that day is not before it was turned on.
  static bool isDue(Goal g, DateTime now) {
    final MonthlySave? s = g.monthlySave;
    if (s == null) return false;
    if (GoalCalculator.progress(g) >= 1) return false;
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime? dl = g.deadline;
    if (dl != null && DateTime(dl.year, dl.month, dl.day).isBefore(today)) {
      return false; // passed: the "overdue" alert speaks instead
    }
    if (s.handled == monthKey(now)) return false;
    final DateTime due = dateIn(s.day, now.year, now.month);
    if (today.isBefore(due)) return false;
    final DateTime since = DateTime(s.since.year, s.since.month, s.since.day);
    if (due.isBefore(since)) return false;
    return amountFor(g, now: now) != null;
  }

  /// The goals asking for this month's saving, nearest deadline first.
  static List<Goal> due(List<Goal> goals, DateTime now) {
    final List<Goal> out = <Goal>[
      for (final Goal g in goals)
        if (isDue(g, now)) g,
    ];
    out.sort((Goal a, Goal b) {
      final DateTime? x = a.deadline;
      final DateTime? y = b.deadline;
      if (x == null && y == null) return a.name.compareTo(b.name);
      if (x == null) return 1;
      if (y == null) return -1;
      return x.compareTo(y);
    });
    return out;
  }

  /// The day to suggest: the salary's day when a monthly salary is set up
  /// as a recurring income (saving right after payday works best), else
  /// the 1st.
  static int suggestedDay(List<RecurringRule> rules) {
    RecurringRule? best;
    for (final RecurringRule r in rules) {
      if (!r.active ||
          r.type != TransactionType.income ||
          r.frequency != RecurrenceFrequency.monthly) {
        continue;
      }
      final bool salary = r.category == 'راتب أساسي';
      final bool bestSalary = best?.category == 'راتب أساسي';
      if (best == null ||
          (salary && !bestSalary) ||
          (salary == bestSalary &&
              r.amount.minorUnits > best.amount.minorUnits)) {
        best = r;
      }
    }
    return best?.startDate.day ?? 1;
  }
}

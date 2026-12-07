/// Subscription charges due in a given month, for the monthly report.
///
/// Pure: the subscriptions and their schedules in, the charges out. The
/// dates come from the same schedule the subscription screen and its
/// reminders use ([SubscriptionSchedule]), so the report cannot name a day
/// the app itself would not.
library;

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/recurring/domain/recurrence_engine.dart';
import 'package:smartbudget/features/recurring/domain/recurring_rule.dart';
import 'package:smartbudget/features/reports/domain/report_figures.dart';
import 'package:smartbudget/features/subscriptions/domain/subscription.dart';
import 'package:smartbudget/features/subscriptions/domain/subscription_schedule.dart';

abstract final class ReportRenewals {
  /// The charges falling in [month] of [year], one line per subscription,
  /// soonest first. Empty when that month is already over on [now]: a
  /// report about the past has nothing left to warn about.
  ///
  /// Left out: subscriptions that are over, set not to renew, or whose
  /// schedule is paused or missing.
  static List<UpcomingCharge> inMonth(
    List<({Subscription sub, RecurringRule? rule})> items, {
    required int year,
    required int month,
    required DateTime now,
  }) {
    final DateTime start = DateTime(year, month);
    final DateTime end = DateTime(year, month + 1); // exclusive
    final DateTime today = RecurrenceEngine.dateOnly(now);
    if (!end.isAfter(today)) return const <UpcomingCharge>[];
    final DateTime from = start.isAfter(today) ? start : today;

    final List<UpcomingCharge> out = <UpcomingCharge>[];
    for (final ({Subscription sub, RecurringRule? rule}) i in items) {
      final RecurringRule? rule = i.rule;
      if (rule == null || !rule.active) continue;
      if (i.sub.isOver || !i.sub.autoRenew) continue;

      DateTime d = SubscriptionSchedule.nextCharge(rule, from);
      DateTime? first;
      int count = 0;
      // A weekly plan charges up to five times in a month; the cap only
      // guards against a schedule that never moves forward.
      for (int guard = 0; guard < 40 && d.isBefore(end); guard++) {
        if (!d.isBefore(start)) {
          first ??= d;
          count++;
        }
        final DateTime next = RecurrenceEngine.nextAfter(rule, d);
        if (!next.isAfter(d)) break;
        d = next;
      }
      if (first == null) continue;
      out.add(UpcomingCharge(
        name: i.sub.provider,
        first: first,
        count: count,
        total: Money(rule.amount.minorUnits * count, rule.amount.currencyCode),
      ));
    }
    out.sort((UpcomingCharge a, UpcomingCharge b) => a.first.compareTo(b.first));
    return out;
  }
}

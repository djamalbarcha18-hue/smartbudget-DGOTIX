import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/goals/domain/goal_milestones.dart';

Goal _goal(String id, int saved, {int target = 1000}) => Goal(
      id: id,
      name: 'Car',
      target: Money(target, 'EUR'),
      saved: Money(saved, 'EUR'),
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  final DateTime d1 = DateTime(2026, 12, 1);
  final DateTime d2 = DateTime(2026, 12, 10);

  test('what a goal had already reached is never announced', () {
    final MilestoneLog log = GoalMilestones.update(
        const <String, Map<int, DateTime>>{}, <Goal>[_goal('g', 640)], d1);
    expect(log['g']![50], GoalMilestones.before);
    expect(GoalMilestones.alerts(<Goal>[_goal('g', 640)], log, d1), isEmpty);
  });

  test('crossing half way, then the target, is news for two weeks', () {
    MilestoneLog log = GoalMilestones.update(
        const <String, Map<int, DateTime>>{}, <Goal>[_goal('g', 300)], d1);
    log = GoalMilestones.update(log, <Goal>[_goal('g', 520)], d1);
    List<AppAlert> a = GoalMilestones.alerts(<Goal>[_goal('g', 520)], log, d1);
    expect(a.single.kind, AlertKind.goalMilestone);
    expect(a.single.ratio, 0.5);
    log = GoalMilestones.update(log, <Goal>[_goal('g', 1000)], d2);
    a = GoalMilestones.alerts(<Goal>[_goal('g', 1000)], log, d2);
    expect(a.single.ratio, 1.0); // the highest only
    expect(
        GoalMilestones.alerts(<Goal>[_goal('g', 1000)], log,
            d2.add(const Duration(days: 14))),
        isEmpty);
  });

  test('a milestone stays reached; deleted goals drop out; round trip', () {
    MilestoneLog log = GoalMilestones.update(
        const <String, Map<int, DateTime>>{}, <Goal>[_goal('g', 0)], d1);
    log = GoalMilestones.update(log, <Goal>[_goal('g', 600)], d1);
    log = GoalMilestones.update(log, <Goal>[_goal('g', 100)], d2);
    expect(log['g']![50], d1);
    expect(GoalMilestones.update(log, const <Goal>[], d2), isEmpty);
    final MilestoneLog back =
        GoalMilestones.decode(GoalMilestones.encode(log));
    expect(GoalMilestones.same(back, log), isTrue);
  });
}

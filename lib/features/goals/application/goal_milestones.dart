import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/goals/application/goals_controller.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/goals/domain/goal_milestones.dart';

/// When each goal reached each milestone (half way, done), per account, on
/// the device only. Recorded the moment the saved amount crosses it, so the
/// news is announced for a while and then goes away (see [GoalMilestones]).
/// `null` until loaded.
final goalMilestonesProvider =
    NotifierProvider<GoalMilestonesController, MilestoneLog?>(
        GoalMilestonesController.new);

class GoalMilestonesController extends Notifier<MilestoneLog?> {
  late String _key;

  @override
  MilestoneLog? build() {
    final String userId = ref.watch(authControllerProvider).user?.id ?? 'guest';
    _key = 'sb_goal_milestones_$userId';
    ref.listen<AsyncValue<List<Goal>>>(goalsProvider,
        (AsyncValue<List<Goal>>? _, AsyncValue<List<Goal>> next) {
      final List<Goal>? goals = next.valueOrNull;
      if (goals != null) _record(goals);
    });
    _load();
    return null;
  }

  Future<void> _load() async {
    MilestoneLog log = const <String, Map<int, DateTime>>{};
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      log = GoalMilestones.decode(jsonDecode(p.getString(_key) ?? '{}'));
    } catch (_) {
      // Unreadable or unavailable: start empty.
    }
    state ??= log;
    final List<Goal>? goals = ref.read(goalsProvider).valueOrNull;
    if (goals != null) _record(goals);
  }

  Future<void> _record(List<Goal> goals) async {
    final MilestoneLog? log = state;
    if (log == null) return; // recorded once loaded
    final MilestoneLog next =
        GoalMilestones.update(log, goals, AppClock.now());
    if (GoalMilestones.same(log, next)) return;
    state = next;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setString(_key, jsonEncode(GoalMilestones.encode(next)));
    } catch (_) {
      // Non-fatal.
    }
  }
}

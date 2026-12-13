import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/budget/application/budget_controller.dart';
import 'package:smartbudget/features/budget/domain/budget_target.dart';
import 'package:smartbudget/features/goals/application/goal_milestones.dart';
import 'package:smartbudget/features/goals/application/goals_controller.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/month_story/domain/month_story.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

/// The story of a month (year, month), or null when it has too few entries.
final monthStoryProvider =
    Provider.family<MonthStory?, (int, int)>((ref, (int, int) ym) {
  return MonthStory.build(
    all: ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[],
    year: ym.$1,
    month: ym.$2,
    currency: ref.watch(baseCurrencyProvider),
    now: AppClock.now(),
    budgets:
        ref.watch(budgetsProvider).valueOrNull ?? const <BudgetTarget>[],
    goals: ref.watch(goalsProvider).valueOrNull ?? const <Goal>[],
    milestones: ref.watch(goalMilestonesProvider) ??
        const <String, Map<int, DateTime>>{},
  );
});

/// Months whose story the user opened or put away ("2026-11"), per account,
/// on the device. `null` until loaded.
final storySeenProvider =
    NotifierProvider<StorySeenController, Set<String>?>(StorySeenController.new);

class StorySeenController extends Notifier<Set<String>?> {
  late String _key;

  static String keyOf(int year, int month) =>
      '$year-${month.toString().padLeft(2, '0')}';

  @override
  Set<String>? build() {
    final String userId = ref.watch(authControllerProvider).user?.id ?? 'guest';
    _key = 'sb_story_seen_$userId';
    _load();
    return null;
  }

  Future<void> _load() async {
    Set<String> seen = <String>{};
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      seen = (p.getStringList(_key) ?? const <String>[]).toSet();
    } catch (_) {}
    state ??= seen;
  }

  Future<void> markSeen(int year, int month) async {
    // The last year is plenty: older months are never offered again.
    final List<String> keep = <String>[
      ...?state?.where((String k) => k.compareTo('${year - 1}') > 0),
      keyOf(year, month),
    ];
    state = keep.toSet();
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setStringList(_key, keep.toSet().toList());
    } catch (_) {}
  }
}

/// How many days into a month the last month's story is offered on Home.
const int storyOfferDays = 7;

/// Last month's story while it is offered on Home (the first week of the
/// month, until opened or put away), or null.
final homeStoryProvider = Provider<MonthStory?>((ref) {
  final DateTime now = AppClock.now();
  if (now.day > storyOfferDays) return null;
  final DateTime last = DateTime(now.year, now.month - 1);
  final Set<String>? seen = ref.watch(storySeenProvider);
  if (seen == null ||
      seen.contains(StorySeenController.keyOf(last.year, last.month))) {
    return null;
  }
  return ref.watch(monthStoryProvider((last.year, last.month)));
});

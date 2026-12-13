import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/settings/optional_features.dart';
import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/goals/application/goal_milestones.dart';
import 'package:smartbudget/features/goals/domain/goal_milestones.dart';
import 'package:smartbudget/core/settings/islamic_features.dart';
import 'package:smartbudget/features/debts/application/debts_controller.dart';
import 'package:smartbudget/features/debts/domain/debt.dart';
import 'package:smartbudget/features/zakat/application/zakat_engine_providers.dart';
import 'package:smartbudget/features/zakat/application/zakat_history_controller.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/backup/application/backup_status_controller.dart';
import 'package:smartbudget/features/billing/application/feature_gate_provider.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/budget/application/budget_controller.dart';
import 'package:smartbudget/features/budget/domain/budget_target.dart';
import 'package:smartbudget/features/daret/application/daret_controller.dart';
import 'package:smartbudget/features/daret/domain/daret.dart';
import 'package:smartbudget/features/goals/application/goals_controller.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/metals/application/metals_controller.dart';
import 'package:smartbudget/features/notifications/domain/notification_feed.dart';
import 'package:smartbudget/features/notifications/domain/smart_alerts.dart';
import 'package:smartbudget/features/recurring/application/recurring_controller.dart';
import 'package:smartbudget/features/recurring/domain/recurring_rule.dart';
import 'package:smartbudget/features/seasons/application/seasons_controller.dart';
import 'package:smartbudget/features/seasons/domain/season.dart';
import 'package:smartbudget/features/seasons/domain/season_alerts.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/subscriptions/application/subscriptions_controller.dart';
import 'package:smartbudget/features/subscriptions/domain/subscription_alerts.dart';
import 'package:smartbudget/features/trips/application/trips_controller.dart';
import 'package:smartbudget/features/trips/domain/trip.dart';
import 'package:smartbudget/features/trips/domain/trip_alerts.dart';

/// Ticks every 15 minutes so time-based notifications (a new day, a new
/// month, an item coming due) refresh while the app stays open.
final notificationClockProvider = StreamProvider<DateTime>((ref) async* {
  yield AppClock.now();
  yield* Stream<DateTime>.periodic(
      const Duration(minutes: 15), (_) => AppClock.now());
});

/// The bell's notifications, always about TODAY (current month and year),
/// whatever period the user is browsing.
final notificationsProvider = Provider<List<FeedItem>>((ref) {
  final DateTime now =
      ref.watch(notificationClockProvider).valueOrNull ?? AppClock.now();
  final String currency = ref.watch(baseCurrencyProvider);
  final List<Transaction> txns =
      ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[];
  final List<BudgetTarget> budgets =
      ref.watch(budgetsProvider).valueOrNull ?? const <BudgetTarget>[];
  final List<Goal> goals =
      ref.watch(goalsProvider).valueOrNull ?? const <Goal>[];
  final List<RecurringRule> rules =
      ref.watch(recurringRulesProvider).valueOrNull ?? const <RecurringRule>[];
  final List<RecurringRule> ordinaryRules = <RecurringRule>[
    for (final RecurringRule r in rules)
      if (!r.isSubscription) r,
  ];
  final bool smartAllowed =
      ref.watch(featureGateProvider(Feature.smartAlerts)).allowed;
  // Features the user turned off send nothing to the bell.
  final Set<OptionalFeature> optional = ref.watch(optionalFeaturesProvider);

  final Map<String, int> planned = <String, int>{
    for (final BudgetTarget b in budgets)
      if (b.year == now.year && b.month == now.month)
        b.category: b.planned.minorUnits,
  };

  List<AppAlert> finance = const <AppAlert>[];
  List<AppAlert> smart = const <AppAlert>[];
  if (txns.isNotEmpty) {
    final List<Transaction> month =
        FinanceCalculator.forMonth(txns, now.year, now.month);
    finance = AlertEngine.build(
      plannedByCategory: planned,
      actualByCategory: <String, int>{
        for (final CategoryTotal t in FinanceCalculator.categoryTotals(
            month, TransactionType.expense, currency))
          t.category: t.amount.minorUnits,
      },
      goals: goals,
      yearSummary: FinanceCalculator.summarize(
          FinanceCalculator.forYear(txns, now.year), currency),
      currency: currency,
      now: now,
    );
    if (smartAllowed) {
      smart = <AppAlert>[
        for (final AppAlert a in SmartAlertEngine.build(
          transactions: txns,
          plannedThisMonth: planned,
          currency: currency,
          now: now,
        ))
          // The weekly summary only for those who want it.
          if (a.kind != AlertKind.weeklyDigest ||
              optional.contains(OptionalFeature.weeklyDigest))
            a,
      ];
    }
  }

  return NotificationFeed.build(
    finance: finance,
    smart: smart,
    upcoming: <AppAlert>[
      // Subscriptions have their own notices (and ask "was it charged?" only
      // when the user chose to record charges), so their rules are left out
      // of the generic recurring ones.
      ...NotificationFeed.awaitingAmount(ordinaryRules, now),
      ...NotificationFeed.upcomingRecurring(ordinaryRules, now),
      ...SubscriptionAlerts.bell(ref.watch(subscriptionItemsProvider), now),
    ],
    planning: <AppAlert>[
      // Goals whose monthly saving day has come (free, like goals).
      ...NotificationFeed.goalSavings(goals, now),
      // Half way to a goal, or a goal reached: good news for two weeks.
      ...GoalMilestones.alerts(goals,
          ref.watch(goalMilestonesProvider) ?? const <String, Map<int, DateTime>>{},
          now),
      if (optional.contains(OptionalFeature.seasons))
        ...SeasonAlerts.build(
            ref.watch(seasonPlansProvider).valueOrNull ?? const <SeasonPlan>[],
            now),
      if (optional.contains(OptionalFeature.daret))
        ...DaretMath.alerts(
            ref.watch(daretsProvider).valueOrNull ?? const <Daret>[], now),
      if (AppEnv.smartTrip)
        ...TripAlerts.build(
            ref.watch(tripsProvider).valueOrNull ?? const <Trip>[],
            now,
            currency,
            txns: txns),
      // Price alerts are part of the PRO metals tools: after a downgrade
      // they stay saved but stop notifying (a feature's alerts follow its
      // plan).
      if (ref.watch(featureGateProvider(Feature.metalsAdvanced)).allowed)
        ...ref.watch(metalAlertNoticesProvider),
      // Debts with a due date the user set: soon, or past it.
      ...NotificationFeed.debts(
          ref.watch(debtsProvider).valueOrNull ?? const <Debt>[], now),
      // The end of the zakat year, from the hawl start the user set.
      if (IslamicFeatures.enabled.value)
        if (NotificationFeed.zakatHawl(
                ref.watch(zakatSettingsProvider).hawlStart, now,
                currency: currency,
                due: ref.watch(zakatDueProvider).obligatory
                    ? ref.watch(zakatDueProvider).due
                    : null)
            case final AppAlert hawl)
          hawl,
    ],
    backupDue: ref.watch(backupReminderDueProvider),
    currency: currency,
    now: now,
  );
});

/// Ids of notifications the user has already seen, per account. `null` until
/// loaded, so nothing is counted as new before we know.
final seenNotificationsProvider =
    NotifierProvider<SeenNotificationsController, Set<String>?>(
        SeenNotificationsController.new);

class SeenNotificationsController extends Notifier<Set<String>?> {
  late String _key;

  @override
  Set<String>? build() {
    final String userId = ref.watch(authControllerProvider).user?.id ?? 'guest';
    _key = 'sb_notif_seen_$userId';
    _load();
    return null;
  }

  Future<void> _load() async {
    Set<String> seen = <String>{};
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      seen = (p.getStringList(_key) ?? const <String>[]).toSet();
    } catch (_) {
      // Unavailable storage ⇒ everything counts as new.
    }
    // A choice made before loading finished (mark read) wins.
    state ??= seen;
  }

  /// Marks one notification as read (opened from the bell), keeping only ids
  /// still [active] so the stored list never grows.
  Future<void> markRead(String id, Iterable<String> active) {
    final Set<String> keep = active.toSet();
    return _store(<String>{
      ...?state?.where(keep.contains),
      if (keep.contains(id)) id,
    });
  }

  /// Marks exactly [ids] (the notifications currently shown) as seen. Ids no
  /// longer active are dropped, so a problem that returns later is new again.
  Future<void> markSeen(Iterable<String> ids) => _store(ids.toSet());

  Future<void> _store(Set<String> next) async {
    state = next;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setStringList(_key, next.toList());
    } catch (_) {
      // Non-fatal.
    }
  }
}

/// Ids of the current notifications the user hasn't seen yet.
final unreadNotificationsProvider = Provider<Set<String>>((ref) {
  final Set<String>? seen = ref.watch(seenNotificationsProvider);
  if (seen == null) return const <String>{};
  return NotificationFeed.unread(ref.watch(notificationsProvider), seen);
});

/// What inviting friends unlocks.
///
/// A reward is **not** a plan. It never raises a paid tier, never touches a
/// metered server feature (the assistant, cloud receipt scanning, sync), and
/// never costs DGOTIX anything to honour: every one of them is arithmetic the
/// device already does on data it already holds. That is deliberate — a
/// determined person can confirm three mailboxes of their own, and when they
/// do, what they gain costs nothing to give.
library;

import 'package:smartbudget/features/billing/domain/feature_catalog.dart';

/// The rewards the server can grant. The names match
/// `referral_rewards()` in supabase/referrals.sql; changing one means
/// changing both.
enum ReferralReward {
  /// The smart salary split, otherwise a PRO feature.
  salarySplit('salary_split'),

  /// Strengths, weaknesses and advice under the financial-health score,
  /// otherwise a PRO feature.
  healthDetails('health_details'),

  /// More of the things a free account is rationed on: budgets,
  /// goals, debts, wallets, recurring rules, darets, seasons and
  /// subscriptions each get more room.
  higherLimits('higher_limits'),

  /// The twelve months side by side (Performance tab). Not a pick: the first
  /// friend opens it by itself ([ReferralRewards.milestones]).
  monthsCompare('months_compare');

  const ReferralReward(this.id);

  /// The identifier stored in `reward_grants.reward`.
  final String id;

  static ReferralReward? byId(String id) {
    // Only the picks are granted by the server; the others follow the count.
    for (final ReferralReward r in ReferralRewards.picks) {
      if (r.id == id) return r;
    }
    return null; // A reward this build doesn't know about is simply ignored.
  }
}

/// How a set of granted rewards changes what a feature allows.
abstract final class ReferralRewards {
  /// How many referrals earn one pick.
  static const int needed = 3;

  /// The rewards the member chooses from, one for every [needed] friends.
  static const List<ReferralReward> picks = <ReferralReward>[
    ReferralReward.salarySplit,
    ReferralReward.healthDetails,
    ReferralReward.higherLimits,
  ];

  /// What a number of friends opens by itself, nothing to choose (owner's
  /// decision 2026-12-25). Read from the count the server keeps.
  static const Map<ReferralReward, int> milestones = <ReferralReward, int>{
    ReferralReward.monthsCompare: 1,
  };

  /// The milestones [activated] friends have reached.
  static Set<ReferralReward> reachedBy(int activated) => <ReferralReward>{
        for (final MapEntry<ReferralReward, int> e in milestones.entries)
          if (activated >= e.value) e.key,
      };

  /// How many friends open [reward] (a pick: the next [needed]).
  static int friendsFor(ReferralReward reward) => milestones[reward] ?? needed;

  /// The welcome gift of an invited person: the smart salary split, free for
  /// [welcomeGiftDays] days once there is a month of entries to split from
  /// (owner's decision 2026-12-16: a new account's first weeks leave the
  /// split nothing to work with). A separate reward id
  /// (`reward_grants.reward`), so it never counts as a pick.
  static const String welcomeGiftId = 'welcome_salary_split';
  static const int welcomeGiftDays = 30;

  /// Granted by the server when the invited member brings one friend of
  /// their own who activates: the welcome gift is then kept for good
  /// (supabase/referrals.sql, complete_referral). Never a pick either.
  static const String welcomeGiftKeptId = 'welcome_salary_split_kept';

  /// When the gift given at [grantedAt] ends, or null when there is none.
  /// Its [welcomeGiftDays] start on the later of the day it was given and
  /// the day a month of entries is on record ([firstEntry], the oldest
  /// entry's date, plus [welcomeGiftDays]). With no entry yet they have not
  /// started: they run from [now] (the day it is asked).
  static DateTime? welcomeGiftEnds(DateTime? grantedAt,
      {DateTime? firstEntry, DateTime? now}) {
    if (grantedAt == null) return null;
    final DateTime ready = firstEntry == null
        ? (now ?? grantedAt)
        : firstEntry.add(const Duration(days: welcomeGiftDays));
    final DateTime start = ready.isAfter(grantedAt) ? ready : grantedAt;
    return start.add(const Duration(days: welcomeGiftDays));
  }

  /// Whether the gift given at [grantedAt] is still running at [now]: for
  /// good once [kept], else until [welcomeGiftEnds].
  static bool welcomeGiftActive(DateTime? grantedAt, DateTime now,
      {DateTime? firstEntry, bool kept = false}) {
    if (grantedAt == null) return false;
    if (kept) return true;
    final DateTime? ends =
        welcomeGiftEnds(grantedAt, firstEntry: firstEntry, now: now);
    return ends != null && now.isBefore(ends);
  }

  /// Boolean gates a reward opens outright.
  static const Map<ReferralReward, Feature> _opens = <ReferralReward, Feature>{
    ReferralReward.salarySplit: Feature.salarySplit,
    ReferralReward.healthDetails: Feature.healthDetails,
    ReferralReward.monthsCompare: Feature.monthsCompare,
  };

  /// The raised allowance for a counted feature, for someone holding
  /// [ReferralReward.higherLimits]. −1 means no limit.
  ///
  /// These sit above the free allowances in [FeatureCatalog] and below what
  /// PRO gives, so a reward never overtakes a subscription.
  static const Map<Feature, int> _raised = <Feature, int>{
    Feature.categoryBudgets: 10, // no limit is PRO's (owner, 2026-12-24)
    Feature.goals: 4,
    Feature.debts: 5,
    Feature.wallets: 4,
    Feature.recurringRules: 10,
    Feature.darets: 3,
    Feature.seasons: 3,
    Feature.subscriptions: 4, // owner, 2026-12-24 (was 2)
  };

  /// The reward that opens [feature] outright (a locked one), or null.
  static ReferralReward? opensWith(Feature feature) {
    for (final MapEntry<ReferralReward, Feature> e in _opens.entries) {
      if (e.value == feature) return e.key;
    }
    return null;
  }

  /// Whether [rewards] open [feature] outright, regardless of plan.
  static bool opens(Set<ReferralReward> rewards, Feature feature) {
    for (final ReferralReward r in rewards) {
      if (_opens[r] == feature) return true;
    }
    return false;
  }

  /// The allowance [rewards] give for [feature], or null when they say
  /// nothing about it. The caller keeps whichever is larger — the plan's or
  /// this — so a reward can only ever add room, never take it away.
  static int? limitFor(Set<ReferralReward> rewards, Feature feature) =>
      rewards.contains(ReferralReward.higherLimits) ? _raised[feature] : null;

  /// Every feature a reward touches, for the "what you unlocked" list.
  static List<Feature> featuresOf(ReferralReward reward) =>
      reward == ReferralReward.higherLimits
          ? _raised.keys.toList()
          : <Feature>[if (_opens[reward] case final Feature f) f];
}

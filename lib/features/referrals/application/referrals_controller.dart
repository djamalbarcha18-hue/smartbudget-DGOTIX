/// Providers for the invite screen and for the gate.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/referrals/data/referral_service.dart';
import 'package:smartbudget/features/referrals/domain/referral_reward.dart';
import 'package:smartbudget/features/referrals/domain/reward_journey.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';

/// The signed-in account, so every provider below re-reads when it changes
/// (signing out must not leave another account's rewards on screen).
String? _uid(Ref ref) => ref.watch(authControllerProvider).user?.id;

/// This member's invite code. Null while loading, signed out, or offline.
final referralCodeProvider = FutureProvider<String?>((Ref ref) async {
  if (_uid(ref) == null) return null;
  return 'AB23CD45';
});

/// How many invited people have joined and started using the app.
final referralProgressProvider =
    FutureProvider<ReferralProgress>((Ref ref) async {
  if (_uid(ref) == null) return ReferralProgress.none;
  final SharedPreferences p = await SharedPreferences.getInstance();
  final int n = p.getInt('demo_friends') ?? 0;
  return ReferralProgress(joined: n, activated: n);
});

/// The rewards the server says this account holds.
final referralGrantsProvider =
    FutureProvider<Set<ReferralReward>>((Ref ref) async {
  if (_uid(ref) == null) return const <ReferralReward>{};
  final SharedPreferences p = await SharedPreferences.getInstance();
  return (p.getInt('demo_friends') ?? 0) >= 6
      ? const <ReferralReward>{ReferralReward.salarySplit}
      : const <ReferralReward>{};
});

/// When the invited member got the welcome gift (null: none).
final welcomeGiftProvider = FutureProvider<DateTime?>((Ref ref) async {
  if (_uid(ref) == null) return null;
  return ref.watch(referralServiceProvider).welcomeGiftGrantedAt();
});

/// Whether the welcome gift is kept for good (the member brought a friend).
final welcomeGiftKeptProvider = FutureProvider<bool>((Ref ref) async {
  if (_uid(ref) == null) return false;
  return ref.watch(referralServiceProvider).welcomeGiftKept();
});

/// The date of the oldest entry on record (null: none yet). The welcome
/// gift's days start once a month of entries is there.
final firstEntryDateProvider = Provider<DateTime?>((Ref ref) {
  DateTime? first;
  for (final Transaction t
      in ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[]) {
    if (first == null || t.date.isBefore(first)) first = t.date;
  }
  return first;
});

/// Whether the welcome gift is running now: kept for good, or within its
/// days (counted once a month of entries is on record).
final welcomeGiftActiveProvider = Provider<bool>((Ref ref) {
  final DateTime? gift = ref.watch(welcomeGiftProvider).valueOrNull;
  // No gift: nothing else to read (the entries are only looked at for one).
  if (gift == null) return false;
  if (ref.watch(welcomeGiftKeptProvider).valueOrNull ?? false) return true;
  return ReferralRewards.welcomeGiftActive(gift, AppClock.now(),
      firstEntry: ref.watch(firstEntryDateProvider));
});

/// The rewards in force right now, for the feature gate: the picks, what the
/// number of friends opens by itself, and the smart salary split while the
/// welcome gift runs.
///
/// Synchronous and never null: while the answer is in flight, or when it
/// failed, this is empty — which withholds the extras and changes nothing
/// else. A reward only ever adds, so an empty set is always the safe guess.
final activeRewardsProvider = Provider<Set<ReferralReward>>((Ref ref) {
  final Set<ReferralReward> picks = <ReferralReward>{
    ...?ref.watch(referralGrantsProvider).valueOrNull,
    // What the number of friends opens by itself (the first one: the
    // twelve months side by side).
    ...ReferralRewards.reachedBy(
        ref.watch(referralProgressProvider).valueOrNull?.activated ?? 0),
  };
  if (ref.watch(welcomeGiftActiveProvider)) {
    return <ReferralReward>{...picks, ReferralReward.salarySplit};
  }
  return picks;
});

/// Where this member stands on the rewards journey: friends so far and what
/// has been picked. While the answers are in flight it is the start (nothing
/// earned), which withholds, never grants.
final rewardJourneyProvider = Provider<RewardJourney>((Ref ref) {
  final ReferralProgress progress =
      ref.watch(referralProgressProvider).valueOrNull ?? ReferralProgress.none;
  final Set<ReferralReward> grants = ref.watch(referralGrantsProvider)
          .valueOrNull ??
      const <ReferralReward>{};
  return RewardJourney(
      activated: progress.activated,
      picked: grants.toList(growable: false));
});

/// Uses a pick on [reward]. True when the server granted it; the grants are
/// read again so the gates open at once.
Future<bool> chooseReward(WidgetRef ref, ReferralReward reward) async {
  final bool ok = await ref.read(referralServiceProvider).choose(reward);
  if (ok) ref.invalidate(referralGrantsProvider);
  return ok;
}

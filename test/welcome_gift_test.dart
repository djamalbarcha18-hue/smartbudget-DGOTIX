import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/domain/feature_gate.dart';
import 'package:smartbudget/features/billing/domain/plan.dart';
import 'package:smartbudget/features/referrals/application/referrals_controller.dart';
import 'package:smartbudget/features/referrals/domain/referral_reward.dart';

void main() {
  // Dates relative to now, as the app's own clock is the device clock here.
  final DateTime day0 = DateTime.now().subtract(const Duration(days: 5));
  final DateTime old = DateTime.now().subtract(const Duration(days: 40));
  // Entries on record for long enough: the days run from the gift's date.
  final DateTime long = DateTime.now().subtract(const Duration(days: 400));

  test('the welcome gift lasts 30 days, counted from a month of entries', () {
    expect(ReferralRewards.welcomeGiftDays, 30);
    final DateTime given = DateTime(2026, 11, 1);
    // Entries for a month already: 30 days from the day it was given.
    final DateTime longAgo = DateTime(2026, 9, 1);
    expect(ReferralRewards.welcomeGiftEnds(given, firstEntry: longAgo),
        DateTime(2026, 12, 1));
    expect(ReferralRewards.welcomeGiftEnds(null), isNull);
    expect(
        ReferralRewards.welcomeGiftActive(given, DateTime(2026, 11, 30),
            firstEntry: longAgo),
        isTrue);
    expect(
        ReferralRewards.welcomeGiftActive(given, DateTime(2026, 12, 2),
            firstEntry: longAgo),
        isFalse);
    expect(ReferralRewards.welcomeGiftActive(null, given), isFalse);
    // A new account: the first entry on the day it was given, so the 30
    // days start a month later, once there is something to split.
    expect(ReferralRewards.welcomeGiftEnds(given, firstEntry: given),
        DateTime(2026, 12, 31));
    expect(
        ReferralRewards.welcomeGiftActive(given, DateTime(2026, 12, 20),
            firstEntry: given),
        isTrue);
    // No entry yet: the days have not started.
    expect(ReferralRewards.welcomeGiftActive(given, DateTime(2027, 6, 1)),
        isTrue);
  });

  test('kept for good once the member brought a friend', () {
    final DateTime given = DateTime(2026, 1, 1);
    expect(
        ReferralRewards.welcomeGiftActive(given, DateTime(2030, 1, 1),
            firstEntry: DateTime(2025, 1, 1), kept: true),
        isTrue);
    expect(ReferralRewards.welcomeGiftActive(null, given, kept: true),
        isFalse);
  });

  test('while it runs the salary split is open, nothing else is', () {
    final ProviderContainer c = ProviderContainer(overrides: <Override>[
      referralGrantsProvider
          .overrideWith((_) async => const <ReferralReward>{}),
      welcomeGiftProvider.overrideWith((_) async => day0),
      welcomeGiftKeptProvider.overrideWith((_) async => false),
      firstEntryDateProvider.overrideWithValue(long),
    ]);
    addTearDown(c.dispose);
    return Future<void>(() async {
      await c.read(referralGrantsProvider.future);
      await c.read(welcomeGiftProvider.future);
    await c.read(welcomeGiftKeptProvider.future);
      final Set<ReferralReward> rewards = c.read(activeRewardsProvider);
      expect(rewards, <ReferralReward>{ReferralReward.salarySplit});
      expect(
          FeatureGate.evaluate(Feature.salarySplit,
                  plan: Plan.free, rewards: rewards)
              .allowed,
          isTrue);
      // The health details and the limits are still earned the usual way.
      expect(
          FeatureGate.evaluate(Feature.healthDetails,
                  plan: Plan.free, rewards: rewards)
              .allowed,
          isFalse);
      expect(
          FeatureGate.evaluate(Feature.goals,
                  plan: Plan.free, used: 2, rewards: rewards)
              .allowed,
          isFalse);
    });
  });

  test('after it ends the salary split is closed again', () async {
    final ProviderContainer c = ProviderContainer(overrides: <Override>[
      referralGrantsProvider
          .overrideWith((_) async => const <ReferralReward>{}),
      welcomeGiftProvider.overrideWith((_) async => old),
      welcomeGiftKeptProvider.overrideWith((_) async => false),
      firstEntryDateProvider.overrideWithValue(long),
    ]);
    addTearDown(c.dispose);
    await c.read(referralGrantsProvider.future);
    await c.read(welcomeGiftProvider.future);
    await c.read(welcomeGiftKeptProvider.future);
    expect(c.read(activeRewardsProvider), isEmpty);
  });

  test('a pick and the gift together never exceed what the picks allow',
      () async {
    final ProviderContainer c = ProviderContainer(overrides: <Override>[
      referralGrantsProvider
          .overrideWith((_) async => <ReferralReward>{ReferralReward.higherLimits}),
      welcomeGiftProvider.overrideWith((_) async => day0),
      welcomeGiftKeptProvider.overrideWith((_) async => false),
      firstEntryDateProvider.overrideWithValue(long),
    ]);
    addTearDown(c.dispose);
    await c.read(referralGrantsProvider.future);
    await c.read(welcomeGiftProvider.future);
    await c.read(welcomeGiftKeptProvider.future);
    expect(c.read(activeRewardsProvider), <ReferralReward>{
      ReferralReward.higherLimits,
      ReferralReward.salarySplit,
    });
    // The journey counts picks only: the gift is not one of them.
    expect(c.read(rewardJourneyProvider).picked,
        <ReferralReward>[ReferralReward.higherLimits]);
  });
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/features/ai/application/ai_server_quota.dart';
import 'package:smartbudget/features/assistant/application/ai_usage_controller.dart';
import 'package:smartbudget/features/billing/application/entitlement_controller.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/domain/feature_gate.dart';
import 'package:smartbudget/features/billing/domain/plan.dart';
import 'package:smartbudget/features/referrals/application/referrals_controller.dart';

/// Client-side used-count for a metered [Feature] this period.
///
/// This is the best on-device signal for nudges/CTAs; the **server remains the
/// real enforcer**. Non-metered features return 0 (ignored by the gate). OCR
/// has no on-device counter yet, so it reports 0 until one is wired — the
/// server still enforces its quota regardless.
int _usedFor(Ref ref, Feature f) {
  switch (f) {
    case Feature.dgotixAi:
      // The server's own count when it has said; the device's otherwise.
      return ref.watch(aiServerQuotaProvider)?.used ??
          ref.watch(aiUsageMonthProvider).requests;
    case Feature.cloudOcr:
    case Feature.advancedReports:
    case Feature.cloudSyncFull:
    case Feature.portfolioFull:
    case Feature.prioritySupport:
    case Feature.salarySplit:
    case Feature.calculatorPro:
    case Feature.smartAlerts:
    case Feature.tripPhotoCard:
    case Feature.proThemes:
    case Feature.categoryIcons:
    // Counted features are checked where an item is added (PlanLimits).
    case Feature.wallets:
    case Feature.multiCurrency:
    case Feature.categoryBudgets:
    case Feature.goals:
    case Feature.debts:
    case Feature.darets:
    case Feature.daretMembers:
    case Feature.seasons:
    case Feature.recurringRules:
    case Feature.subscriptions:
    case Feature.healthDetails:
    case Feature.parallelRates:
    case Feature.reportPdf:
    case Feature.reportTrends:
    case Feature.projects:
    case Feature.metals:
    case Feature.metalsAdvanced:
    case Feature.luxuryHome:
    case Feature.performanceFull:
    case Feature.monthChart:
    case Feature.monthsCompare:
      return 0;
  }
}

/// The live [GateDecision] for a feature, given the in-force plan and current
/// usage. Widgets watch this instead of branching on the plan themselves.
final featureGateProvider = Provider.family<GateDecision, Feature>((ref, f) {
  final Plan plan = ref.watch(effectivePlanProvider);
  return FeatureGate.evaluate(f,
      plan: plan,
      used: _usedFor(ref, f),
      period: ref.watch(billingPeriodProvider),
      // What inviting friends has unlocked. Empty until the server answers,
      // which withholds the extras and touches nothing else.
      rewards: ref.watch(activeRewardsProvider));
});

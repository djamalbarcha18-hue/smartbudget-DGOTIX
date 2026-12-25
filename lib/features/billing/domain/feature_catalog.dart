/// Feature catalog — the single source of truth for "what does each plan get".
///
/// Every gate in the app resolves through here; there is no `if (plan == pro)`
/// scattered in widgets. A feature is either a **boolean gate** (needs at least
/// [FeatureRule.minTier]) or **metered** (also carries a per-plan [Quota]).
///
/// Mirrors docs/PRICING.md. When they disagree, THIS FILE wins — fix the doc.
library;

import 'package:smartbudget/features/billing/domain/plan.dart';

/// The capabilities the app gates on. Add here, never invent gate keys inline.
enum Feature {
  /// DGOTIX AI assistant (server gateway). Metered.
  dgotixAi,

  /// Cloud receipt OCR (server). Metered. On-device OCR is NOT gated and has no
  /// entry here — it is always free and unlimited.
  cloudOcr,

  /// Every report period (quarters, halves, years, any month). FREE sees
  /// the current and the previous month.
  advancedReports,

  /// The report as a PDF (for an accountant, a bank…). PRO.
  reportPdf,

  /// The year's trend chart that compares the months. PRO.
  reportTrends,

  /// Automatic sync across devices. FREE keeps its data on the device (and
  /// can export a backup file).
  cloudSyncFull,

  /// Markets beyond exchange rates: crypto, metals and commodities. PRO.
  portfolioFull,

  /// Parallel / P2P / custom exchange rates next to the official ones. FREE
  /// keeps the official rates and the converter.
  parallelRates,

  /// The projects and investment portfolio planner. PRO.
  projects,

  /// Wallets, counted. FREE: the general wallet and one more.
  wallets,

  /// Wallets in a currency other than the base currency.
  multiCurrency,

  /// Category budgets in a month, counted.
  categoryBudgets,

  /// Savings goals, counted.
  goals,

  /// Debts, counted.
  debts,

  /// Daret / jam'iya circles, counted.
  darets,

  /// Members in one daret, counted: small circles free, larger ones on Pro.
  daretMembers,

  /// Season plans (Ramadan, Eid, school…), counted.
  seasons,

  /// Recurring income / expense rules, counted.
  recurringRules,

  /// Subscriptions to be reminded of before they are charged. The reminders
  /// themselves are free on every plan; FREE keeps one at a time.
  subscriptions,

  /// The financial-health breakdown: strengths and weaknesses, the pillars
  /// and the recommendations. FREE sees the score, the risks and the
  /// emergency fund.
  healthDetails,

  /// Priority support.
  prioritySupport,

  /// The calculator's business tools: selling price from a cost (markup and
  /// margin), splitting a bill, and recording the result as a transaction.
  /// PRO once AppEnv.calculatorProGate is on; open to all until then.
  calculatorPro,

  /// Smart salary split: suggests a per-category budget from the user's own
  /// recent spending (see features/salary_split).
  salarySplit,

  /// Smart alerts: budget forecasts, unusual spending and weekly/monthly
  /// summaries in the notifications bell.
  smartAlerts,

  /// SmartTrip's clear share card: the whole photo with light details.
  tripPhotoCard,

  /// The Pro theme colours (Beige, Blush, Emerald Night, Royal Aurora).
  proThemes,

  /// Own icon and colour for the categories the user makes (the built-in
  /// ones always have theirs, free). PRO.
  categoryIcons,

  /// Metals other than gold (silver, platinum, palladium): holding them and
  /// seeing their prices. Gold is free; the rest is PRO only (a reward does
  /// not open it).
  metals,

  /// Around the metals: price alerts, the value history and recording a
  /// sale. PRO only (a reward does not open it).
  metalsAdvanced,

  /// The premium home card (the dark bank-card-style one, with its pace line
  /// and its choices). FREE gets a plain card with the same figures.
  luxuryHome,

  /// Performance beyond one month at a time: the other periods (a week,
  /// 30 days, 3/6/12 months, custom dates), the comparison with the period
  /// before (on the Performance tab and in the PDF report) and the notes.
  /// FREE follows one month at a time, any month.
  performanceFull,

  /// The curve of the month on the Performance tab. PRO only, no reward
  /// opens it (owner, 2026-12-25; was free).
  monthChart,

  /// The twelve months side by side on the Performance tab. PRO, or the
  /// first friend who joins through the invite link (owner, 2026-12-25).
  monthsCompare,
}

/// How a metered quota resets.
enum QuotaWindow {
  /// One-time allowance that never refills (FREE intro allowances).
  lifetime,

  /// Refills at the start of each calendar month.
  monthly,

  /// How many items may exist at once (wallets, goals…). Usage is the
  /// current count; deleting one frees a place.
  items,
}

/// A metered allowance for one (feature, plan). [limit] < 0 means unlimited.
class Quota {
  const Quota(this.limit, this.window);
  const Quota.unlimited() : this(-1, QuotaWindow.monthly);

  final int limit;
  final QuotaWindow window;

  bool get isUnlimited => limit < 0;
}

/// The gate for one feature: the minimum plan, and (if metered) the per-plan
/// quota. A feature with no [quotas] is a pure boolean gate.
class FeatureRule {
  const FeatureRule({
    required this.feature,
    required this.minTier,
    this.quotas,
    this.yearlyOnly = false,
  });

  final Feature feature;
  final Plan minTier;

  /// Only for paid plans billed yearly (any tier at or above [minTier]).
  final bool yearlyOnly;

  /// Per-plan allowance for metered features; null ⇒ boolean gate only.
  final Map<Plan, Quota>? quotas;

  bool get isMetered => quotas != null;
}

/// The catalog. Read via [ruleFor] / [quotaFor]; do not duplicate these numbers.
abstract final class FeatureCatalog {
  /// Locked quotas per docs/PRICING.md §2–§3 and §5.
  static const Map<Feature, FeatureRule> _rules = <Feature, FeatureRule>{
    Feature.dgotixAi: FeatureRule(
      feature: Feature.dgotixAi,
      minTier: Plan.free,
      quotas: <Plan, Quota>{
        // PRO only (and the 14-day trial's 5, counted on the server): no
        // FREE answers (owner's decision 2026-12-16; was 2 one-time).
        Plan.free: Quota(0, QuotaWindow.lifetime),
        Plan.pro: Quota(80, QuotaWindow.monthly),
      },
    ),
    Feature.cloudOcr: FeatureRule(
      feature: Feature.cloudOcr,
      minTier: Plan.free,
      quotas: <Plan, Quota>{
        // PRO only (and the 14-day trial's 5): FREE reads on the phone.
        Plan.free: Quota(0, QuotaWindow.monthly),
        Plan.pro: Quota(50, QuotaWindow.monthly),
      },
    ),
    Feature.advancedReports: FeatureRule(
      feature: Feature.advancedReports,
      minTier: Plan.pro,
    ),
    // Sync is everyone's: every record, all the history, on every plan.
    // (Was PRO-only, with FREE limited to the last few months.)
    Feature.cloudSyncFull: FeatureRule(
      feature: Feature.cloudSyncFull,
      minTier: Plan.free,
    ),
    Feature.portfolioFull: FeatureRule(
      feature: Feature.portfolioFull,
      minTier: Plan.pro,
    ),
    Feature.parallelRates: FeatureRule(
      feature: Feature.parallelRates,
      minTier: Plan.pro,
    ),
    // The document itself is everyone's: a report you cannot take with you
    // is not a report. What PRO buys is the longer periods (quarter, half,
    // year — Feature.advancedReports) and the written analysis.
    Feature.reportPdf: FeatureRule(
      feature: Feature.reportPdf,
      minTier: Plan.free,
    ),
    Feature.reportTrends: FeatureRule(
      feature: Feature.reportTrends,
      minTier: Plan.pro,
    ),
    Feature.projects: FeatureRule(
      feature: Feature.projects,
      minTier: Plan.pro,
    ),
    // Two wallets (General and one more) stay free; budgets, debts and
    // recurring rules: owner's decision 2026-12-24 (were 5, 2 and 4).
    Feature.wallets: FeatureRule(
      feature: Feature.wallets,
      minTier: Plan.free,
      quotas: _freeItems2,
    ),
    Feature.categoryIcons: FeatureRule(
      feature: Feature.categoryIcons,
      minTier: Plan.pro,
    ),
    Feature.metals: FeatureRule(
      feature: Feature.metals,
      minTier: Plan.pro,
    ),
    Feature.metalsAdvanced: FeatureRule(
      feature: Feature.metalsAdvanced,
      minTier: Plan.pro,
    ),
    Feature.multiCurrency: FeatureRule(
      feature: Feature.multiCurrency,
      minTier: Plan.pro,
    ),
    Feature.categoryBudgets: FeatureRule(
      feature: Feature.categoryBudgets,
      minTier: Plan.free,
      quotas: _freeItems3,
    ),
    // One goal free (owner's decision 2026-12-16; was two); more on Pro.
    Feature.goals: FeatureRule(
      feature: Feature.goals,
      minTier: Plan.free,
      quotas: _freeItems1,
    ),
    Feature.debts: FeatureRule(
      feature: Feature.debts,
      minTier: Plan.free,
      quotas: _freeItems1,
    ),
    Feature.darets: FeatureRule(
      feature: Feature.darets,
      minTier: Plan.free,
      quotas: _freeItems1,
    ),
    // A circle of up to twelve is free: that covers the usual ones (a monthly
    // circle that goes round in a year), so a new user can enter their real
    // daret and share it. Larger circles are on Pro. A daret that arrives by a
    // member's link is not counted here: joining one is free at any size.
    Feature.daretMembers: FeatureRule(
      feature: Feature.daretMembers,
      minTier: Plan.free,
      quotas: _freeItems12,
    ),
    Feature.seasons: FeatureRule(
      feature: Feature.seasons,
      minTier: Plan.free,
      quotas: _freeItems1,
    ),
    // Three recurring rules and one subscription free.
    Feature.recurringRules: FeatureRule(
      feature: Feature.recurringRules,
      minTier: Plan.free,
      quotas: _freeItems3,
    ),
    Feature.subscriptions: FeatureRule(
      feature: Feature.subscriptions,
      minTier: Plan.free,
      quotas: _freeItems1,
    ),
    Feature.healthDetails: FeatureRule(
      feature: Feature.healthDetails,
      minTier: Plan.pro,
    ),
    Feature.prioritySupport: FeatureRule(
      feature: Feature.prioritySupport,
      minTier: Plan.pro,
    ),
    Feature.salarySplit: FeatureRule(
      feature: Feature.salarySplit,
      minTier: Plan.pro,
    ),
    Feature.calculatorPro: FeatureRule(
      feature: Feature.calculatorPro,
      minTier: Plan.pro,
    ),
    Feature.proThemes: FeatureRule(
      feature: Feature.proThemes,
      minTier: Plan.pro,
    ),
    Feature.tripPhotoCard: FeatureRule(
      feature: Feature.tripPhotoCard,
      minTier: Plan.pro,
    ),
    Feature.smartAlerts: FeatureRule(
      feature: Feature.smartAlerts,
      minTier: Plan.pro,
    ),
    Feature.luxuryHome: FeatureRule(
      feature: Feature.luxuryHome,
      minTier: Plan.pro,
    ),
    Feature.performanceFull: FeatureRule(
      feature: Feature.performanceFull,
      minTier: Plan.pro,
    ),
    Feature.monthChart: FeatureRule(
      feature: Feature.monthChart,
      minTier: Plan.pro,
    ),
    Feature.monthsCompare: FeatureRule(
      feature: Feature.monthsCompare,
      minTier: Plan.pro,
    ),
  };

  // Counted features: FREE gets a few, the paid plans as many as they like.
  static const Map<Plan, Quota> _freeItems1 = <Plan, Quota>{
    Plan.free: Quota(1, QuotaWindow.items),
    Plan.pro: _unlimitedItems,
  };
  static const Map<Plan, Quota> _freeItems2 = <Plan, Quota>{
    Plan.free: Quota(2, QuotaWindow.items),
    Plan.pro: _unlimitedItems,
  };
  static const Map<Plan, Quota> _freeItems3 = <Plan, Quota>{
    Plan.free: Quota(3, QuotaWindow.items),
    Plan.pro: _unlimitedItems,
  };
  static const Map<Plan, Quota> _freeItems12 = <Plan, Quota>{
    Plan.free: Quota(12, QuotaWindow.items),
    Plan.pro: _unlimitedItems,
  };
  static const Quota _unlimitedItems = Quota(-1, QuotaWindow.items);

  static FeatureRule ruleFor(Feature f) => _rules[f]!;

  /// The metered allowance for [f] on [plan], or null when [f] is a boolean
  /// gate. Falls back to the plan's own quota; a plan below [minTier] returns a
  /// zero allowance so callers uniformly see "no budget".
  static Quota? quotaFor(Feature f, Plan plan) {
    final FeatureRule r = ruleFor(f);
    if (r.quotas == null) return null;
    if (!plan.atLeast(r.minTier)) return const Quota(0, QuotaWindow.monthly);
    return r.quotas![plan] ?? const Quota(0, QuotaWindow.monthly);
  }

  /// The lowest plan that unlocks [f] at all (its [minTier]).
  static Plan minTierFor(Feature f) => ruleFor(f).minTier;

  /// The lowest plan that would give a *larger* metered allowance than [plan]
  /// for a metered feature, or null when already at the top (or not metered).
  /// Used to point the upgrade CTA at the right next tier.
  static Plan? nextTierWithMore(Feature f, Plan plan) {
    final FeatureRule r = ruleFor(f);
    if (r.quotas == null) {
      return plan.atLeast(r.minTier) ? null : r.minTier;
    }
    final int current = (quotaFor(f, plan)?.limit ?? 0);
    for (final Plan p in Plan.values) {
      if (!p.atLeast(plan) || p == plan) continue;
      final int next = quotaFor(f, p)?.limit ?? 0;
      // Unlimited (-1) or a strictly higher finite cap both count as "more".
      if (next < 0 || (current >= 0 && next > current)) return p;
    }
    return null;
  }
}

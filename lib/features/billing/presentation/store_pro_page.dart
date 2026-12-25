import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/core/theme/theme_controller.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/billing/application/entitlement_controller.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/domain/plan.dart';
import 'package:smartbudget/features/billing/presentation/plan_labels.dart';
import 'package:smartbudget/features/billing/presentation/pro_trial_card.dart';
import 'package:smartbudget/features/settings/presentation/theme_style_name.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart'
    show featureTitle;
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Where Pro is bought, as plain words in the store app. Google Play lets an
/// app that sells nothing say so, without a direct link: never make this
/// tappable, a QR code, or put a price next to it (docs/PLAY_STORE.md).
const String kStoreProSite = 'dgotix.com';

int _proQuota(Feature f) => FeatureCatalog.quotaFor(f, Plan.pro)?.limit ?? 0;

/// One line on what a Pro feature does for the person, or null when its name
/// already says it.
String? proBenefit(AppLocalizations l, Feature f) => switch (f) {
      Feature.dgotixAi => l.storeProAiHint(_proQuota(f)),
      Feature.cloudOcr => l.storeProOcrHint(_proQuota(f)),
      Feature.smartAlerts => l.storeProAlertsHint,
      Feature.advancedReports => l.storeProReportsHint,
      Feature.healthDetails => l.storeProHealthHint,
      Feature.multiCurrency => l.storeProCurrencyHint,
      // The launched themes, by name.
      Feature.proThemes => <String>[
          for (final AppThemeStyle s in launchedThemeStyles)
            if (s != AppThemeStyle.classic) themeStyleName(l, s),
        ].join(' · '),
      Feature.luxuryHome => l.storeProHomeCardHint,
      Feature.categoryIcons => l.storeProColoursHint,
      _ => null,
    };

/// "You can subscribe to Pro on our website: dgotix.com", as plain words.
String storeProWhereText(AppLocalizations l) =>
    l.storeProWhere(ltr(kStoreProSite));

/// The same words under a button that opens what Pro adds, everywhere the
/// store app has one (owner's decision, 25 December 2026). Nothing on the
/// website, and nothing for an account that already pays for Pro. Never make
/// it tappable: see [kStoreProSite].
class StoreProWhere extends ConsumerWidget {
  const StoreProWhere({super.key, this.align = TextAlign.center});

  final TextAlign align;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!AppEnv.storeFreeMode) return const SizedBox.shrink();
    final Plan plan = ref.watch(remoteEntitlementProvider).valueOrNull?.plan ??
        ref.watch(effectivePlanProvider);
    if (plan == Plan.pro) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: DsSpacing.sm),
      child: Text(storeProWhereText(AppLocalizations.of(context)),
          textAlign: align,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: context.dsColors.textPrimary,
              fontWeight: FontWeight.w600)),
    );
  }
}

/// What Pro adds, in the Google Play app: features, the free plan's limits
/// next to Pro's, and in words where to subscribe. No price, no button to
/// buy, no link.
class StoreProContent extends ConsumerWidget {
  const StoreProContent({super.key});

  static const List<(Feature, IconData)> _smart = <(Feature, IconData)>[
    (Feature.dgotixAi, Icons.auto_awesome_rounded),
    (Feature.cloudOcr, Icons.document_scanner_outlined),
    (Feature.smartAlerts, Icons.notifications_active_outlined),
  ];

  static const List<(Feature, IconData)> _insight = <(Feature, IconData)>[
    (Feature.advancedReports, Icons.bar_chart_rounded),
    (Feature.monthChart, Icons.show_chart_rounded),
    (Feature.healthDetails, Icons.monitor_heart_outlined),
    (Feature.multiCurrency, Icons.currency_exchange_rounded),
  ];

  static const List<(Feature, IconData)> _look = <(Feature, IconData)>[
    if (AppEnv.proThemes) (Feature.proThemes, Icons.palette_outlined),
    (Feature.luxuryHome, Icons.dashboard_customize_outlined),
    (Feature.categoryIcons, Icons.color_lens_outlined),
  ];

  static const List<Feature> _counted = <Feature>[
    Feature.wallets,
    Feature.goals,
    Feature.categoryBudgets,
    Feature.debts,
    Feature.recurringRules,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final Plan plan = ref.watch(effectivePlanProvider);
    // A trial has Pro's features but may still want to know where to get it.
    final bool paid =
        (ref.watch(remoteEntitlementProvider).valueOrNull?.plan ?? plan) ==
            Plan.pro;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlassCard(
          accent: c.brand,
          child: Column(
            children: <Widget>[
              const _IconBox(Icons.workspace_premium_outlined, size: 52),
              const SizedBox(height: DsSpacing.md),
              Text(l.storePlanTitle,
                  textAlign: TextAlign.center,
                  style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: DsSpacing.xs),
              Text(l.upPopSub,
                  textAlign: TextAlign.center,
                  style: t.bodyMedium?.copyWith(color: c.textMuted)),
              const SizedBox(height: DsSpacing.md),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: DsSpacing.md, vertical: DsSpacing.xs),
                decoration: BoxDecoration(
                  color: c.brand.withValues(alpha: 0.12),
                  borderRadius: DsRadius.brPill,
                ),
                child: Text(l.subYoureOn(planName(l, plan)),
                    style: t.labelMedium?.copyWith(color: c.brand)),
              ),
            ],
          ),
        ),
        const SizedBox(height: DsSpacing.md),
        // Free, once per account, no card: nothing is sold here.
        const ProTrialCard(),
        // Near the top: many never scroll to the end of the page.
        if (!paid) ...<Widget>[
          GlassCard(
            accent: c.brand,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // Words only: see [kStoreProSite].
                Text(storeProWhereText(l),
                    style: t.bodyMedium?.copyWith(
                        color: c.textPrimary, fontWeight: FontWeight.w600)),
                const SizedBox(height: DsSpacing.xs),
                Text(l.storePlanBody,
                    style: t.bodySmall?.copyWith(color: c.textMuted)),
              ],
            ),
          ),
          const SizedBox(height: DsSpacing.md),
        ],
        _Group(title: l.storeProGroupSmart, features: _smart),
        const SizedBox(height: DsSpacing.md),
        _Group(title: l.storeProGroupInsight, features: _insight),
        const SizedBox(height: DsSpacing.md),
        _Group(title: l.storeProGroupLook, features: _look),
        const SizedBox(height: DsSpacing.md),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _GroupTitle(l.storeProCompare),
              const SizedBox(height: DsSpacing.sm),
              _CompareRow('', planName(l, Plan.free), 'Pro', head: true),
              for (final Feature f in _counted)
                _CompareRow(
                    featureTitle(l, f),
                    '${FeatureCatalog.quotaFor(f, Plan.free)?.limit ?? 0}',
                    l.storeProNoLimit),
            ],
          ),
        ),
        // Again at the end, for who read it all.
        const StoreProWhere(),
      ],
    );
  }
}

/// [StoreProContent] over the page the person is on, from a locked feature.
abstract final class StoreProSheet {
  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: context.dsColors.bgPage,
        builder: (BuildContext ctx) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
                DsSpacing.lg, 0, DsSpacing.lg, DsSpacing.lg),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const StoreProContent(),
                    const SizedBox(height: DsSpacing.sm),
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text(AppLocalizations.of(ctx).upgradeNotNow),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.features});

  final String title;
  final List<(Feature, IconData)> features;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _GroupTitle(title),
          for (final (Feature f, IconData icon) in features)
            Padding(
              padding: const EdgeInsets.only(top: DsSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _IconBox(icon),
                  const SizedBox(width: DsSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(featureTitle(l, f),
                            style: t.titleSmall?.copyWith(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w700)),
                        if (proBenefit(l, f) case final String hint) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(hint,
                              style:
                                  t.bodySmall?.copyWith(color: c.textMuted)),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(text,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: context.dsColors.brand, fontWeight: FontWeight.w700));
}

class _IconBox extends StatelessWidget {
  const _IconBox(this.icon, {this.size = 40});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.brand.withValues(alpha: 0.12),
        borderRadius: DsRadius.brMd,
      ),
      child: Icon(icon, color: c.brand, size: size * 0.55),
    );
  }
}

class _CompareRow extends StatelessWidget {
  const _CompareRow(this.label, this.free, this.pro, {this.head = false});

  final String label;
  final String free;
  final String pro;
  final bool head;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextStyle? s = Theme.of(context).textTheme.bodySmall;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: DsSpacing.sm),
      decoration: head
          ? null
          : BoxDecoration(border: Border(top: BorderSide(color: c.border))),
      child: Row(
        children: <Widget>[
          Expanded(
              flex: 5,
              child: Text(label, style: s?.copyWith(color: c.textPrimary))),
          Expanded(
              flex: 3,
              child: Text(free,
                  textAlign: TextAlign.center,
                  style: s?.copyWith(color: c.textMuted))),
          Expanded(
              flex: 3,
              child: Text(pro,
                  textAlign: TextAlign.center,
                  style: s?.copyWith(
                      color: c.brand, fontWeight: FontWeight.w700))),
        ],
      ),
    );
  }
}

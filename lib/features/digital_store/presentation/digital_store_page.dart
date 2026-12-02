import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/design_system/brand/dgotix_owl.dart';
import 'package:smartbudget/design_system/components/ds_badge.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// DGOTIX Digital Store: ready-made financial tools to design, print and use.
/// Not launched: reached only in builds made with DIGITAL_STORE=true, and
/// never in the Google Play build (AppEnv.digitalStore).
class DigitalStorePage extends StatelessWidget {
  const DigitalStorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(DsSpacing.pageGutter),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(l.storeTitle,
                  style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: DsSpacing.xs),
              Text(l.storeSubtitle,
                  style: t.bodyMedium?.copyWith(color: c.textMuted)),
              const SizedBox(height: DsSpacing.xxl),
              _Section(l.storeSectionSavings),
              _Product(
                title: l.jarProductTitle,
                description: l.jarProductDesc,
                route: '/store/savings-jars',
                icon: Icons.account_balance_wallet_rounded,
              ),
              const SizedBox(height: DsSpacing.xl),
              _Section(l.storeSectionPrints),
              _Product(
                title: l.stkProductTitle,
                description: l.stkProductDesc,
                route: '/store/prints',
                icon: Icons.auto_awesome_mosaic_rounded,
              ),
              const SizedBox(height: DsSpacing.lg),
              GlassCard(
                padding: const EdgeInsets.all(DsSpacing.lg),
                child: Row(
                  children: <Widget>[
                    const DgotixOwl(size: 44, headOnly: true),
                    const SizedBox(width: DsSpacing.md),
                    Expanded(
                      child: Text(l.storeMoreSoon,
                          style: t.bodyMedium?.copyWith(color: c.textMuted)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A heading above a group of products.
class _Section extends StatelessWidget {
  const _Section(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: DsSpacing.md),
        child: Text(title,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w800)),
      );
}

/// One product: the owl, its name with a "Free" badge, what it does, and
/// a button to open it.
class _Product extends StatelessWidget {
  const _Product({
    required this.title,
    required this.description,
    required this.route,
    required this.icon,
  });

  final String title;
  final String description;
  final String route;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return GlassCard(
      onTap: () => context.push(route),
      accent: c.brand,
      padding: const EdgeInsets.all(DsSpacing.xl),
      child: Row(
        children: <Widget>[
          // The DGOTIX owl: the face of every store product.
          Image.asset(BrandAssets.owlSaver, height: 96),
          const SizedBox(width: DsSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: DsSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Icon(icon, size: 20, color: c.brand),
                    Text(title,
                        style: t.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    DsBadge(label: l.storeFree, tone: DsBadgeTone.income),
                  ],
                ),
                const SizedBox(height: DsSpacing.xs),
                Text(description,
                    style: t.bodySmall?.copyWith(color: c.textMuted)),
                const SizedBox(height: DsSpacing.md),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DsButton(
                    label: l.jarOpen,
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () => context.push(route),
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

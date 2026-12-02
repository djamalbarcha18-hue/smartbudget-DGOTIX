import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/design_system/brand/dgotix_owl.dart';
import 'package:smartbudget/design_system/components/ds_badge.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/icons/sb_icons.dart';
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
              GlassCard(
                onTap: () => context.push('/store/savings-jars'),
                accent: c.brand,
                padding: const EdgeInsets.all(DsSpacing.xl),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 72,
                      height: 72,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.brand.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(SbIcons.moneyBoxFilled,
                          size: 38, color: c.brand),
                    ),
                    const SizedBox(width: DsSpacing.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Wrap(
                            spacing: DsSpacing.sm,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Text(l.jarProductTitle,
                                  style: t.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800)),
                              DsBadge(label: l.storeFree, tone: DsBadgeTone.income),
                            ],
                          ),
                          const SizedBox(height: DsSpacing.xs),
                          Text(l.jarProductDesc,
                              style:
                                  t.bodySmall?.copyWith(color: c.textMuted)),
                          const SizedBox(height: DsSpacing.md),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: DsButton(
                              label: l.jarOpen,
                              icon: Icons.arrow_forward_rounded,
                              onPressed: () =>
                                  context.push('/store/savings-jars'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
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

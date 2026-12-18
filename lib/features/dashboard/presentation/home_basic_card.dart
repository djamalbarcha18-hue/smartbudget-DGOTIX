import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/components/centimes_hint.dart';
import 'package:smartbudget/design_system/components/money_privacy.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/design_system/tokens/ds_typography.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/dashboard/application/dashboard_controller.dart';
import 'package:smartbudget/features/dashboard/presentation/home_income_line.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The FREE plan's home card: the period's net, then income, expenses and
/// the difference, in the app's plain card. The premium card (dark,
/// bank-card style, with the pace line and the user's own choice of figures)
/// is PRO ([Feature.luxuryHome]); the small PRO mark opens its offer.
class HomeBasicCard extends ConsumerWidget {
  const HomeBasicCard({super.key, required this.scope, required this.summary});
  final DashboardScope scope;
  final FinanceSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final bool masked = MoneyPrivacy.maybeOf(context)?.masked ?? false;
    String money(Money m) =>
        ltr(masked ? MoneyPrivacy.mask : MoneyFormatter.format(m));
    final Money net = summary.net;
    // The month's extra income and days to payday, as on the premium card.
    final String? incomeLine = homeIncomeLine(ref, l,
        scope: scope, currency: net.currencyCode, masked: masked);

    Widget figure(String label, Money value, Color color) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.labelSmall?.copyWith(color: c.textMuted)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(money(value),
                    style: DsTypography.mono(t.titleSmall ?? const TextStyle())
                        .copyWith(color: color, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        );

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(l.dashNetMonth,
                    style: t.bodyMedium?.copyWith(color: c.textMuted)),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: () => PlanLimits.allow(context, Feature.luxuryHome),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    // The PRO badge stays in the logo blue in every theme.
                    color: BrandAssets.logoBlue,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(Icons.auto_awesome_rounded,
                          size: 12, color: Colors.white),
                      const SizedBox(width: 3),
                      Text('PRO',
                          style: t.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: DsSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(money(net),
                style: DsTypography.mono(t.headlineMedium ?? const TextStyle())
                    .copyWith(
                        color: net.minorUnits < 0 ? c.expense : c.textPrimary,
                        fontWeight: FontWeight.w700)),
          ),
          CentimesHint(net,
              style: t.labelMedium?.copyWith(color: c.textMuted)),
          if (incomeLine != null)
            Text(incomeLine,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.labelMedium?.copyWith(color: c.textMuted)),
          const SizedBox(height: DsSpacing.md),
          Row(
            children: <Widget>[
              figure(l.kpiTotalIncome, summary.income, c.income),
              const SizedBox(width: DsSpacing.sm),
              figure(l.kpiTotalExpenses, summary.expense, c.expense),
              const SizedBox(width: DsSpacing.sm),
              figure(l.dashDifference, net,
                  net.minorUnits < 0 ? c.expense : c.textPrimary),
            ],
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/billing/application/entitlement_controller.dart';
import 'package:smartbudget/features/billing/data/trial_service.dart';
import 'package:smartbudget/features/billing/domain/entitlement.dart';
import 'package:smartbudget/features/billing/domain/plan.dart';
import 'package:smartbudget/features/billing/presentation/pro_trial_offer.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The one free PRO trial: offered to a FREE account that hasn't had it, then
/// shows until when it runs. The server decides who may start one. On the
/// website's plans page and in the store app's Pro page: it is free, takes no
/// card and sells nothing.
class ProTrialCard extends ConsumerStatefulWidget {
  const ProTrialCard({super.key});

  @override
  ConsumerState<ProTrialCard> createState() => _ProTrialCardState();
}

class _ProTrialCardState extends ConsumerState<ProTrialCard> {
  bool _busy = false;

  Future<void> _start() async {
    setState(() => _busy = true);
    await ProTrialOffer.start(context, ref);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(authControllerProvider).isAuthenticated) {
      return const SizedBox.shrink();
    }
    final Entitlement? e = ref.watch(remoteEntitlementProvider).valueOrNull;
    if (e == null) return const SizedBox.shrink();
    final bool running = e.trialActiveAt(AppClock.now());
    if (!running && (e.plan != Plan.free || e.trialUsed)) {
      return const SizedBox.shrink();
    }

    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final Widget words = Row(
      children: <Widget>[
        Icon(running ? Icons.hourglass_top_rounded : Icons.redeem_outlined,
            size: 20, color: c.brand),
        const SizedBox(width: DsSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                  running
                      ? l.trialActive(
                          ltr(isoDate(e.trialExpiresAt!.toLocal())))
                      : l.trialTitle(kProTrialDays),
                  style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(
                  running
                      ? l.trialActiveBody
                      : '${l.trialBody} ${l.trialLimits(kProTrialAi, kProTrialScans)}',
                  style: t.labelSmall?.copyWith(color: c.textMuted)),
            ],
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: DsSpacing.md),
      child: GlassCard(
        accent: c.brand,
        child: running
            ? words
            : LayoutBuilder(builder: (BuildContext context, BoxConstraints b) {
                // Beside the words the button would squeeze them on a phone.
                final bool wide = b.maxWidth >= 480;
                final Widget button = DsButton(
                  label: _busy ? l.trialStarting : l.trialStart,
                  expand: !wide,
                  onPressed: _busy ? null : _start,
                );
                return wide
                    ? Row(children: <Widget>[
                        Expanded(child: words),
                        const SizedBox(width: DsSpacing.sm),
                        button,
                      ])
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          words,
                          const SizedBox(height: DsSpacing.md),
                          button,
                        ],
                      );
              }),
      ),
    );
  }
}

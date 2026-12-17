import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/design_system/brand/branded_title.dart';
import 'package:smartbudget/design_system/brand/dgotix_owl.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/assistant/application/ai_backend.dart';
import 'package:smartbudget/features/assistant/presentation/ai_usage_card.dart';
import 'package:smartbudget/features/assistant/presentation/ask_dgotix_card.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// DGOTIX AI: the real AI only (ask DGOTIX, the AI report analysis and the
/// questions left). The rule-based notes computed on the device are not AI
/// and live in the dashboard's Performance tab, under "Notes".
///
/// The conversational assistant is provided by DGOTIX itself (server gateway,
/// plan quotas); users never bring their own AI key.
class AssistantPage extends ConsumerWidget {
  const AssistantPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(DsSpacing.pageGutter),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  BrandedTitle(l.brandAi,
                      style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(color: context.dsColors.onPage)),
                ],
              ),
              const SizedBox(height: DsSpacing.xs),
              const SizedBox(height: DsSpacing.lg),
              // DGOTIX AI answers through our servers within the plan quota;
              // signed out, a card invites the user to sign in.
              if (ref.watch(assistantReadyProvider)) ...<Widget>[
                const AskDgotixCard(),
                const SizedBox(height: DsSpacing.md),
                const AiUsageCard(),
              ] else
                const _AssistantLockedCard(),
              const SizedBox(height: DsSpacing.lg),
              _DisclaimerNote(message: l.aiPrivacyNote),
            ],
          ),
        ),
      ),
    );
  }
}

class _DisclaimerNote extends StatelessWidget {
  const _DisclaimerNote({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(Icons.shield_outlined, size: 14, color: c.textFaint),
        const SizedBox(width: DsSpacing.xs),
        Expanded(
          child: Text(message,
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: c.textFaint)),
        ),
      ],
    );
  }
}

/// Shown while the chat can't run here (signed out): it invites the user to
/// sign in, with answers included according to the plan.
class _AssistantLockedCard extends StatelessWidget {
  const _AssistantLockedCard();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return GlassCard(
      accent: c.brand,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // A smiling owl welcomes the user to sign in; it opens its eyes
          // to watch the user's finger and hops when tapped.
          const DgotixOwl(size: 64, smiling: true, interactive: true),
          const SizedBox(width: DsSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l.aiLockedTitle,
                    style:
                        t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: DsSpacing.xs),
                Text(l.aiLockedBody,
                    style: t.bodySmall?.copyWith(color: c.textMuted)),
                if (AppEnv.hasSupabase) ...<Widget>[
                  const SizedBox(height: DsSpacing.md),
                  DsButton(
                    label: l.aiLockedCta,
                    icon: Icons.login_rounded,
                    variant: DsButtonVariant.secondary,
                    onPressed: () => context.go('/login'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:smartbudget/design_system/components/forward_chevron.dart';
import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/features/install/presentation/install_widgets.dart';
import 'package:smartbudget/features/smart_guide/application/smart_guide_controller.dart';

/// Help & Support — contact channel, legal resources, and an FAQ.
///
/// No financial logic. The support email/links come from [AppConfig] (single
/// source of truth). A full help center (guides, ticketing) plugs in later
/// without touching this screen's structure.
class SupportPage extends StatelessWidget {
  const SupportPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(DsSpacing.pageGutter),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(l.pageSupport,
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: DsSpacing.xl),

              // Contact.
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(Icons.support_agent_outlined,
                            size: 18, color: c.brand),
                        const SizedBox(width: DsSpacing.sm),
                        Text(l.supportContact,
                            style: Theme.of(context).textTheme.titleMedium),
                      ],
                    ),
                    const SizedBox(height: DsSpacing.xs),
                    Text(
                        AppConfig.hasSupportEmail
                            ? l.supportContactHint
                            : l.supportEmailSoon,
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: DsSpacing.lg),
                    if (!AppConfig.hasSupportEmail)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: () => context.go('/guide'),
                          icon: Icon(Icons.explore_outlined,
                              size: 16, color: c.brand),
                          label: Text(l.guideTitle,
                              style: TextStyle(color: c.brand)),
                        ),
                      )
                    else
                    for (final String email in AppConfig.supportEmails)
                    ...<Widget>[
                    if (email != AppConfig.supportEmails.first)
                      const SizedBox(height: DsSpacing.sm),
                    Container(
                      padding: const EdgeInsets.all(DsSpacing.md),
                      decoration: BoxDecoration(
                        color: c.surfaceMuted,
                        borderRadius: DsRadius.brMd,
                        border: Border.all(color: c.border),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(Icons.mail_outline_rounded,
                              size: 18, color: c.textMuted),
                          const SizedBox(width: DsSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(l.supportEmailLabel,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(color: c.textMuted)),
                                const SizedBox(height: 2),
                                Text(email,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: l.supportWriteEmail,
                            onPressed: () => launchUrl(Uri(
                              scheme: 'mailto',
                              path: email,
                              query: 'subject='
                                  '${Uri.encodeComponent(l.supportEmailSubject)}',
                            )),
                            icon: Icon(Icons.send_outlined,
                                size: 16, color: c.brand),
                          ),
                          IconButton(
                            tooltip: l.supportCopyEmail,
                            onPressed: () async {
                              await Clipboard.setData(
                                  ClipboardData(text: email));
                              if (context.mounted) {
                                AppNotify.success(l.supportEmailCopied);
                              }
                            },
                            icon: Icon(Icons.copy_outlined,
                                size: 16, color: c.brand),
                          ),
                        ],
                      ),
                    ),
                    ],
                    if (AppConfig.hasSupportWhatsApp) ...<Widget>[
                      const SizedBox(height: DsSpacing.sm),
                      Container(
                        padding: const EdgeInsets.all(DsSpacing.md),
                        decoration: BoxDecoration(
                          color: c.surfaceMuted,
                          borderRadius: DsRadius.brMd,
                          border: Border.all(color: c.border),
                        ),
                        child: Row(
                          children: <Widget>[
                            Icon(Icons.chat_outlined,
                                size: 18, color: c.textMuted),
                            const SizedBox(width: DsSpacing.md),
                            Expanded(
                              child: Text(l.supportWhatsApp,
                                  style:
                                      Theme.of(context).textTheme.titleSmall),
                            ),
                            IconButton(
                              key: const ValueKey<String>('support-whatsapp'),
                              tooltip: l.supportWhatsApp,
                              onPressed: () => launchUrl(
                                  Uri.parse(
                                      'https://wa.me/${AppConfig.supportWhatsApp.trim()}'),
                                  mode: LaunchMode.externalApplication),
                              icon: Icon(Icons.send_outlined,
                                  size: 16, color: c.brand),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: DsSpacing.lg),

              // Resources / legal.
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(Icons.menu_book_outlined,
                            size: 18, color: c.brand),
                        const SizedBox(width: DsSpacing.sm),
                        Text(l.supportResources,
                            style: Theme.of(context).textTheme.titleMedium),
                      ],
                    ),
                    const SizedBox(height: DsSpacing.sm),
                    _ResourceRow(
                        icon: Icons.explore_outlined,
                        label: l.guideTitle,
                        route: '/guide'),
                    // The guided tour of the app, again (it was in Settings:
                    // help is in one place now).
                    Consumer(
                      builder: (BuildContext context, WidgetRef ref, _) =>
                          _ResourceRow(
                        key: const ValueKey<String>('smart-guide-replay'),
                        icon: Icons.play_circle_outline_rounded,
                        label: l.sgTourReplay,
                        onTap: () =>
                            ref.read(smartGuideProvider.notifier).start(),
                      ),
                    ),
                    _ResourceRow(
                        icon: Icons.privacy_tip_outlined,
                        label: l.footerPrivacy,
                        route: '/legal/privacy'),
                    _ResourceRow(
                        icon: Icons.description_outlined,
                        label: l.footerTerms,
                        route: '/legal/terms'),
                  ],
                ),
              ),
              const SizedBox(height: DsSpacing.lg),

              // FAQ — factual answers about how the app itself works.
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Icon(Icons.quiz_outlined, size: 18, color: c.brand),
                        const SizedBox(width: DsSpacing.sm),
                        Text(l.supportFaq,
                            style: Theme.of(context).textTheme.titleMedium),
                      ],
                    ),
                    const SizedBox(height: DsSpacing.xs),
                    Text(l.supportFaqHint,
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: DsSpacing.sm),
                    for (final (String, String) qa in <(String, String)>[
                      (l.faqPrivacyQ, l.faqPrivacyA),
                      (l.faqAiDataQ, l.faqAiDataA),
                      (l.faqCurrencyQ, l.faqCurrencyA),
                      (l.faqRatesQ, l.faqRatesA),
                      (l.faqBudgetQ, l.faqBudgetA),
                      (l.faqZakatQ, l.faqZakatA),
                      (l.faqBackupQ, l.faqBackupA),
                      (l.faqReceiptQ, l.faqReceiptA),
                      (l.faqDeleteQ, l.faqDeleteA),
                      (l.faqRefundQ, l.faqRefundA),
                    ])
                      _FaqItem(question: qa.$1, answer: qa.$2),
                  ],
                ),
              ),
              // Install on the home screen (the web app only).
              if (kIsWeb) ...<Widget>[
                const SizedBox(height: DsSpacing.lg),
                const GlassCard(child: InstallSection()),
              ],
              const SizedBox(height: DsSpacing.lg),
              // About: the app and its version.
              GlassCard(
                child: Row(
                  children: <Widget>[
                    Icon(Icons.info_outline_rounded,
                        size: 18, color: c.brand),
                    const SizedBox(width: DsSpacing.sm),
                    Expanded(
                      child: Text(
                          '${AppConfig.parentBrand} · ${AppConfig.appName}',
                          style: Theme.of(context).textTheme.titleSmall),
                    ),
                    Text('${l.aboutVersion} ${AppConfig.version}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: c.textMuted)),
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

/// A single expandable FAQ entry (question row that reveals the answer).
class _FaqItem extends StatelessWidget {
  const _FaqItem({required this.question, required this.answer});
  final String question;
  final String answer;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Theme(
      // Remove the default divider lines ExpansionTile draws when expanded.
      data: Theme.of(context)
          .copyWith(dividerColor: Colors.transparent, splashColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: DsSpacing.md),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        iconColor: c.brand,
        collapsedIconColor: c.textFaint,
        title: Text(question,
            style: Theme.of(context).textTheme.bodyMedium),
        children: <Widget>[
          Text(answer,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: c.textMuted, height: 1.5)),
        ],
      ),
    );
  }
}

class _ResourceRow extends StatelessWidget {
  const _ResourceRow({
    super.key,
    required this.icon,
    required this.label,
    this.route,
    this.onTap,
  });
  final IconData icon;
  final String label;
  final String? route;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return InkWell(
      borderRadius: DsRadius.brMd,
      onTap: onTap ?? () => context.go(route!),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: DsSpacing.md),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 18, color: c.textMuted),
            const SizedBox(width: DsSpacing.md),
            Expanded(
              child: Text(label,
                  style: Theme.of(context).textTheme.bodyMedium),
            ),
            ForwardChevron(size: 18, color: c.textFaint),
          ],
        ),
      ),
    );
  }
}

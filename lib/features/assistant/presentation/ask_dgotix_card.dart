import 'dart:async';

import 'package:flutter/material.dart';
import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/features/ai/application/ai_consent.dart';
import 'package:smartbudget/features/billing/presentation/plan_labels.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/features/billing/presentation/pro_trial_offer.dart';
import 'package:smartbudget/features/billing/presentation/store_pro_page.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_popup.dart';
import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/core/network/connectivity.dart';
import 'package:smartbudget/design_system/brand/dgotix_owl.dart';
import 'package:smartbudget/design_system/components/markdown_text.dart';
import 'package:smartbudget/features/assistant/domain/ai_conversation.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/components/latin_digits_formatter.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/ai/data/ai_gateway_service.dart';
import 'package:smartbudget/features/ai/application/ai_server_quota.dart';
import 'package:smartbudget/features/ai/domain/ai_errors.dart';
import 'package:smartbudget/features/ai/domain/ai_quota.dart';
import 'package:smartbudget/features/ai/domain/ai_registry.dart';
import 'package:smartbudget/features/assistant/application/ai_backend.dart';
import 'package:smartbudget/features/assistant/application/ai_usage_controller.dart';
import 'package:smartbudget/features/assistant/application/ask_ai_controller.dart';
import 'package:smartbudget/features/assistant/data/ai_report_service.dart';
import 'package:smartbudget/features/billing/application/entitlement_controller.dart';
import 'package:smartbudget/features/billing/application/feature_gate_provider.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/domain/feature_gate.dart';
import 'package:smartbudget/features/billing/domain/plan.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';

/// "Ask DGOTIX AI" — a lightweight chat that sends the user's question (plus a
/// compact real-data context) to the DGOTIX AI gateway, which answers within the
/// plan's quota. The conversation is saved on-device; suggestion chips help
/// start. Shown only when the gateway is available.
class AskDgotixCard extends ConsumerStatefulWidget {
  const AskDgotixCard({super.key});

  @override
  ConsumerState<AskDgotixCard> createState() => _AskDgotixCardState();
}

class _AskDgotixCardState extends ConsumerState<AskDgotixCard> {
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _busy = false;
  String? _error; // already-localized message
  bool _errorIsQuota = false; // error is a quota wall ⇒ offer Upgrade
  bool _answered = false; // an answer just arrived ⇒ the owl cheers
  bool _reading = false; // the user is typing ⇒ the owl looks down
  Timer? _answeredTimer;

  @override
  void initState() {
    super.initState();
    // The owl looks down while the user types.
    _ctrl.addListener(_onTyping);
    _focus.addListener(_onTyping);
    // The server's own count, so the balance shown is the real one.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(assistantReadyProvider)) {
        ref.read(aiGatewayServiceProvider).status().ignore();
      }
    });
  }

  void _onTyping() {
    final bool reading = _focus.hasFocus || _ctrl.text.isNotEmpty;
    if (reading != _reading) setState(() => _reading = reading);
  }

  /// What the owl in the header shows.
  OwlMood get _mood {
    if (_busy) return OwlMood.thinking;
    if (_error != null) return OwlMood.confused;
    if (_answered) return OwlMood.happy;
    if (_reading) return OwlMood.reading;
    return OwlMood.idle;
  }

  @override
  void dispose() {
    _answeredTimer?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _sendText(String raw) async {
    final String q = raw.trim();
    if (q.isEmpty || _busy) return;
    if (!ref.read(assistantReadyProvider)) return;
    final AppLocalizations l = AppLocalizations.of(context);
    final String ctx = ref.read(aiContextProvider);
    final ChatMessagesController chat = ref.read(chatMessagesProvider.notifier);
    final AiUsageController usage = ref.read(aiUsageProvider.notifier);

    // The assistant runs on DGOTIX's server: say so, and keep the question.
    if (ref.read(isOfflineProvider)) {
      setState(() => _error = l.askAiOffline);
      return;
    }
    // DGOTIX AI is PRO: a FREE account is offered its 14-day trial the
    // first time it asks (the question is kept and sent once it starts);
    // without a trial to offer, it is told so, with the upgrade.
    if (ref.read(effectivePlanProvider) == Plan.free &&
        ref.read(featureGateProvider(Feature.dgotixAi)).limit == 0) {
      final bool started = await ProTrialOffer.ask(context, ref);
      if (!mounted) return;
      if (!started) {
        setState(() {
          _error = _proOnly(l);
          _errorIsQuota = true;
        });
        return;
      }
    }
    // Asked once: what is sent to DGOTIX AI, and where.
    if (!await AiConsent.ensure(context, ref,
            use: AiConsentUse.chat) || !mounted) return;
    _ctrl.clear();
    chat.add(ChatMessage(fromUser: true, text: q));
    // Memory: the recent turns before this question, trimmed and alternating.
    final List<ChatMessage> history =
        AiConversation.history(ref.read(chatMessagesProvider));
    setState(() {
      _busy = true;
      _error = null;
      _errorIsQuota = false;
    });

    try {
      // DGOTIX AI: keys, routing, quota and failover all happen server-side.
      final GatewayAnswer a = await ref.read(aiGatewayServiceProvider).ask(
          task: AiTaskType.chat, prompt: q, context: ctx, history: history);
      chat.add(ChatMessage(fromUser: false, text: a.text));
      if (mounted) {
        setState(() => _answered = true);
        _answeredTimer?.cancel();
        _answeredTimer = Timer(const Duration(seconds: 2), () {
          if (mounted) setState(() => _answered = false);
        });
      }
      usage.record(a.model.isEmpty ? 'dgotix-ai' : a.model,
          inputTokens: a.inputTokens, outputTokens: a.outputTokens);
    } on AiFailure catch (e) {
      if (mounted) {
        setState(() {
          _error = _gatewayError(l, e);
          _errorIsQuota = e.kind == AiErrorKind.quotaExceeded;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = l.askAiErrGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The store app names the plan and, in plain words, where to subscribe.
  static String _proOnly(AppLocalizations l) => AppEnv.storeFreeMode
      ? '${l.upgradeLockedBody(l.featAi, 'Pro')} ${storeProWhereText(l)}'
      : l.askAiProOnly;

  String _gatewayError(AppLocalizations l, AiFailure e) => switch (e.kind) {
        // No allowance at all (FREE, outside the trial): the PRO wording.
        AiErrorKind.quotaExceeded => e.quota?.limit == 0
            ? _proOnly(l)
            : (_spentText(l, e.quota) ?? l.askAiErrQuota),
        AiErrorKind.rateLimited => l.askAiErrRate,
        _ => l.askAiUnavailable,
      };

  /// The clear "all used" message with the limit and the day it starts over;
  /// null (the general wording) for a one-time allowance or an unknown reset.
  static String? _spentText(AppLocalizations l, AiQuotaInfo? q) =>
      q == null || q.lifetime || q.resetsAt == null
          ? null
          : l.askAiErrQuotaSpent(q.limit, isoDate(q.resetsAt!.toLocal()));

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AiQuotaInfo? serverQuota = ref.watch(aiServerQuotaProvider);
    // PRO is the top plan: spending its allowance has no upgrade to offer.
    final bool canUpgrade = ref.watch(effectivePlanProvider) != Plan.pro;
    final List<ChatMessage> msgs = ref.watch(chatMessagesProvider);
    // Plan-quota nudges (80% / 90% / 100%); the server is the real enforcer.
    final GateDecision gate = ref.watch(featureGateProvider(Feature.dgotixAi));
    final List<String> suggestions = <String>[
      l.askAiSuggest1,
      l.askAiSuggest2,
      l.askAiSuggest3,
      l.askAiSuggest4,
    ];

    return GlassCard(
      accent: c.brand,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              // The page's one owl: it watches, reads along, sways while
              // DGOTIX AI thinks, cheers an answer and frowns at an error.
              DgotixOwl(
                  size: 44,
                  headOnly: true,
                  interactive: true,
                  animate: _busy,
                  mood: _mood),
              const SizedBox(width: DsSpacing.sm),
              Expanded(
                child: Text(l.askAiTitle,
                    style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              ),
              if (msgs.isNotEmpty)
                IconButton(
                  tooltip: l.askAiClear,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.delete_sweep_outlined,
                      size: 18, color: c.textMuted),
                  onPressed: _busy
                      ? null
                      : () => ref.read(chatMessagesProvider.notifier).clear(),
                ),
            ],
          ),
          const SizedBox(height: DsSpacing.sm),
          if (msgs.isEmpty && !_busy && _error == null) ...<Widget>[
            Text(l.askAiIntro,
                style: t.bodySmall?.copyWith(color: c.textMuted)),
            const SizedBox(height: DsSpacing.md),
            Wrap(
              spacing: DsSpacing.sm,
              runSpacing: DsSpacing.sm,
              children: <Widget>[
                for (final String s in suggestions)
                  _SuggestionChip(
                      label: s, onTap: _busy ? null : () => _sendText(s)),
              ],
            ),
          ] else
            for (final ChatMessage m in msgs) ...<Widget>[
              _Bubble(msg: m),
              const SizedBox(height: DsSpacing.sm),
            ],
          if (_busy) ...<Widget>[
            const SizedBox(height: DsSpacing.xs),
            Text(l.askAiThinking,
                style: t.bodySmall?.copyWith(color: c.textMuted)),
          ],
          if (_error != null) ...<Widget>[
            const SizedBox(height: DsSpacing.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(Icons.error_outline_rounded, size: 16, color: c.expense),
                const SizedBox(width: DsSpacing.sm),
                Expanded(
                  child: Text(_error!,
                      style: t.bodySmall?.copyWith(color: c.expense)),
                ),
              ],
            ),
            if (_errorIsQuota && canUpgrade) ...<Widget>[
              const SizedBox(height: DsSpacing.sm),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: _UpgradeButton(label: upgradeLabel(l, ai: true)),
              ),
            ],
          ],
          if (_error == null)
            _QuotaNudge(
                gate: gate, server: serverQuota, canUpgrade: canUpgrade),
          const SizedBox(height: DsSpacing.md),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  inputFormatters: LatinDigitsFormatter.only,
                  controller: _ctrl,
                  focusNode: _focus,
                  enabled: !_busy,
                  textInputAction: TextInputAction.send,
                  onSubmitted: _sendText,
                  minLines: 1,
                  maxLines: 4,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l.askAiHint,
                    filled: true,
                    fillColor: c.surfaceMuted,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: DsSpacing.md, vertical: DsSpacing.sm),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: DsRadius.brMd,
                      borderSide: BorderSide(color: c.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: DsRadius.brMd,
                      borderSide: BorderSide(color: c.brand),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: DsSpacing.sm),
              _SendButton(busy: _busy, onSend: () => _sendText(_ctrl.text)),
            ],
          ),
          const SizedBox(height: DsSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.shield_outlined, size: 13, color: c.textFaint),
              const SizedBox(width: DsSpacing.xs),
              Expanded(
                child: Text(l.askAiDisclaimer,
                    style: t.labelSmall?.copyWith(color: c.textFaint)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Advisory usage nudge for the server gateway. Shows nothing until the user
/// crosses ~80% of the period allowance (per docs/PRICING.md §6); at/over the
/// limit it surfaces the upgrade-only wall.
class _QuotaNudge extends StatelessWidget {
  const _QuotaNudge(
      {required this.gate, this.server, required this.canUpgrade});
  final GateDecision gate;
  final bool canUpgrade;

  /// What the server says about the allowance, once it has said.
  final AiQuotaInfo? server;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AiQuotaInfo? s = server;
    // The server's count is the real one; the plan table only stands in until
    // it has answered.
    final int? limit = s?.limit ?? gate.limit;
    final int? remaining = s?.remaining ?? gate.remaining;
    final double? frac = s?.usedFraction ?? gate.usedFraction;
    if (limit == null || remaining == null || frac == null) {
      return const SizedBox.shrink();
    }
    final bool over = s != null ? s.spent : !gate.allowed;
    final bool lifetime =
        s != null ? s.lifetime : gate.window == QuotaWindow.lifetime;
    final String left = lifetime
        ? l.aiQuotaLeftLifetime(remaining, limit)
        : l.aiQuotaLeftMonth(remaining, limit);
    final String? renews = (s != null && !lifetime && s.resetsAt != null)
        ? l.aiQuotaResetsOn(isoDate(s.resetsAt!.toLocal()))
        : null;

    // Comfortably under budget: a quiet line with the balance, no box.
    if (frac < 0.8) {
      if (s == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: DsSpacing.sm),
        child: Text(renews == null ? left : '$left · $renews',
            style: t.labelSmall?.copyWith(color: c.textMuted)),
      );
    }

    final Color color = over ? c.expense : c.saving;

    return Padding(
      padding: const EdgeInsets.only(top: DsSpacing.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: DsSpacing.md, vertical: DsSpacing.sm),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: DsRadius.brMd,
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: <Widget>[
            Icon(over ? Icons.lock_outline_rounded : Icons.info_outline_rounded,
                size: 16, color: color),
            const SizedBox(width: DsSpacing.sm),
            Expanded(
              child: Text(
                over
                    ? (_AskDgotixCardState._spentText(l, s) ?? l.askAiErrQuota)
                    : '${l.aiQuotaNear} $left${renews == null ? '' : ' · $renews'}',
                style: t.labelSmall
                    ?.copyWith(color: color, fontWeight: FontWeight.w600),
              ),
            ),
            if (canUpgrade) ...<Widget>[
              const SizedBox(width: DsSpacing.sm),
              _UpgradeButton(label: upgradeLabel(l, ai: true)),
            ],
          ],
        ),
      ),
    );
  }
}

/// A compact button that takes the user to the Plans screen. Upgrade is the
/// only call to action on a quota wall.
class _UpgradeButton extends StatelessWidget {
  const _UpgradeButton({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Material(
      color: c.brand,
      borderRadius: DsRadius.brPill,
      child: InkWell(
        borderRadius: DsRadius.brPill,
        onTap: () => UpgradePopup.show(context),
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: DsSpacing.md, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.arrow_upward_rounded, size: 14, color: c.onBrand),
              const SizedBox(width: 4),
              Text(
                label,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: c.onBrand, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return InkWell(
      borderRadius: DsRadius.brPill,
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: DsSpacing.md, vertical: 8),
        decoration: BoxDecoration(
          color: c.surfaceMuted,
          borderRadius: DsRadius.brPill,
          border: Border.all(color: c.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.add_rounded, size: 14, color: c.brand),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(color: c.textPrimary)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.busy, required this.onSend});
  final bool busy;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Material(
      color: busy ? c.surfaceMuted : c.brand,
      borderRadius: DsRadius.brMd,
      child: InkWell(
        borderRadius: DsRadius.brMd,
        onTap: busy ? null : onSend,
        child: Padding(
          padding: const EdgeInsets.all(DsSpacing.sm),
          child: Icon(Icons.send_rounded,
              size: 20, color: busy ? c.textFaint : c.onBrand),
        ),
      ),
    );
  }
}

class _Bubble extends ConsumerWidget {
  const _Bubble({required this.msg});
  final ChatMessage msg;

  Future<void> _report(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l = AppLocalizations.of(context);
    final (AiReportReason, String)? r =
        await showDialog<(AiReportReason, String)>(
      context: context,
      builder: (_) => const _ReportDialog(),
    );
    if (r == null) return;
    final bool sent = await ref
        .read(aiReportServiceProvider)
        .send(reason: r.$1, answer: msg.text, note: r.$2);
    ref.read(chatMessagesProvider.notifier).remove(msg);
    sent
        ? AppNotify.success(l.aiReportThanks)
        : AppNotify.error(l.aiReportFailed);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final bool user = msg.fromUser;
    return Align(
      alignment: user
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: DsSpacing.md, vertical: DsSpacing.sm),
          decoration: BoxDecoration(
            color: user ? c.brand.withValues(alpha: 0.14) : c.surfaceMuted,
            borderRadius: DsRadius.brMd,
            border: Border.all(
                color: user ? c.brand.withValues(alpha: 0.30) : c.border),
          ),
          child: user
              ? SelectableText(
                  msg.text,
                  style: t.bodyMedium?.copyWith(color: c.textPrimary),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    // Formatted answer (bold, bullets) instead of raw symbols.
                    MarkdownText(msg.text),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: AppLocalizations.of(context).aiReport,
                          icon: Icon(Icons.flag_outlined,
                              size: 16, color: c.textFaint),
                          onPressed: () => _report(context, ref),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: AppLocalizations.of(context).askAiCopy,
                          icon: Icon(Icons.copy_rounded,
                              size: 16, color: c.textFaint),
                          onPressed: () async {
                            final String done =
                                AppLocalizations.of(context).askAiCopied;
                            await Clipboard.setData(
                                ClipboardData(text: msg.text));
                            AppNotify.success(done);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Pick why the answer is a problem (and optionally say more).
class _ReportDialog extends StatefulWidget {
  const _ReportDialog();

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  AiReportReason? _reason;
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    String label(AiReportReason r) => switch (r) {
          AiReportReason.inaccurate => l.aiReportInaccurate,
          AiReportReason.harmful => l.aiReportHarmful,
          AiReportReason.other => l.aiReportOther,
        };
    return AlertDialog(
      backgroundColor: c.bgElevated,
      title: Text(l.aiReport),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(l.aiReportWhy, style: t.bodyMedium),
          const SizedBox(height: DsSpacing.sm),
          Wrap(
            spacing: DsSpacing.sm,
            runSpacing: DsSpacing.sm,
            children: <Widget>[
              for (final AiReportReason r in AiReportReason.values)
                ChoiceChip(
                  label: Text(label(r)),
                  selected: _reason == r,
                  onSelected: (_) => setState(() => _reason = r),
                ),
            ],
          ),
          const SizedBox(height: DsSpacing.md),
          TextField(
            controller: _note,
            maxLength: 500,
            maxLines: 3,
            minLines: 1,
            decoration: InputDecoration(labelText: l.aiReportNote),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: _reason == null
              ? null
              : () => Navigator.of(context).pop((_reason!, _note.text)),
          child: Text(l.aiReportSend),
        ),
      ],
    );
  }
}

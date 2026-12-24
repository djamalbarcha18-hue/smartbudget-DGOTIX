/// The rewards journey: every three friends who join through the link earn one
/// reward of the member's choice (three steps, 3 / 6 / 9). The ladder, the
/// progress to the next step, the pick, the share button and the link.
///
/// Deliberately quiet: it lives where someone goes looking for it and never
/// interrupts. The app asks for a share in one other place only — when a
/// limit is actually reached — which is the moment the offer is useful rather
/// than noise.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smartbudget/design_system/components/ds_flip.dart';

import 'package:smartbudget/design_system/components/forward_chevron.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/ds_section_header.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/referrals/application/referrals_controller.dart';
import 'package:smartbudget/features/referrals/domain/referral_link.dart';
import 'package:smartbudget/features/referrals/domain/referral_reward.dart';
import 'package:smartbudget/features/referrals/domain/reward_journey.dart';
import 'package:smartbudget/features/share/presentation/share_app_sheet.dart';
import 'package:smartbudget/features/share/domain/share_qr.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';

class InviteRewardsCard extends ConsumerWidget {
  const InviteRewardsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;

    final String? code = ref.watch(referralCodeProvider).valueOrNull;
    // The welcome gift of someone who was invited, while it runs.
    final DateTime? giftAt = ref.watch(welcomeGiftProvider).valueOrNull;
    final RewardJourney journey = ref.watch(rewardJourneyProvider);
    // Kept for good once this member brought a friend of their own;
    // otherwise until its days end (counted once a month of entries is
    // on record), with the way to keep it.
    final bool giftKept = giftAt != null &&
        (ref.watch(welcomeGiftKeptProvider).valueOrNull ?? false);
    final DateTime now = AppClock.now();
    final DateTime? giftEnds = !giftKept &&
            ref.watch(welcomeGiftActiveProvider)
        ? ReferralRewards.welcomeGiftEnds(giftAt,
            firstEntry: ref.watch(firstEntryDateProvider), now: now)
        : null;

    return GlassCard(
      accent: c.brand,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          DsSectionHeader(
            title: l.inviteHeadline,
            maxLines: 2,
            icon: Icons.card_giftcard_rounded,
          ),
          const SizedBox(height: DsSpacing.sm),
          Text(l.inviteFirstFriend(l.sectionMonthlyComparison),
              style: t.bodyMedium?.copyWith(color: c.textMuted, height: 1.4)),
          Text(l.inviteBodyShort,
              style: t.bodyMedium?.copyWith(color: c.textMuted, height: 1.4)),
          // What sharing earns, in plain sight before the first reward: a
          // locked ladder alone gives no reason to share. Once one is earned
          // the ladder and the pick panel name them.
          if (journey.activated < 1 ||
              (journey.picked.isEmpty && journey.picksAvailable == 0)) ...<Widget>[
            const SizedBox(height: DsSpacing.md),
            _RewardChips(firstOpen: journey.activated >= 1),
          ],
          if (giftEnds != null) ...<Widget>[
            const SizedBox(height: DsSpacing.sm),
            Row(
              children: <Widget>[
                Icon(Icons.card_giftcard_rounded, size: 16, color: c.income),
                const SizedBox(width: DsSpacing.xs),
                Expanded(
                  child: Text(
                      l.inviteGiftUntil(MaterialLocalizations.of(context)
                          .formatMediumDate(giftEnds)),
                      style: t.labelMedium?.copyWith(
                          color: c.income, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(l.inviteGiftKeepHint,
                style: t.labelSmall?.copyWith(color: c.textMuted)),
          ],
          if (giftKept) ...<Widget>[
            const SizedBox(height: DsSpacing.sm),
            Row(
              children: <Widget>[
                Icon(Icons.card_giftcard_rounded, size: 16, color: c.income),
                const SizedBox(width: DsSpacing.xs),
                Expanded(
                  child: Text(l.inviteGiftKept,
                      style: t.labelMedium?.copyWith(
                          color: c.income, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ],
          const SizedBox(height: DsSpacing.lg),
          if (code == null)
            // Signed out: the link belongs to an account, so say so plainly
            // rather than showing a button that cannot work.
            Text(l.inviteNeedAccount,
                style: t.bodySmall?.copyWith(color: c.textMuted))
          else ...<Widget>[
            const RewardJourneySection(),
            const SizedBox(height: DsSpacing.lg),
            DsButton(
              label: l.shareTabInvite,
              icon: Icons.ios_share_rounded,
              expand: true,
              onPressed: () => ShareAppSheet.show(context),
            ),
            const SizedBox(height: DsSpacing.md),
            _LinkRow(code: code),
          ],
        ],
      ),
    );
  }
}

/// The journey itself, on its own: the ambassador badge (once earned), the
/// ladder of the three steps, the pick panel when a reward is waiting and the
/// progress to the next step. Shown on the Settings card and on the share
/// sheet, so the rewards are in front of the member where they share.
class RewardJourneySection extends ConsumerStatefulWidget {
  const RewardJourneySection({super.key, this.shareButton = true});

  /// Whether the ambassador badge carries a button that opens the share sheet
  /// (not wanted when this is already shown inside it).
  final bool shareButton;

  @override
  ConsumerState<RewardJourneySection> createState() =>
      _RewardJourneySectionState();
}

class _RewardJourneySectionState extends ConsumerState<RewardJourneySection> {
  bool _busy = false;

  Future<void> _pick(ReferralReward r) async {
    if (_busy) return;
    setState(() => _busy = true);
    final AppLocalizations l = AppLocalizations.of(context);
    final NavigatorState nav = Navigator.of(context);
    final bool ok = await chooseReward(ref, r);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      await showRewardCelebration(nav.context, rewardName(l, r));
    } else {
      // In-app notifications show above sheets and dialogs too.
      AppNotify.error(l.journeyPickFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final RewardJourney journey = ref.watch(rewardJourneyProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (journey.isAmbassador) ...<Widget>[
          _AmbassadorBadge(
              friends: journey.activated, showShare: widget.shareButton),
          const SizedBox(height: DsSpacing.lg),
        ],
        _Ladder(journey: journey),
        const SizedBox(height: DsSpacing.lg),
        if (journey.picksAvailable > 0) ...<Widget>[
          _PickPanel(journey: journey, busy: _busy, onPick: _pick),
          const SizedBox(height: DsSpacing.lg),
        ],
        if (journey.complete)
          Text(l.journeyAllDone,
              style: t.bodyMedium
                  ?.copyWith(color: c.income, fontWeight: FontWeight.w700))
        else
          _Progress(journey: journey),
      ],
    );
  }
}

/// The title at the end of the journey, with a button to share the card that
/// goes with it.
class _AmbassadorBadge extends StatelessWidget {
  const _AmbassadorBadge({required this.friends, this.showShare = true});
  final int friends;
  final bool showShare;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(DsSpacing.md),
      decoration: BoxDecoration(
        borderRadius: DsRadius.brMd,
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: <Color>[c.brand, Color.lerp(c.brand, Colors.black, 0.4)!],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(Icons.verified_rounded, color: Colors.white, size: 26),
              const SizedBox(width: DsSpacing.sm),
              Expanded(
                child: Text(l.ambassadorTitle,
                    style: t.titleMedium?.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: DsSpacing.xs),
          Text(l.ambassadorNote(friends),
              style: t.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.92), height: 1.35)),
          if (showShare) ...<Widget>[
            const SizedBox(height: DsSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: () =>
                    ShareAppSheet.show(context, tab: ShareTab.progress),
                icon: const Icon(Icons.ios_share_rounded, size: 18),
                label: Text(l.shareTabProgress),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The reward's name in the person's language.
String rewardName(AppLocalizations l, ReferralReward r) => switch (r) {
      ReferralReward.salarySplit => l.planFeatSalarySplit,
      ReferralReward.healthDetails => l.featHealthDetails,
      ReferralReward.higherLimits => l.rewardHigherLimits,
      ReferralReward.monthsCompare => l.sectionMonthlyComparison,
    };

IconData _rewardIcon(ReferralReward r) => switch (r) {
      ReferralReward.salarySplit => Icons.call_split_rounded,
      ReferralReward.healthDetails => Icons.monitor_heart_outlined,
      ReferralReward.higherLimits => Icons.trending_up_rounded,
      ReferralReward.monthsCompare => Icons.bar_chart_rounded,
    };

/// The four steps (1, 3, 6, 9 friends): a picked one shows its reward, one that
/// is earned waits to be picked, the rest are ahead.
class _Ladder extends StatelessWidget {
  const _Ladder({required this.journey});
  final RewardJourney journey;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final List<JourneyStep> steps = journey.steps;
    return LayoutBuilder(builder: (BuildContext context, BoxConstraints box) {
    // Four steps side by side, also on a narrow phone.
    final double stepWidth = math.min(
        84, (box.maxWidth - 6.0 * (steps.length - 1)) / steps.length);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (int i = 0; i < steps.length; i++) ...<Widget>[
          if (i > 0)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 21),
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    color: steps[i].state == JourneyStepState.locked
                        ? c.border
                        : c.brand,
                  ),
                ),
              ),
            ),
          SizedBox(
            width: stepWidth,
            child: Column(
              children: <Widget>[
                _StepDot(step: steps[i]),
                const SizedBox(height: DsSpacing.xs),
                Text(
                    steps[i].friends == 1
                        ? l.journeyStepOneFriend
                        : l.journeyStepFriends(steps[i].friends),
                    textAlign: TextAlign.center,
                    style: t.labelSmall?.copyWith(
                        color: steps[i].state == JourneyStepState.locked
                            ? c.textMuted
                            : c.textPrimary,
                        fontWeight: FontWeight.w700)),
                if (steps[i].reward case final ReferralReward r)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(rewardName(l, r),
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: t.labelSmall?.copyWith(color: c.income)),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
    });
  }
}

class _StepDot extends StatefulWidget {
  const _StepDot({required this.step});
  final JourneyStep step;

  @override
  State<_StepDot> createState() => _StepDotState();
}

class _StepDotState extends State<_StepDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100));

  /// The look this step had before, while it turns over to the new one
  /// (the first time a step is earned or its reward is picked).
  JourneyStepState? _from;

  @override
  void initState() {
    super.initState();
    _sync();
    _checkReveal();
  }

  @override
  void didUpdateWidget(_StepDot old) {
    super.didUpdateWidget(old);
    _sync();
    if (old.step.state != widget.step.state) _checkReveal();
  }

  String get _revealId =>
      'journey-${widget.step.friends}-${widget.step.state.name}';

  // Earned or picked for the first time on this device: turn the dot over
  // from its previous look.
  Future<void> _checkReveal() async {
    final JourneyStepState now = widget.step.state;
    if (now == JourneyStepState.locked) return;
    final String id = _revealId;
    if (await SeenReveals.seen(id) != false || !mounted) return;
    if (widget.step.state != now) return;
    await SeenReveals.mark(id);
    setState(() => _from = now == JourneyStepState.picked
        ? JourneyStepState.pickable
        : JourneyStepState.locked);
  }

  // A step waiting to be picked breathes gently; nothing moves when the
  // platform asks for less motion.
  void _sync() {
    final bool wait = widget.step.state == JourneyStepState.pickable;
    if (wait && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!wait && _pulse.isAnimating) {
      _pulse.stop();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final JourneyStepState? from = _from;
    if (from != null) {
      return DsFlip(
        key: ValueKey<String>('journey-flip-${widget.step.friends}'),
        front: _face(context, from),
        back: _face(context, widget.step.state),
        showBack: true,
        animateIn: true,
        onFlipped: () {
          if (mounted) setState(() => _from = null);
        },
      );
    }
    return _face(context, widget.step.state, live: true);
  }

  Widget _face(BuildContext context, JourneyStepState state,
      {bool live = false}) {
    final DsColors c = context.dsColors;
    final JourneyStep s = widget.step;
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    final (Color fill, Color ring, Widget icon) = switch (state) {
      JourneyStepState.picked => (
          c.income.withValues(alpha: 0.16),
          c.income,
          Icon(s.reward == null ? Icons.card_giftcard_rounded : _rewardIcon(s.reward!),
              size: 22, color: c.income),
        ),
      JourneyStepState.pickable => (
          c.brand.withValues(alpha: 0.18),
          c.brand,
          Icon(Icons.card_giftcard_rounded, size: 22, color: c.brand),
        ),
      JourneyStepState.locked => (
          Colors.transparent,
          c.border,
          Icon(Icons.lock_outline_rounded, size: 18, color: c.textFaint),
        ),
    };
    Widget dot = Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: Border.all(
            color: ring,
            width: state == JourneyStepState.locked ? 1.5 : 2),
      ),
      child: Center(child: icon),
    );
    if (state == JourneyStepState.picked) {
      dot = Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          dot,
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              decoration: BoxDecoration(
                  shape: BoxShape.circle, color: c.bgElevated),
              child: Icon(Icons.check_circle_rounded,
                  size: 16, color: c.income),
            ),
          ),
        ],
      );
    }
    if (live && state == JourneyStepState.pickable && !reduce) {
      return AnimatedBuilder(
        animation: _pulse,
        builder: (BuildContext context, Widget? child) => Transform.scale(
          scale: 1 + 0.08 * Curves.easeInOut.transform(_pulse.value),
          child: child,
        ),
        child: dot,
      );
    }
    return dot;
  }
}

/// "Pick your reward": one tap on the reward wanted.
class _PickPanel extends StatelessWidget {
  const _PickPanel(
      {required this.journey, required this.busy, required this.onPick});
  final RewardJourney journey;
  final bool busy;
  final ValueChanged<ReferralReward> onPick;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(DsSpacing.md),
      decoration: BoxDecoration(
        borderRadius: DsRadius.brMd,
        color: c.brand.withValues(alpha: 0.10),
        border: Border.all(color: c.brand.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.card_giftcard_rounded, color: c.brand, size: 20),
              const SizedBox(width: DsSpacing.sm),
              Expanded(
                child: Text(l.journeyPickTitle,
                    style:
                        t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(l.journeyPickHint,
              style: t.bodySmall?.copyWith(color: c.textMuted)),
          const SizedBox(height: DsSpacing.sm),
          for (final ReferralReward r in journey.remaining)
            Padding(
              padding: const EdgeInsets.only(top: DsSpacing.xs),
              child: InkWell(
                borderRadius: DsRadius.brMd,
                onTap: busy ? null : () => onPick(r),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: DsSpacing.md, vertical: DsSpacing.sm + 2),
                  decoration: BoxDecoration(
                    borderRadius: DsRadius.brMd,
                    color: c.surfaceMuted,
                    border: Border.all(color: c.border),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(_rewardIcon(r), size: 20, color: c.brand),
                      const SizedBox(width: DsSpacing.md),
                      Expanded(
                          child: Text(rewardName(l, r), style: t.bodyMedium)),
                      ForwardChevron(size: 20, color: c.textFaint),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A short, happy moment when a reward is picked: the gift pops in with the
/// name of what was unlocked.
Future<void> showRewardCelebration(BuildContext context, String name) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (BuildContext ctx, _, __) =>
        Center(child: _CelebrationCard(name: name)),
    transitionBuilder: (BuildContext ctx, Animation<double> a, _, Widget child) {
      final Animation<double> pop =
          CurvedAnimation(parent: a, curve: Curves.elasticOut);
      return FadeTransition(
        opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
        child: ScaleTransition(scale: pop, child: child),
      );
    },
  );
}

class _CelebrationCard extends StatelessWidget {
  const _CelebrationCard({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return Material(
      color: c.bgElevated,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: 320,
        padding: const EdgeInsets.all(DsSpacing.xl),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: c.brand.withValues(alpha: 0.6)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                    colors: <Color>[c.brand, c.income],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
              ),
              child: const Icon(Icons.celebration_rounded,
                  size: 38, color: Colors.white),
            ),
            const SizedBox(height: DsSpacing.lg),
            Text(l.inviteUnlocked,
                style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: DsSpacing.xs),
            Text(name,
                textAlign: TextAlign.center,
                style: t.bodyMedium?.copyWith(color: c.textMuted)),
            const SizedBox(height: DsSpacing.lg),
            DsButton(
              label: MaterialLocalizations.of(context).okButtonLabel,
              expand: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

/// The link, and the one button that matters on a phone: copy it.
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.code});
  final String code;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final String link = ReferralLink.invite(ShareQr.appUrl(), code);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l.inviteLink,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: c.textMuted)),
        const SizedBox(height: DsSpacing.xs),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
              horizontal: DsSpacing.md, vertical: DsSpacing.sm),
          decoration: BoxDecoration(
            color: c.brand.withValues(alpha: 0.08),
            borderRadius: DsRadius.brMd,
          ),
          // The link is Latin text; in an Arabic layout it must still read
          // left to right, or the code comes out backwards.
          child: Text(
            link,
            textDirection: TextDirection.ltr,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        const SizedBox(height: DsSpacing.sm),
        DsButton(
          label: l.shareCopyLink,
          icon: Icons.copy_rounded,
          variant: DsButtonVariant.secondary,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: link));
            if (!context.mounted) return;
            AppNotify.success(l.inviteCopied);
          },
        ),
      ],
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.journey});
  final RewardJourney journey;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          journey.friendsToNext > 0
              ? l.inviteLeft(journey.friendsToNext)
              : l.inviteProgressLine(journey.activated, journey.nextMilestone),
          style: Theme.of(context)
              .textTheme
              .labelMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: DsSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: journey.fractionToNext),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (BuildContext context, double v, _) =>
                LinearProgressIndicator(
              value: v,
              minHeight: 8,
              backgroundColor: c.brand.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation<Color>(c.brand),
            ),
          ),
        ),
      ],
    );
  }
}

/// The three rewards, visible before any is earned: what the ladder opens.
class _RewardChips extends StatelessWidget {
  const _RewardChips({required this.firstOpen});

  /// The first friend already joined: the comparison is open, not ahead.
  final bool firstOpen;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l.inviteRewards,
            style: t.labelMedium?.copyWith(
                color: c.textMuted, fontWeight: FontWeight.w700)),
        const SizedBox(height: DsSpacing.xs),
        Wrap(
          spacing: DsSpacing.sm,
          runSpacing: DsSpacing.sm,
          children: <Widget>[
            for (final ReferralReward r in <ReferralReward>[
              if (!firstOpen) ReferralReward.monthsCompare,
              ...ReferralRewards.picks,
            ])
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: DsSpacing.md, vertical: DsSpacing.sm),
                decoration: BoxDecoration(
                  borderRadius: DsRadius.brMd,
                  color: c.brand.withValues(alpha: 0.08),
                  border: Border.all(color: c.brand.withValues(alpha: 0.35)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(_rewardIcon(r), size: 18, color: c.brand),
                    const SizedBox(width: DsSpacing.xs),
                    Flexible(
                      child: Text(
                          r == ReferralReward.higherLimits
                              ? l.rewardHigherLimitsShort
                              : rewardName(l, r),
                          style: t.labelMedium?.copyWith(
                              color: c.textPrimary,
                              fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

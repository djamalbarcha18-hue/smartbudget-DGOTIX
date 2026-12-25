import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/features/billing/application/entitlement_controller.dart';
import 'package:smartbudget/features/billing/data/trial_service.dart';
import 'package:smartbudget/features/billing/domain/entitlement.dart';
import 'package:smartbudget/features/billing/domain/plan.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The free 14-day PRO trial, offered where a FREE account first reaches for
/// a PRO feature (DGOTIX AI): one question, then the trial starts on the
/// server (which alone decides: once per account, never for one that pays).
abstract final class ProTrialOffer {
  /// Whether this account can still start its trial, as far as the app
  /// knows: signed in, FREE, no trial running and none had before. The
  /// server checks again when it starts.
  static bool available(WidgetRef ref) {
    final Entitlement? e = ref.read(remoteEntitlementProvider).valueOrNull;
    if (e == null) return false;
    if (e.trialActiveAt(AppClock.now())) return false;
    return e.plan == Plan.free && !e.trialUsed;
  }

  /// Offers the trial in a dialog. True once it has started (the caller may
  /// then go on with what the user asked for); false when the user said no,
  /// the account can't have it, or it failed (the user is told why).
  static Future<bool> ask(BuildContext context, WidgetRef ref) async {
    if (!available(ref)) return false;
    final AppLocalizations l = AppLocalizations.of(context);
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        icon: Icon(Icons.redeem_outlined,
            color: Theme.of(ctx).colorScheme.primary),
        title: Text(l.trialTitle(kProTrialDays)),
        content: Text(
            '${l.aiTrialOfferBody} ${l.trialLimits(kProTrialAi, kProTrialScans)} ${l.trialBody}'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l.trialStart),
          ),
        ],
      ),
    );
    if (yes != true || !context.mounted) return false;
    return start(context, ref);
  }

  /// Starts the trial and tells the user how it went. True once it runs.
  static Future<bool> start(BuildContext context, WidgetRef ref) async {
    final AppLocalizations l = AppLocalizations.of(context);
    final TrialStart r = await ref.read(trialServiceProvider).start();
    ref.invalidate(remoteEntitlementProvider);
    switch (r.error) {
      case null:
        AppNotify.success(
            l.trialActive(ltr(isoDate(r.endsAt!.toLocal()))));
        return true;
      case TrialError.used || TrialError.paid:
        AppNotify.info(l.trialUsed);
      case TrialError.emailNotConfirmed:
        AppNotify.warning(l.trialConfirmEmail);
      case TrialError.network:
        AppNotify.error(l.trialFailed);
    }
    return false;
  }
}

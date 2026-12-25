import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// "Rate SmartBudget on Google Play": opens the app's page in the store, where
/// the stars are. Everyone gets the same button: no question first about
/// whether they like the app, and nothing in return for a review (Google
/// Play's rules on ratings).
class RateAppTile extends StatelessWidget {
  const RateAppTile({super.key, this.open = _openStore});

  /// Only in the Android app from Google Play: the website has no store page.
  static bool get available =>
      AppEnv.storeBuild &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  final Future<bool> Function(Uri url) open;

  static Future<bool> _openStore(Uri url) =>
      launchUrl(url, mode: LaunchMode.externalApplication);

  Future<void> _rate(AppLocalizations l) async {
    bool ok = false;
    try {
      ok = await open(Uri.parse(AppConfig.playStoreUrl));
    } catch (_) {
      // Said below.
    }
    if (!ok) AppNotify.error(l.authErrUnknown);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return ListTile(
      key: const ValueKey<String>('settings-rate'),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: DsSpacing.lg, vertical: 4),
      leading: Icon(Icons.star_outline_rounded, color: c.textMuted),
      title: Text(l.rateAppTitle,
          style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
      subtitle: Text(l.rateAppSub,
          style: t.bodySmall?.copyWith(color: c.textMuted)),
      onTap: () => _rate(l),
    );
  }
}

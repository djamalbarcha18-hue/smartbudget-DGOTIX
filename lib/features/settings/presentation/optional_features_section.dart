import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/core/settings/islamic_features.dart';
import 'package:smartbudget/core/settings/optional_features.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Settings → Features: the optional features, each with its switch. A
/// feature turned off leaves the menu, search, Home and the bell; its data
/// is kept.
class OptionalFeaturesSection extends StatelessWidget {
  const OptionalFeaturesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        OptionalFeatures.enabled,
        IslamicFeatures.enabled,
      ]),
      builder: (BuildContext context, Widget? _) {
        Widget sw(OptionalFeature f, String label) => SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: OptionalFeatures.isOn(f),
              onChanged: (bool v) {
                HapticFeedback.selectionClick();
                OptionalFeatures.set(f, v);
              },
              title: Text(label, style: t.titleSmall),
            );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(l.settingsFeaturesHint,
                style: t.bodySmall?.copyWith(color: c.textMuted)),
            sw(OptionalFeature.metals, l.navMetals),
            if (AppEnv.crypto) sw(OptionalFeature.crypto, l.navCrypto),
            sw(OptionalFeature.giving,
                IslamicFeatures.enabled.value ? l.navSadaqah : l.navGiving),
            sw(OptionalFeature.seasons, l.navSeasons),
            sw(OptionalFeature.daret, l.navDaret),
            sw(OptionalFeature.weeklyDigest, l.featWeeklyDigest),
          ],
        );
      },
    );
  }
}

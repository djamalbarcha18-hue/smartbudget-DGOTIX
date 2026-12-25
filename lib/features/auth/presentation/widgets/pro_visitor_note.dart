import 'package:flutter/material.dart';

import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// On the website's sign-in and sign-up pages, for someone who came for Pro
/// (dgotix.com/pro): Pro belongs to the account that buys it, so it must be
/// the one used in the phone app.
class ProVisitorNote extends StatelessWidget {
  const ProVisitorNote({super.key});

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: DsSpacing.lg),
      child: Container(
        padding: const EdgeInsets.all(DsSpacing.md),
        decoration: BoxDecoration(
          borderRadius: DsRadius.brMd,
          color: c.brand.withValues(alpha: 0.10),
          border: Border.all(color: c.brand.withValues(alpha: 0.6)),
        ),
        child: Row(
          children: <Widget>[
            Icon(Icons.workspace_premium_outlined, color: c.brand),
            const SizedBox(width: DsSpacing.md),
            Expanded(
              child: Text(AppLocalizations.of(context).authProSameEmail,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/core/errors/error_reporter.dart';
import 'package:smartbudget/core/stats/app_stats.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/backup/application/backup_export.dart';
import 'package:smartbudget/features/privacy/application/data_wipe.dart';
import 'package:smartbudget/features/privacy/application/privacy_controller.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Settings → Privacy: the same switch as the eye on KPI cards, plus hiding
/// figures while a transaction is being added, and the anonymous trip count.
class PrivacySection extends ConsumerWidget {
  const PrivacySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final TextTheme t = Theme.of(context).textTheme;
    final PrivacyState s = ref.watch(privacyProvider);
    final PrivacyController ctrl = ref.read(privacyProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(l.privacyHideAll, style: t.titleSmall),
          value: s.hidden,
          onChanged: ctrl.setHidden,
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(l.privacyHideWhileEntering, style: t.titleSmall),
          value: s.hideWhileEntering,
          onChanged: ctrl.setHideWhileEntering,
        ),
        if (AppEnv.errorReports && AppEnv.hasSupabase)
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(l.errorReportsTitle, style: t.titleSmall),
            subtitle: Text(l.errorReportsHint, style: t.bodySmall),
            value: ref.watch(errorReportsOnProvider),
            onChanged: ref.read(errorReportsOnProvider.notifier).set,
          ),
        if (AppEnv.anonStats && AppEnv.hasSupabase && AppEnv.smartTrip)
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(l.anonStatsTrips, style: t.titleSmall),
            subtitle: Text(l.anonStatsTripsHint, style: t.bodySmall),
            value: ref.watch(appStatsOnProvider),
            onChanged: ref.read(appStatsOnProvider.notifier).set,
          ),
        const SizedBox(height: DsSpacing.sm),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const ValueKey<String>('wipe-data'),
            style: TextButton.styleFrom(foregroundColor: context.dsColors.expense),
            onPressed: () => _wipe(context, ref),
            icon: const Icon(Icons.delete_sweep_outlined, size: 20),
            label: Text(l.wipeTitle),
          ),
        ),
      ],
    );
  }

  Future<void> _wipe(BuildContext context, WidgetRef ref) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (_) => const _WipeDialog(),
    );
    if (ok != true || !context.mounted) return;
    final AppLocalizations l = AppLocalizations.of(context);
    try {
      await ref.read(dataWipeProvider).eraseFinancialData();
      AppNotify.success(l.wipeDone);
    } catch (_) {
      AppNotify.error(l.wipeFailed);
    }
  }
}

/// What goes and what stays, a backup first, and the word typed to confirm.
class _WipeDialog extends ConsumerStatefulWidget {
  const _WipeDialog();

  @override
  ConsumerState<_WipeDialog> createState() => _WipeDialogState();
}

class _WipeDialogState extends ConsumerState<_WipeDialog> {
  final TextEditingController _word = TextEditingController();

  /// The copy saved from this dialog: null = not yet, true = saved,
  /// false = it failed.
  bool? _saved;
  bool _saving = false;

  Future<void> _saveCopy() async {
    setState(() => _saving = true);
    bool ok;
    try {
      await exportFullBackup(ref);
      ok = true;
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saved = ok;
    });
  }

  @override
  void dispose() {
    _word.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final String word = l.lockEraseWord;
    final bool confirmed =
        _word.text.trim().toUpperCase() == word.toUpperCase();

    return AlertDialog(
      backgroundColor: c.bgElevated,
      title: Text(l.wipeTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(l.wipeBody, style: t.bodyMedium?.copyWith(height: 1.5)),
              const SizedBox(height: DsSpacing.sm),
              Text(l.wipeKeeps,
                  style: t.bodySmall?.copyWith(color: c.textMuted, height: 1.5)),
              const SizedBox(height: DsSpacing.sm),
              Text(l.wipeSnapshots,
                  style: t.bodySmall?.copyWith(color: c.textMuted, height: 1.5)),
              const SizedBox(height: DsSpacing.md),
              OutlinedButton.icon(
                key: const ValueKey<String>('wipe-save-copy'),
                onPressed: _saving ? null : _saveCopy,
                icon: Icon(
                    _saved == true
                        ? Icons.check_circle_outline_rounded
                        : Icons.download_rounded,
                    size: 18),
                label: Text(l.backupNow),
              ),
              if (_saved != null) ...<Widget>[
                const SizedBox(height: DsSpacing.xs),
                Text(_saved! ? l.backupDone : l.backupFailed,
                    style: t.bodySmall?.copyWith(
                        color: _saved! ? c.textMuted : c.expense)),
              ],
              const SizedBox(height: DsSpacing.lg),
              Text(l.lockEraseTypeHint(word),
                  style: t.labelMedium?.copyWith(color: c.textMuted)),
              const SizedBox(height: DsSpacing.xs),
              TextField(
                controller: _word,
                autocorrect: false,
                enableSuggestions: false,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(hintText: word),
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const ValueKey<String>('wipe-confirm'),
          style: FilledButton.styleFrom(
              backgroundColor: c.expense, foregroundColor: Colors.white),
          onPressed: confirmed ? () => Navigator.of(context).pop(true) : null,
          child: Text(l.lockEraseNow),
        ),
      ],
    );
  }
}

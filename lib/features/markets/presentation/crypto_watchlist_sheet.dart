import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/markets/application/crypto_watchlist.dart';
import 'package:smartbudget/features/markets/domain/market_config.dart';
import 'package:smartbudget/features/markets/presentation/crypto_icon.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Picks the coins shown in Markets › Crypto (saved on this device).
class CryptoWatchlistSheet extends ConsumerWidget {
  const CryptoWatchlistSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final List<String> watch = ref.watch(cryptoWatchlistProvider);

    return Container(
      constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85),
      decoration: BoxDecoration(
        color: c.bgElevated,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: c.border),
      ),
      padding: const EdgeInsets.fromLTRB(
          DsSpacing.xl, DsSpacing.lg, DsSpacing.xl, DsSpacing.md),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(child: Text(l.cryptoWatchEdit, style: t.titleLarge)),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: c.textMuted),
                ),
              ],
            ),
            Text(l.cryptoWatchHint,
                style: t.bodyMedium?.copyWith(color: c.textMuted)),
            const SizedBox(height: DsSpacing.md),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: <Widget>[
                  for (final CryptoAsset a in MarketConfig.crypto)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: watch.contains(a.symbol),
                      activeColor: c.brand,
                      // The last coin can't be hidden: the list never empties.
                      onChanged: watch.length == 1 && watch.contains(a.symbol)
                          ? null
                          : (_) => ref
                              .read(cryptoWatchlistProvider.notifier)
                              .toggle(a.symbol),
                      secondary: CryptoIcon(a.symbol, size: 32),
                      title: Text(a.symbol, style: t.titleSmall),
                      subtitle: Text(a.name,
                          style: t.labelSmall?.copyWith(color: c.textFaint)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

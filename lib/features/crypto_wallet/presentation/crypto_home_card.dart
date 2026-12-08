import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/design_system/components/forward_chevron.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/components/money_privacy.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/crypto_wallet/application/crypto_wallet_controller.dart';
import 'package:smartbudget/features/crypto_wallet/domain/crypto_holding.dart';
import 'package:smartbudget/features/markets/presentation/crypto_icon.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// On the home page, only for someone who holds coins: what they are all
/// worth today and how that moved since bought. A tap opens the wallet.
class CryptoHomeCard extends ConsumerWidget {
  const CryptoHomeCard({super.key, this.bottomGap = DsSpacing.gridGap});

  final double bottomGap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<CryptoHolding> holdings =
        ref.watch(cryptoHoldingsProvider).valueOrNull ??
            const <CryptoHolding>[];
    if (holdings.isEmpty) return const SizedBox.shrink();

    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final CryptoSummary s = ref.watch(cryptoSummaryProvider);
    final bool masked = MoneyPrivacy.maybeOf(context)?.masked ?? false;
    final double? gain = s.gainRatio;
    final List<String> coins = <String>[
      for (final CryptoHolding h in holdings) h.symbol,
    ].toSet().take(3).toList();

    return Padding(
      padding: EdgeInsets.only(bottom: bottomGap),
      child: GlassCard(
        onTap: () => context.go('/crypto'),
        child: Row(
          children: <Widget>[
            SizedBox(
              width: 24.0 + 18 * coins.length,
              height: 36,
              child: Stack(
                children: <Widget>[
                  for (int i = 0; i < coins.length; i++)
                    PositionedDirectional(
                      start: 18.0 * i,
                      top: 0,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: c.surface, width: 2),
                        ),
                        child: CryptoIcon(coins[i], size: 32),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: DsSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l.cryptoTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall?.copyWith(
                          color: c.textMuted, fontWeight: FontWeight.w700)),
                  Text(
                    masked
                        ? MoneyPrivacy.mask
                        : s.total.minorUnits == 0
                            ? '—'
                            : MoneyFormatter.format(s.total),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.titleLarge?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  if (s.unpriced.isNotEmpty && s.total.minorUnits > 0)
                    Text(l.cryptoUnpriced(s.unpriced.join(', ')),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.labelSmall?.copyWith(color: c.warning)),
                  if (gain != null && !masked)
                    Text(
                      l.metalsSinceBought(
                          '\u2066${gain >= 0 ? '+' : ''}${(gain * 100).toStringAsFixed(1)}%\u2069'),
                      style: t.labelMedium?.copyWith(
                          color: gain >= 0 ? c.income : c.expense,
                          fontWeight: FontWeight.w700),
                    ),
                ],
              ),
            ),
            ForwardChevron(color: c.textFaint),
          ],
        ),
      ),
    );
  }
}

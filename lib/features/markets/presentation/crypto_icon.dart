import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:smartbudget/design_system/tokens/ds_colors.dart';

/// A crypto asset's round coloured logo (bundled SVG, no network).
///
/// Coins without a bundled logo fall back to a neutral circle with the
/// symbol's first letter, so adding a coin to MarketConfig never breaks.
class CryptoIcon extends StatelessWidget {
  const CryptoIcon(this.symbol, {super.key, this.size = 24});

  final String symbol;
  final double size;

  /// Symbols that have a logo in assets/crypto/ (lower-case file names).
  static const Set<String> _bundled = <String>{
    'BTC',
    'ETH',
    'USDT',
    'USDC',
    'BNB',
    'SOL',
    'TON',
    'XRP',
    'TRX',
    'DOGE',
  };

  static bool hasLogo(String symbol) =>
      _bundled.contains(symbol.toUpperCase());

  @override
  Widget build(BuildContext context) {
    final String s = symbol.toUpperCase();
    if (_bundled.contains(s)) {
      return SvgPicture.asset(
        'assets/crypto/${s.toLowerCase()}.svg',
        width: size,
        height: size,
        semanticsLabel: s,
      );
    }
    final DsColors c = context.dsColors;
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: c.surfaceMuted,
      child: Text(
        s.isEmpty ? '?' : s.substring(0, 1),
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: c.brand),
      ),
    );
  }
}

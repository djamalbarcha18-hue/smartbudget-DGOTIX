import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:smartbudget/design_system/tokens/ds_colors.dart';

/// Price screens show only when a price was last updated, never where it
/// came from — except for the few data providers whose free terms require
/// a credit next to their data. Those get one small, faint, linked line in
/// the wording they ask for; no logo, no raw host name.
///
/// Verified Dec 2026:
/// - ExchangeRate-API, keyless "Open Access" endpoint (open.er-api.com):
///   attribution required on pages using the rates, "Rates By Exchange Rate
///   API" linked to exchangerate-api.com; may be discreet.
/// - CoinGecko, keyless / Demo API: attribution required near the data,
///   e.g. "Data provided by CoinGecko" linked to coingecko.com.
/// - gold-api.com, DolarApi (MIT), our own backend and user-entered prices:
///   no attribution required, so nothing is shown.
///
/// A credit disappears once its provider is served through a plan that
/// doesn't require one; until then it must stay.
enum MarketCredit {
  exchangeRateApi('Rates By Exchange Rate API', 'https://www.exchangerate-api.com'),
  coinGecko('Data provided by CoinGecko', 'https://www.coingecko.com');

  const MarketCredit(this.text, this.url);

  /// Required wording (kept in English: it is a credit, not UI copy).
  final String text;
  final String url;

  /// The credit a price [source] needs, or null when it needs none.
  static MarketCredit? forSource(String? source) {
    if (source == null) return null;
    final String s = source.toLowerCase();
    if (s.contains('er-api.com') || s.contains('exchangerate-api')) {
      return MarketCredit.exchangeRateApi;
    }
    if (s.contains('coingecko')) return MarketCredit.coinGecko;
    return null;
  }
}

/// The small linked credit line for [credit].
class MarketAttribution extends StatelessWidget {
  const MarketAttribution(this.credit, {super.key});

  final MarketCredit credit;

  /// The credit [source] needs, or nothing.
  static Widget forSource(String? source) {
    final MarketCredit? c = MarketCredit.forSource(source);
    return c == null ? const SizedBox.shrink() : MarketAttribution(c);
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Semantics(
        link: true,
        child: InkWell(
          onTap: () => launchUrl(Uri.parse(credit.url),
              mode: LaunchMode.externalApplication),
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text(
              credit.text,
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.dsColors.textFaint,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

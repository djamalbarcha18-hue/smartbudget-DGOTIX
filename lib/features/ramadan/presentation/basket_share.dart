import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/ramadan/domain/basket_link.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_basket.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_art.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_text.dart';
import 'package:smartbudget/features/share/data/native_share.dart';
import 'package:smartbudget/features/share/domain/share_qr.dart';
import 'package:smartbudget/features/trips/data/trip_image_share.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// "2", "1.5": a quantity without needless zeros.
String quantityText(double q) =>
    q == q.roundToDouble() ? q.toStringAsFixed(0) : '$q';

/// The list as plain text: what is left to buy, prices only when asked for.
String basketAsText(RamadanText r, RamadanBasket basket, String currency,
    {required bool prices, String? title}) {
  final List<BasketItem> items = basket.toBuy;
  String money(int m) =>
      MoneyFormatter.format(Money(m, currency), trimWholeDecimals: true);
  final ({int minor, int priced}) total = RamadanBasket.total(items);
  final StringBuffer out = StringBuffer('${title ?? r.basketTitle(basket.region)}\n');
  for (final BasketGroup g in BasketGroup.values) {
    final List<BasketItem> of = <BasketItem>[
      for (final BasketItem i in items)
        if (i.group == g) i,
    ];
    if (of.isEmpty) continue;
    out.write('\n${r.group(g)}\n');
    for (final BasketItem i in of) {
      out.write('- ${r.item(i)}');
      if (i.quantity != 1) out.write(' × ${quantityText(i.quantity)}');
      final int? t = i.totalMinor;
      if (prices && t != null) out.write(': ${money(t)}');
      out.write('\n');
    }
  }
  if (prices && total.priced > 0) {
    out.write(
        '\n${r.sumOf(total.priced, items.length)}: ${money(total.minor)}\n');
  }
  out.write('\n${AppConfig.appName} · ${r.makeYours}\n${AppConfig.appShareUrl}');
  return out.toString();
}

/// The list as a picture for the family: zellij and a lantern, the items,
/// and a small fixed SmartBudget footer with its QR code. It carries nothing
/// from the account: no name, no budget.
class BasketShareCard extends StatelessWidget {
  const BasketShareCard({
    super.key,
    required this.basket,
    required this.currency,
    required this.prices,
    this.title,
  });
  final RamadanBasket basket;
  final String currency;
  final bool prices;

  /// Null: the basket's own name.
  final String? title;

  /// Drawn at this width and exported three times larger (1080 px). A long
  /// list makes a taller picture, never smaller letters.
  static const double width = 360;

  @override
  Widget build(BuildContext context) {
    final RamadanText r = RamadanText(appLangOf(context));
    const Color ink = Color(0xFF412402);
    const Color soft = Color(0xFF854F0B);
    final TextStyle base = (Theme.of(context).textTheme.bodyMedium ??
            const TextStyle())
        .copyWith(color: ink, fontSize: 15, height: 1.4);
    final List<BasketItem> items = basket.toBuy;
    final ({int minor, int priced}) total = RamadanBasket.total(items);
    final bool money = prices && total.priced > 0;
    String amount(int m) => ltr(MoneyFormatter.format(Money(m, currency),
        trimWholeDecimals: true));

    return MediaQuery.withNoTextScaling(
      child: SizedBox(
        width: width,
        child: ColoredBox(
          color: RamadanColors.cream,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ZellijPanel(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 16),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(title ?? r.basketTitle(basket.region),
                            style: base.copyWith(
                                color: RamadanColors.cream,
                                fontSize: 24,
                                fontWeight: FontWeight.w700)),
                      ),
                      const Lantern(state: LanternState.lit, height: 76),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final BasketGroup g in BasketGroup.values)
                      if (items.any((BasketItem i) => i.group == g)) ...<Widget>[
                        Padding(
                          padding: const EdgeInsets.only(top: 6, bottom: 4),
                          child: Text(r.group(g),
                              style: base.copyWith(
                                  color: soft,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                        ),
                        for (final BasketItem i in items)
                          if (i.group == g)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                        i.quantity == 1
                                            ? r.item(i)
                                            : '${r.item(i)} × ${quantityText(i.quantity)}',
                                        style: base),
                                  ),
                                  if (money && i.totalMinor != null)
                                    Text(amount(i.totalMinor!), style: base),
                                ],
                              ),
                            ),
                      ],
                    if (money) ...<Widget>[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Divider(height: 1, color: RamadanColors.glow),
                      ),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(r.sumOf(total.priced, items.length),
                                style: base.copyWith(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700)),
                          ),
                          Text(amount(total.minor),
                              style: base.copyWith(
                                  fontSize: 17, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1, color: RamadanColors.gold),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Row(
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(9),
                      child: Image.asset('assets/brand/app-icon.png',
                          width: 38, height: 38),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(AppConfig.appName,
                              style: base.copyWith(
                                  color: RamadanColors.nightSoft,
                                  fontWeight: FontWeight.w700)),
                          Text(r.makeYours,
                              style: base.copyWith(color: soft, fontSize: 12)),
                          Text('dgotix.com',
                              style: base.copyWith(color: soft, fontSize: 12)),
                        ],
                      ),
                    ),
                    SvgPicture.string(
                      ShareQr.svg(AppConfig.appShareUrl, size: 256),
                      width: 92,
                      height: 92,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The link message: the list's name, what to do, and the link.
String basketAsLink(AppLang lang, RamadanBasket basket, String currency,
    {required bool prices, String? title}) {
  final RamadanText r = RamadanText(lang);
  final String name = title ?? r.basketTitle(basket.region);
  final Money unit = Money(0, currency);
  return '$name\n${r.openAndTick}:\n${BasketLink.of(
    basket,
    lang: lang.code,
    title: name,
    symbol: prices && RamadanBasket.total(basket.toBuy).priced > 0
        ? unit.currency.symbol
        : null,
    minorPerUnit: unit.currency.minorPerUnit,
  )}';
}

/// The preview before sending: with or without prices, as a picture or text.
class BasketShareSheet extends StatefulWidget {
  const BasketShareSheet(
      {super.key,
      required this.basket,
      required this.currency,
      this.title,
      this.list = true});

  /// Whether it can go as a list to tick.
  final bool list;
  final RamadanBasket basket;
  final String currency;
  final String? title;

  static Future<void> show(
          BuildContext context, RamadanBasket basket, String currency,
          {String? title, bool list = true}) =>
      showModalBottomSheet<void>(
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: context.dsColors.surface,
        builder: (_) => FractionallySizedBox(
          heightFactor: 0.92,
          child: BasketShareSheet(
              basket: basket, currency: currency, title: title, list: list),
        ),
      );

  @override
  State<BasketShareSheet> createState() => _BasketShareSheetState();
}

class _BasketShareSheetState extends State<BasketShareSheet> {
  final GlobalKey _card = GlobalKey();
  bool _prices = true;
  bool _busy = false;

  @override
  void dispose() {
    // The picture has been read by the receiving app by now.
    cleanUpTripImages();
    super.dispose();
  }

  Future<Uint8List?> _capture() async {
    try {
      final RenderRepaintBoundary b =
          _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await b.toImage(pixelRatio: 3);
      final ByteData? data =
          await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<void> _sendImage(RamadanText r) async {
    setState(() => _busy = true);
    final Uint8List? png = await _capture();
    final TripShareOutcome out = png == null
        ? TripShareOutcome.failed
        : await shareTripImage(png,
            // A link to tap: a phone can't scan a code on its own screen.
            text: '${widget.title ?? r.basketTitle(widget.basket.region)}\n'
                '${AppConfig.appName} · ${r.makeYours}\n'
                '${AppConfig.appShareUrl}',
            filename: 'smartbudget-ramadan.png');
    if (out == TripShareOutcome.failed) AppNotify.error(r.shareFailed);
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _sendText(RamadanText r) async {
    setState(() => _busy = true);
    final NativeShareResult out = await shareNatively(
        text: basketAsText(r, widget.basket, widget.currency,
            prices: _prices, title: widget.title));
    if (out == NativeShareResult.unsupported) AppNotify.error(r.shareFailed);
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _sendList() async {
    final AppLang lang = appLangOf(context);
    final String copied = AppLocalizations.of(context).shareTextCopied;
    setState(() => _busy = true);
    final String text = basketAsLink(lang, widget.basket, widget.currency,
        prices: _prices, title: widget.title);
    final NativeShareResult out = await shareNatively(text: text);
    if (out == NativeShareResult.unsupported) {
      // A computer with no share sheet: ready to paste.
      try {
        await Clipboard.setData(ClipboardData(text: text));
        AppNotify.success(copied);
      } catch (_) {
        AppNotify.error(RamadanText(lang).shareFailed);
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final RamadanText r = RamadanText(appLangOf(context));
    final TextTheme t = Theme.of(context).textTheme;
    final DsColors c = context.dsColors;
    final bool priced = RamadanBasket.total(widget.basket.toBuy).priced > 0;
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
                DsSpacing.lg, DsSpacing.sm, DsSpacing.xs, 0),
            child: Row(
              children: <Widget>[
                Expanded(child: Text(r.send, style: t.titleMedium)),
                IconButton(
                  tooltip:
                      MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: Icon(Icons.close_rounded, color: c.textMuted),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(DsSpacing.lg),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: RepaintBoundary(
                    key: _card,
                    child: BasketShareCard(
                      basket: widget.basket,
                      currency: widget.currency,
                      prices: _prices,
                      title: widget.title,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (priced)
            SwitchListTile(
              title: Text(r.showPrices),
              value: _prices,
              onChanged: (bool v) => setState(() => _prices = v),
            ),
          if (widget.list)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  DsSpacing.lg, DsSpacing.xs, DsSpacing.lg, DsSpacing.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  DsButton(
                    label: r.sendList,
                    icon: Icons.checklist_rounded,
                    expand: true,
                    onPressed: _busy ? null : _sendList,
                  ),
                  const SizedBox(height: DsSpacing.xs),
                  Text(r.sendListHint,
                      style: t.bodySmall?.copyWith(color: c.textMuted)),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
                DsSpacing.lg, DsSpacing.xs, DsSpacing.lg, DsSpacing.lg),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: DsButton(
                    label: r.sendImage,
                    icon: Icons.image_outlined,
                    variant: widget.list
                        ? DsButtonVariant.secondary
                        : DsButtonVariant.primary,
                    onPressed: _busy ? null : () => _sendImage(r),
                  ),
                ),
                const SizedBox(width: DsSpacing.sm),
                Expanded(
                  child: DsButton(
                    label: r.sendText,
                    icon: Icons.notes_rounded,
                    variant: DsButtonVariant.secondary,
                    onPressed: _busy ? null : () => _sendText(r),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

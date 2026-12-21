import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_art.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_text.dart';
import 'package:smartbudget/features/share/domain/share_qr.dart';
import 'package:smartbudget/features/trips/data/trip_image_share.dart';

enum Greeting {
  /// As Ramadan comes, with a short invitation to plan it.
  ramadan,

  /// The three days of Eid: a greeting and nothing else.
  eid,
}

/// A ready greeting, the same for everyone: no name, no e-mail, no figure
/// from the account. The app's name is small, at the bottom.
class GreetingCard extends StatelessWidget {
  const GreetingCard({super.key, required this.greeting});
  final Greeting greeting;

  /// Exported three times larger: 1080 x 1920, a story.
  static const Size size = Size(360, 640);

  @override
  Widget build(BuildContext context) {
    final RamadanText r = RamadanText(appLangOf(context));
    final TextStyle base =
        (Theme.of(context).textTheme.bodyMedium ?? const TextStyle())
            .copyWith(color: RamadanColors.cream, height: 1.4);
    final bool eid = greeting == Greeting.eid;
    return MediaQuery.withNoTextScaling(
      child: Container(
        width: size.width,
        height: size.height,
        // The light stops at the card's edge.
        clipBehavior: Clip.hardEdge,
        decoration: const BoxDecoration(color: RamadanColors.night),
        child: ZellijPanel(
          tile: 60,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
            child: Column(
              children: <Widget>[
                // The code is the light of the lantern: it opens the app's
                // site from another phone, or from paper.
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (eid)
                      const Lantern(state: LanternState.lit, height: 86),
                    PaneLantern(
                      height: eid ? 280 : 310,
                      child: SvgPicture.string(
                          ShareQr.svg(AppConfig.appShareUrl, size: 256)),
                    ),
                    if (eid)
                      const Lantern(state: LanternState.lit, height: 86),
                  ],
                ),
                const Spacer(),
                // A plain field: the pattern never runs under the words.
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  decoration: const BoxDecoration(
                      color: RamadanColors.night, borderRadius: DsRadius.brXl),
                  child: Column(
                    children: <Widget>[
                      FittedBox(
                        child: Text(eid ? r.eidGreeting : r.ramadanGreeting,
                            style: base.copyWith(
                                fontSize: 42, fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(height: 10),
                      Text(eid ? r.eidWish : r.ramadanWish,
                          textAlign: TextAlign.center,
                          style: base.copyWith(
                              color: RamadanColors.gold, fontSize: 18)),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: const BoxDecoration(
                      color: RamadanColors.night, borderRadius: DsRadius.brMd),
                  child: Column(
                    children: <Widget>[
                      if (!eid)
                        Text(r.ramadanInvite,
                            textAlign: TextAlign.center,
                            style: base.copyWith(
                                fontSize: 15, fontWeight: FontWeight.w600)),
                      // The invitation already names the app.
                      Text(
                          eid
                              ? '${AppConfig.appName} · dgotix.com'
                              : 'dgotix.com',
                          textDirection: TextDirection.ltr,
                          style: base.copyWith(
                              color: RamadanColors.sky, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The words sent with the picture: a link only with the Ramadan invitation.
String greetingMessage(RamadanText r, Greeting g) => switch (g) {
      Greeting.eid => '${r.eidGreeting}\n${r.eidWish}',
      Greeting.ramadan => '${r.ramadanGreeting}\n${r.ramadanWish}\n\n'
          '${r.ramadanInvite}\n${AppConfig.appShareUrl}',
    };

class GreetingSheet extends StatefulWidget {
  const GreetingSheet({super.key, required this.greeting});
  final Greeting greeting;

  static Future<void> show(BuildContext context, Greeting greeting) =>
      showModalBottomSheet<void>(
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        backgroundColor: context.dsColors.surface,
        builder: (_) => FractionallySizedBox(
            heightFactor: 0.92, child: GreetingSheet(greeting: greeting)),
      );

  @override
  State<GreetingSheet> createState() => _GreetingSheetState();
}

class _GreetingSheetState extends State<GreetingSheet> {
  final GlobalKey _card = GlobalKey();
  bool _busy = false;

  @override
  void dispose() {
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

  Future<void> _send(RamadanText r) async {
    setState(() => _busy = true);
    final Uint8List? png = await _capture();
    final TripShareOutcome out = png == null
        ? TripShareOutcome.failed
        : await shareTripImage(png,
            text: greetingMessage(r, widget.greeting),
            filename: 'smartbudget-${widget.greeting.name}.png');
    if (out == TripShareOutcome.failed) AppNotify.error(r.shareFailed);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final RamadanText r = RamadanText(appLangOf(context));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(DsSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                icon: Icon(Icons.close_rounded,
                    color: context.dsColors.textMuted),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: FittedBox(
                child: RepaintBoundary(
                  key: _card,
                  child: GreetingCard(greeting: widget.greeting),
                ),
              ),
            ),
            const SizedBox(height: DsSpacing.lg),
            DsButton(
              label: r.sendGreeting,
              icon: Icons.ios_share_rounded,
              expand: true,
              onPressed: _busy ? null : () => _send(r),
            ),
          ],
        ),
      ),
    );
  }
}

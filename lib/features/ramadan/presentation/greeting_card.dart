import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_art.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_text.dart';
import 'package:smartbudget/features/trips/data/trip_image_share.dart';

enum Greeting {
  /// As Ramadan comes, with a short invitation to plan it.
  ramadan,

  /// The three days of Eid: a greeting and nothing else.
  eid,
}

/// A ready greeting, the same for everyone: no name, no e-mail, no figure
/// from the account. One picture for both occasions, the words over it in
/// the user's language; its lantern holds a QR code to the app's site.
class GreetingCard extends StatelessWidget {
  const GreetingCard({super.key, required this.greeting});
  final Greeting greeting;

  static const String picture = 'assets/images/greetings/lantern.webp';

  /// Where the code drawn in [picture] leads. The picture has to be made
  /// again if the app's address changes (checked in ramadan_test.dart).
  static const String codeUrl = 'https://smartbudget.dgotix.com/';

  /// Exported three times larger: 1080 x 1350.
  static const Size size = Size(360, 450);

  @override
  Widget build(BuildContext context) {
    final AppLang lang = appLangOf(context);
    final RamadanText r = RamadanText(lang);
    final TextStyle base =
        (Theme.of(context).textTheme.bodyMedium ?? const TextStyle())
            .copyWith(color: RamadanColors.cream, height: 1.45);
    final bool eid = greeting == Greeting.eid;
    final String words = eid ? r.eidGreeting : r.ramadanGreeting;
    // The sky and the water beside the lantern: the only places for words.
    Widget beside({required double top, required Widget child}) => Positioned(
        left: 178, width: 168, top: top, child: Center(child: child));
    return MediaQuery.withNoTextScaling(
      child: SizedBox.fromSize(
        size: size,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Image.asset(picture, fit: BoxFit.cover),
            // Dark behind the last line: it runs over the lantern's gold.
            if (!eid)
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 62,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        Color(0x00020822),
                        Color(0xE6020822),
                        Color(0xFA020822),
                      ],
                      stops: <double>[0, 0.5, 1],
                    ),
                  ),
                ),
              ),
            beside(
              top: 28,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: Image.asset('assets/brand/app-icon.png',
                          width: 20, height: 20),
                    ),
                    const SizedBox(width: 6),
                    Text(AppConfig.appName,
                        style: base.copyWith(
                            fontSize: 14, fontWeight: FontWeight.w700)),
                  ],
                ),
                ),
              ),
            ),
            beside(
              top: 62,
              child: Column(
                children: <Widget>[
                  ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (Rect b) => const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        Color(0xFFFFF3CF),
                        Color(0xFFF8CF7C),
                        Color(0xFFE3A548),
                      ],
                    ).createShader(b),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        words,
                        maxLines: 1,
                        style: lang.isAr
                            ? const TextStyle(
                                fontFamily: 'SbRuqaa',
                                fontSize: 40,
                                height: 1.6,
                                color: Colors.white)
                            : base.copyWith(
                                fontSize: 27,
                                fontWeight: FontWeight.w700,
                                color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(eid ? r.eidWish : r.ramadanWish,
                      textAlign: TextAlign.center,
                      style: base.copyWith(fontSize: 11.5)),
                ],
              ),
            ),
            // The invitation comes with Ramadan only.
            if (!eid)
              beside(
                top: 326,
                child: SizedBox(
                  height: 72,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: 168,
                      child: Column(
                        children: <Widget>[
                          Text(r.ramadanInvite,
                              textAlign: TextAlign.center,
                              style: base.copyWith(
                                  fontSize: 13, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 3),
                          Text(r.scanLantern,
                              textAlign: TextAlign.center,
                              style: base.copyWith(
                                  fontSize: 11.5, color: RamadanColors.gold)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 14,
              left: 14,
              bottom: 10,
              child: eid
                  ? Text('dgotix.com',
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.ltr,
                      style: base.copyWith(fontSize: 10))
                  : Text(r.together(ltr('dgotix.com')),
                      textAlign: TextAlign.center,
                      style: base.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFFFE2A6))),
            ),
          ],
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
        useSafeArea: true,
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

  /// The picture is drawn: only then can the card be sent.
  bool _ready = false;
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    Future.wait(<Future<void>>[
      precacheImage(const AssetImage(GreetingCard.picture), context),
      precacheImage(const AssetImage('assets/brand/app-icon.png'), context),
    ]).then((_) {
      if (mounted) setState(() => _ready = true);
    });
  }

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
              onPressed: _busy || !_ready ? null : () => _send(r),
            ),
          ],
        ),
      ),
    );
  }
}

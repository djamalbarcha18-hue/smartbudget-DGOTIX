import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';
import 'package:smartbudget/features/share/presentation/share_card_skin.dart';
import 'package:smartbudget/features/trips/application/trips_controller.dart';
import 'package:smartbudget/features/trips/data/trip_image_share.dart';
import 'package:smartbudget/features/trips/data/trip_photos.dart';
import 'package:smartbudget/features/trips/domain/destination.dart';
import 'package:smartbudget/features/trips/domain/trip.dart';
import 'package:smartbudget/features/trips/domain/trip_report.dart';
import 'package:smartbudget/features/trips/presentation/trip_report_export.dart';
import 'package:smartbudget/features/trips/presentation/trip_share_card.dart';
import 'package:smartbudget/features/trips/presentation/trip_summary_page.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';

/// Sends the card image to the share sheet (replaced in tests).
typedef TripImageSharer = Future<TripShareOutcome> Function(Uint8List png,
    {required String text, required String filename});

final tripImageSharerProvider =
    Provider<TripImageSharer>((_) => shareTripImage);

/// Whether the share card may drop the logo and QR code. Kept for a paid
/// plan later; false for everyone now and not tied to anything yet.
final canRemoveBrandingProvider = Provider<bool>((_) => false);

/// The share card's preview: pick a photo, values or percentages, a colour,
/// then share it as a 1080 × 1920 image.
class TripSharePage extends ConsumerStatefulWidget {
  const TripSharePage({super.key, required this.tripId});
  final String tripId;

  static Future<void> open(BuildContext context, {required String tripId}) =>
      Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => TripSharePage(tripId: tripId),
      ));

  @override
  ConsumerState<TripSharePage> createState() => _TripSharePageState();
}

class _TripSharePageState extends ConsumerState<TripSharePage> {
  final GlobalKey _cardKey = GlobalKey();
  Uint8List? _photo;

  /// More pictures for a collage (paid plan), after [_photo].
  final List<Uint8List> _more = <Uint8List>[];
  TripCardColor _color = TripCardColor.green;
  TripCardFormat _format = TripCardFormat.story;

  /// The clear template (paid plan): the whole photo, light details.
  bool _clear = false;

  /// With [_clear]: everything on one dark see-through card over the photo.
  bool _frosted = false;

  /// The words' colour on the clear template (the picture is never changed).
  Color _textColor = Colors.white;

  /// An optional second colour for the place and the total (null: none).
  Color? _accent;
  bool _busy = false;

  @override
  void dispose() {
    // The shared file has been read by now: remove it.
    cleanUpTripImages();
    super.dispose();
  }

  /// The clear template needs the paid plan and a picture: asks for a photo
  /// when there is none.
  /// [template]: 0 colour, 1 clear, 2 clear with a see-through card.
  Future<void> _chooseTemplate(
      AppLocalizations l, int template, Destination? destination) async {
    if (template == 0) {
      setState(() => _clear = false);
      return;
    }
    if (!PlanLimits.allow(context, Feature.tripPhotoCard)) return;
    if (_photo == null && destination?.image == null) {
      AppNotify.info(l.tripClearNeedsPhoto);
      await _pickPhoto(l, TripPhotoSource.gallery);
      if (_photo == null) return;
    }
    if (mounted) {
      setState(() {
        _clear = true;
        _frosted = template == 2;
      });
    }
  }

  Future<void> _pickPhoto(AppLocalizations l, TripPhotoSource source) async {
    try {
      final Uint8List? bytes =
          await ref.read(tripPhotoPickerProvider).pick(source);
      if (bytes != null && mounted) setState(() => _photo = bytes);
    } on TripPhotoDenied {
      AppNotify.warning(l.tripPhotoDenied);
    } catch (_) {
      AppNotify.error(l.tripPhotoFailed);
    }
  }

  /// One more picture for the collage (paid plan), up to
  /// [TripShareCard.maxPhotos] in all.
  Future<void> _addPhoto(AppLocalizations l) async {
    if (!PlanLimits.allow(context, Feature.tripPhotoCard)) return;
    try {
      final Uint8List? bytes = await ref
          .read(tripPhotoPickerProvider)
          .pick(TripPhotoSource.gallery);
      if (bytes != null && mounted) setState(() => _more.add(bytes));
    } on TripPhotoDenied {
      AppNotify.warning(l.tripPhotoDenied);
    } catch (_) {
      AppNotify.error(l.tripPhotoFailed);
    }
  }

  /// The card as a 1080 × 1920 PNG, or null when it couldn't be drawn.
  Future<Uint8List?> capture() async {
    try {
      final RenderRepaintBoundary boundary =
          _cardKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image =
          await boundary.toImage(pixelRatio: TripShareCard.exportPixelRatio);
      final ByteData? data =
          await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data?.buffer.asUint8List();
    } catch (_) {
      return null;
    }
  }

  Future<void> _share(
      AppLocalizations l, String place, TripReport report) async {
    setState(() => _busy = true);
    try {
      final Uint8List? png = await capture();
      if (png == null) {
        AppNotify.error(l.tripShareFailed);
        return;
      }
      final TripShareOutcome outcome = await ref.read(tripImageSharerProvider)(
          png,
          // The message follows the result: the saving when there is one.
          text:
              '${report.underBudget ? l.tripShareTextSaved(report.savedPct!, place) : l.tripShareText(place)} '
              '${AppConfig.appShareUrl}',
          filename: 'smarttrip-${_format.name}.png');
      switch (outcome) {
        case TripShareOutcome.shared:
          // Shared: the home screen stops offering it.
          await ref.read(tripActionsProvider).markShared(widget.tripId);
        case TripShareOutcome.cancelled:
          break;
        case TripShareOutcome.failed:
          AppNotify.error(l.tripShareFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// A labelled row of colour dots; null is "none" (a crossed-out dot).
  Widget _dots<T extends Color?>(String label, DsColors c, List<T> colours,
          T selected, void Function(T) pick) =>
      Row(
        children: <Widget>[
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const Spacer(),
          for (final T colour in colours)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: DsSpacing.xs),
              child: Semantics(
                button: true,
                selected: colour == selected,
                label: label,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => setState(() => pick(colour)),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: colour ?? c.surface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colour == selected
                            ? c.brand
                            : Colors.black.withValues(alpha: 0.2),
                        width: colour == selected ? 3 : 1,
                      ),
                    ),
                    child: colour == null
                        ? Icon(Icons.block_rounded,
                            size: 18, color: c.border)
                        : null,
                  ),
                ),
              ),
            ),
        ],
      );

  /// The card exactly as it will be shared, full screen, with the parts
  /// story apps cover marked on demand; "Share" from there shares it.
  Future<void> _preview(
      AppLocalizations l, String place, TripReport report) async {
    setState(() => _busy = true);
    Uint8List? png;
    try {
      png = await capture();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    if (png == null) {
      AppNotify.error(l.tripShareFailed);
      return;
    }
    final bool share = await Navigator.of(context, rootNavigator: true)
            .push<bool>(MaterialPageRoute<bool>(
          fullscreenDialog: true,
          builder: (_) => TripCardPreviewPage(png: png!, format: _format),
        )) ??
        false;
    if (share && mounted) await _share(l, place, report);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    Trip? trip;
    for (final Trip x
        in ref.watch(tripsProvider).valueOrNull ?? const <Trip>[]) {
      if (x.id == widget.tripId) trip = x;
    }
    final DestinationCatalog catalog =
        ref.watch(destinationCatalogProvider).valueOrNull ??
            DestinationCatalog.empty;
    final bool pct = ref.watch(tripPercentModeProvider);

    return Scaffold(
      backgroundColor: c.bgElevated,
      appBar: AppBar(
        title: Text(l.tripShareTitle),
        backgroundColor: c.bgElevated,
      ),
      body: trip == null
          ? const SizedBox.shrink()
          : _body(context, l, c, t, trip, catalog, pct),
    );
  }

  Widget _body(
    BuildContext context,
    AppLocalizations l,
    DsColors c,
    TextTheme t,
    Trip trip,
    DestinationCatalog catalog,
    bool pct,
  ) {
    final List<Transaction> txns =
        ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[];
    final TripReport report = TripReport.of(trip, txns, AppClock.now(),
        currency: ref.watch(baseCurrencyProvider));
    final Destination? destination = catalog.byText(trip.destination);
    final String place = catalog.display(trip.destination, appLangOf(context));
    // The Pro theme's colours, as on the other share cards.
    final ShareCardSkin? themeSkin = ref.watch(shareCardThemeSkinProvider);
    final bool themed =
        themeSkin != null && ref.watch(shareCardUseThemeProvider);

    return SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
                DsSpacing.lg, DsSpacing.sm, DsSpacing.lg, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(l.tripPhotoTitle,
                    style: t.labelMedium?.copyWith(color: c.textMuted)),
                const SizedBox(height: DsSpacing.xs),
                Row(
                  children: <Widget>[
                    _PhotoButton(
                      icon: Icons.photo_library_outlined,
                      label: l.tripPhotoGallery,
                      onTap: _busy
                          ? null
                          : () => _pickPhoto(l, TripPhotoSource.gallery),
                    ),
                    const SizedBox(width: DsSpacing.xs),
                    _PhotoButton(
                      icon: Icons.photo_camera_outlined,
                      label: l.tripPhotoCamera,
                      onTap: _busy
                          ? null
                          : () => _pickPhoto(l, TripPhotoSource.camera),
                    ),
                    const SizedBox(width: DsSpacing.xs),
                    _PhotoButton(
                      icon: Icons.restart_alt_rounded,
                      label: l.tripPhotoDefault,
                      onTap: _photo == null || _busy
                          ? null
                          : () => setState(() {
                                _photo = null;
                                _more.clear();
                                // Clear needs a picture: back to colour.
                                if (destination?.image == null) _clear = false;
                              }),
                    ),
                  ],
                ),
                // A collage: the first picture, then up to three more.
                if (_photo != null) ...<Widget>[
                  const SizedBox(height: DsSpacing.sm),
                  SizedBox(
                    height: 56,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: <Widget>[
                        // The added pictures (the first is the card's own).
                        for (final (int i, Uint8List p) in _more.indexed)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                                end: DsSpacing.xs),
                            child: _Thumb(
                              bytes: p,
                              onRemove: _busy
                                  ? null
                                  : () => setState(() => _more.removeAt(i)),
                            ),
                          ),
                        if (1 + _more.length < TripShareCard.maxPhotos)
                          OutlinedButton.icon(
                            icon: const Icon(Icons.add_photo_alternate_outlined,
                                size: 18),
                            label: Text(l.tripPhotoAdd),
                            onPressed: _busy ? null : () => _addPhoto(l),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: DsSpacing.sm),
                // Three templates: labels only, so they fit a small phone.
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: <ButtonSegment<int>>[
                    ButtonSegment<int>(
                        value: 0, label: Text(l.tripTemplateColour)),
                    ButtonSegment<int>(
                        value: 1, label: Text(l.tripTemplateClear)),
                    ButtonSegment<int>(
                        value: 2, label: Text(l.tripTemplateCard)),
                  ],
                  selected: <int>{!_clear ? 0 : (_frosted ? 2 : 1)},
                  onSelectionChanged: (Set<int> v) =>
                      _chooseTemplate(l, v.first, destination),
                ),
                if (_clear) ...<Widget>[
                  // On the dark card the words are white: no choice needed.
                  if (!_frosted) ...<Widget>[
                    const SizedBox(height: DsSpacing.sm),
                    _dots(l.tripTextColour, c, TripShareCard.clearTextColors,
                        _textColor, (Color v) => _textColor = v),
                  ],
                  const SizedBox(height: DsSpacing.xs),
                  _dots(
                      l.tripAccentColour,
                      c,
                      <Color?>[null, ...TripShareCard.clearAccentColors],
                      _accent,
                      (Color? v) => _accent = v),
                ],
                const SizedBox(height: DsSpacing.sm),
                // Story or feed post: each its own size, nothing stretched.
                SegmentedButton<TripCardFormat>(
                  showSelectedIcon: false,
                  segments: <ButtonSegment<TripCardFormat>>[
                    ButtonSegment<TripCardFormat>(
                      value: TripCardFormat.story,
                      icon: const Icon(Icons.stay_current_portrait_rounded,
                          size: 18),
                      label: Text(l.tripFormatStory),
                    ),
                    ButtonSegment<TripCardFormat>(
                      value: TripCardFormat.post,
                      icon: const Icon(Icons.crop_portrait_rounded, size: 18),
                      label: Text(l.tripFormatPost),
                    ),
                  ],
                  selected: <TripCardFormat>{_format},
                  onSelectionChanged: (Set<TripCardFormat> v) =>
                      setState(() => _format = v.first),
                ),
                const SizedBox(height: DsSpacing.sm),
                TripValueToggle(percentOnly: pct),
                const SizedBox(height: DsSpacing.sm),
                Wrap(
                  spacing: DsSpacing.xs,
                  runSpacing: DsSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    if (!_clear || themeSkin != null)
                      Padding(
                        padding:
                            const EdgeInsetsDirectional.only(end: DsSpacing.xs),
                        child: Text(l.tripCardColor,
                            style: t.labelMedium?.copyWith(color: c.textMuted)),
                      ),
                    // The user's Pro theme first, when there is one; on the
                    // clear template, its accent or plain white.
                    if (themeSkin != null)
                      _Swatch(
                        fill: themeSkin.solid,
                        edge: themeSkin.border,
                        pro: true,
                        selected: themed,
                        label: l.shareCardThemeColors,
                        onTap: () => ref
                            .read(shareCardUseThemeProvider.notifier)
                            .state = true,
                      ),
                    if (_clear && themeSkin != null)
                      _Swatch(
                        fill: Colors.white,
                        edge: c.borderStrong,
                        selected: !themed,
                        label: l.tripColorWhite,
                        onTap: () => ref
                            .read(shareCardUseThemeProvider.notifier)
                            .state = false,
                      ),
                    for (final TripCardColor k in TripCardColor.values)
                      if (!_clear)
                        _Swatch(
                          fill: k.color,
                          selected: !themed && _color == k,
                          label: k.label(l),
                          onTap: () {
                            ref.read(shareCardUseThemeProvider.notifier).state =
                                false;
                            setState(() => _color = k);
                          },
                        ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: DsSpacing.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: DsSpacing.lg),
              child: Center(
                child: FittedBox(
                  child: SizedBox(
                    width: TripShareCard.logicalWidth,
                    height: _format.logicalHeight,
                    child: Stack(
                      children: <Widget>[
                        // A tap opens the real image full screen before
                        // sharing.
                        GestureDetector(
                          onTap: _busy
                              ? null
                              : () => _preview(l, place, report),
                          child: RepaintBoundary(
                            key: _cardKey,
                            child: TripShareCard(
                              clear: _clear,
                              textColor: _textColor,
                              accentColor: _accent,
                              frostedCard: _frosted,
                              format: _format,
                              report: report,
                              color: _color,
                              skin: themed ? themeSkin : null,
                              percentOnly: pct,
                              destination: destination,
                              photo: _photo,
                              morePhotos: _more,
                            ),
                          ),
                        ),
                        // Not part of the image: outside the boundary.
                        PositionedDirectional(
                          bottom: 10,
                          start: 10,
                          child: Material(
                            color: Colors.black54,
                            shape: const CircleBorder(),
                            child: IconButton(
                              tooltip: l.tripPreview,
                              icon: const Icon(Icons.fullscreen_rounded,
                                  color: Colors.white),
                              onPressed: _busy
                                  ? null
                                  : () => _preview(l, place, report),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
                DsSpacing.lg, DsSpacing.lg, DsSpacing.lg, DsSpacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                DsButton(
                  label: _busy ? l.tripShareMaking : l.tripShare,
                  icon: _busy
                      ? Icons.hourglass_top_rounded
                      : Icons.ios_share_rounded,
                  expand: true,
                  onPressed: _busy ? null : () => _share(l, place, report),
                ),
                // Last, under the card: the formal report (paid plan) comes
                // after the story, so the user sees the card before leaving
                // with a file.
                TextButton.icon(
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: Text(l.tripPdfButton),
                  onPressed: _busy
                      ? null
                      : () => exportTripReport(context, report, txns,
                          place: place),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Icon over a label that may take two lines (long in some languages).
class _PhotoButton extends StatelessWidget {
  const _PhotoButton(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Expanded(
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(
                horizontal: DsSpacing.xs, vertical: DsSpacing.sm),
            shape: const RoundedRectangleBorder(borderRadius: DsRadius.brMd),
          ),
          onPressed: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 20),
              const SizedBox(height: DsSpacing.xxs),
              Text(label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      );
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.fill,
    required this.selected,
    required this.label,
    required this.onTap,
    this.edge,
    this.pro = false,
  });
  final Color fill;
  final Color? edge;

  /// The Pro badge in the corner.
  final bool pro;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: DsRadius.brSm,
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: DsRadius.brSm,
                  border: Border.all(
                      color: selected
                          ? context.dsColors.textPrimary
                          : edge ?? Colors.transparent,
                      width: 2),
                ),
                child: selected
                    ? Icon(Icons.check_rounded,
                        color: fill.computeLuminance() > 0.5
                            ? Colors.black87
                            : Colors.white,
                        size: 18)
                    : null,
              ),
              if (pro)
                PositionedDirectional(
                  top: -6,
                  end: -6,
                  child: Container(
                    padding: const EdgeInsets.all(1),
                    decoration: BoxDecoration(
                        color: context.dsColors.surface,
                        shape: BoxShape.circle),
                    child: Icon(Icons.workspace_premium_rounded,
                        size: 13, color: context.dsColors.warning),
                  ),
                ),
            ],
          ),
        ),
      );
}

/// An added picture of the collage, with a remove button.
class _Thumb extends StatelessWidget {
  const _Thumb({required this.bytes, required this.onRemove});
  final Uint8List bytes;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          ClipRRect(
            borderRadius: DsRadius.brMd,
            child: Image.memory(bytes,
                width: 56, height: 56, fit: BoxFit.cover, gaplessPlayback: true),
          ),
          if (onRemove != null)
            PositionedDirectional(
              top: -6,
              end: -6,
              child: Material(
                color: Colors.black54,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onRemove,
                  child: const Padding(
                    padding: EdgeInsets.all(3),
                    child: Icon(Icons.close_rounded,
                        size: 14, color: Colors.white),
                  ),
                ),
              ),
            ),
        ],
      );
}


/// The shared image full screen: what the story will look like, with an
/// optional overlay of the top and bottom bands that story apps (Instagram,
/// Facebook, TikTok, Snapchat) cover with the account name above and the
/// reply bar below. Sharing goes through the system share sheet, so any
/// installed app (Reddit, X, WhatsApp…) can take the image.
class TripCardPreviewPage extends StatefulWidget {
  const TripCardPreviewPage(
      {super.key, required this.png, required this.format});
  final Uint8List png;
  final TripCardFormat format;

  @override
  State<TripCardPreviewPage> createState() => _TripCardPreviewPageState();
}

class _TripCardPreviewPageState extends State<TripCardPreviewPage> {
  bool _zones = false;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(false),
                ),
                const Spacer(),
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  icon: Icon(_zones
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded),
                  label: Text(l.tripSafeZones),
                  onPressed: () => setState(() => _zones = !_zones),
                ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: DsSpacing.sm),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: widget.format.aspect,
                    child: ClipRRect(
                      borderRadius: DsRadius.brMd,
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          Image.memory(widget.png,
                              fit: BoxFit.contain, gaplessPlayback: true),
                          if (_zones)
                            IgnorePointer(
                              child: _SafeZones(share: widget.format.safeZone),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(DsSpacing.lg),
              child: DsButton(
                label: l.tripShare,
                icon: Icons.ios_share_rounded,
                expand: true,
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Red bands over the top and bottom [share] of the image.
class _SafeZones extends StatelessWidget {
  const _SafeZones({required this.share});
  final double share;

  @override
  Widget build(BuildContext context) {
    final Color band = Colors.red.withValues(alpha: 0.28);
    final BorderSide edge =
        BorderSide(color: Colors.red.withValues(alpha: 0.9), width: 1.5);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final double h = box.maxHeight * share;
        return Column(
          children: <Widget>[
            Container(
              height: h,
              decoration:
                  BoxDecoration(color: band, border: Border(bottom: edge)),
            ),
            const Spacer(),
            Container(
              height: h,
              decoration:
                  BoxDecoration(color: band, border: Border(top: edge)),
            ),
          ],
        );
      },
    );
  }
}

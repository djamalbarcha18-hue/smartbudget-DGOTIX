import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:smartbudget/design_system/icons/sb_icons.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/share/domain/share_qr.dart';
import 'package:smartbudget/features/share/presentation/share_card_skin.dart';
import 'package:smartbudget/features/trips/domain/destination.dart';
import 'package:smartbudget/features/trips/domain/trip.dart';
import 'package:smartbudget/features/trips/domain/trip_item.dart';
import 'package:smartbudget/features/trips/domain/trip_report.dart';
import 'package:smartbudget/features/trips/presentation/trip_text.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The four card backgrounds.
enum TripCardColor {
  green(Color(0xFF12705A)),
  blue(Color(0xFF1C5FAE)),
  orange(Color(0xFFB4441E)),
  purple(Color(0xFF5A48B8));

  const TripCardColor(this.color);
  final Color color;

  String label(AppLocalizations l) => switch (this) {
        TripCardColor.green => l.tripColorGreen,
        TripCardColor.blue => l.tripColorBlue,
        TripCardColor.orange => l.tripColorOrange,
        TripCardColor.purple => l.tripColorPurple,
      };
}

/// The image sizes: a story (9:16) or a feed post (4:5).
enum TripCardFormat {
  /// 1080 × 1920; Instagram covers the top and bottom 13%.
  story(1080, 1920, 0.13),

  /// 1080 × 1350 (feed posts); a small margin only.
  post(1080, 1350, 0.06);

  const TripCardFormat(this.exportWidth, this.exportHeight, this.safeZone);
  final int exportWidth;
  final int exportHeight;

  /// Share of the height kept clear at the top and at the bottom.
  final double safeZone;

  double get aspect => exportWidth / exportHeight;

  /// Height of the card as laid out (width [TripShareCard.logicalWidth]).
  double get logicalHeight =>
      TripShareCard.logicalWidth * exportHeight / exportWidth;
}

/// A card about a trip, as a story or a post ([format]), exported at
/// 1080 px wide. Every size is a fraction of the card, so it looks the same
/// at any preview size, and the format's safe zone stays free of content.
class TripShareCard extends StatelessWidget {
  const TripShareCard({
    super.key,
    required this.report,
    required this.color,
    required this.percentOnly,
    this.destination,
    this.photo,
    this.morePhotos = const <Uint8List>[],
    this.showBranding = true,
    this.clear = false,
    this.textColor = Colors.white,
    this.accentColor,
    this.frostedCard = false,
    this.format = TripCardFormat.story,
    this.skin,
  });

  /// Width of the card as laid out; exported with pixel ratio 1080 / this.
  static const double logicalWidth = 360;
  static const double exportWidth = 1080;
  static const double exportPixelRatio = exportWidth / logicalWidth;

  final TripReport report;
  final TripCardColor color;
  final bool percentOnly;
  final Destination? destination;

  /// The user's picture; else the destination's own picture, if any.
  final Uint8List? photo;

  /// More of the user's pictures (paid plan): with [photo], a collage of up
  /// to [maxPhotos].
  final List<Uint8List> morePhotos;
  static const int maxPhotos = 4;

  /// The user's pictures, in order, at most [maxPhotos].
  List<Uint8List> get _photos => <Uint8List>[
        if (photo != null) photo!,
        if (photo != null) ...morePhotos,
      ].take(maxPhotos).toList();

  /// The logo and QR code (always shown for now; see canRemoveBranding).
  final bool showBranding;

  /// The clear template (paid plan): the whole picture, light details over
  /// it, and the brand in one place. Needs a picture; without one the card
  /// is drawn in colour.
  final bool clear;

  /// The words' colour on the clear template, chosen by the user to suit
  /// their picture (see [clearTextColors]). The picture itself is never
  /// changed: no shade, no blur.
  final Color textColor;

  /// The colours offered for the clear template's words: neutral, so the
  /// small figures read on any photo.
  static const List<Color> clearTextColors = <Color>[
    Colors.white,
    Color(0xFF111827), // black
  ];

  /// On the clear template, an optional second colour for the two big words
  /// only (the place and the total); null: the same as [textColor].
  final Color? accentColor;

  /// On the clear template, everything on one dark see-through card at the
  /// bottom (the photo stays whole above it).
  final bool frostedCard;

  /// The accent colours offered (gold, cream, DGOTIX blue).
  static const List<Color> clearAccentColors = <Color>[
    Color(0xFFF5C542),
    Color(0xFFFFE8C2),
    Color(0xFF3B8BFF),
  ];

  final TripCardFormat format;
  double get safeZone => format.safeZone;

  /// The user's Pro theme colours instead of [color]; on the clear template,
  /// a light touch of its accent (the total, the line, the saved badge).
  final ShareCardSkin? skin;
  Color get _bg => skin?.solid ?? color.color;
  Color get _mark => skin?.mark ?? color.color;

  // Fixed colours: the card is a picture and doesn't follow the app theme.
  static const Color _ink = Color(0xFF111827);
  static const Color _muted = Color(0xFF6B7280);
  static const Color _track = Color(0xFFE5E7EB);
  static const Color _good = Color(0xFF059669);
  static const Color _bad = Color(0xFFDC2626);

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: format.aspect,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) =>
            _card(context, box.maxWidth, box.maxHeight),
      ),
    );
  }

  Widget _card(BuildContext context, double w, double h) {
    final AppLocalizations l = AppLocalizations.of(context);
    final AppLang lang = appLangOf(context);
    final double u = w / 100;
    final TextStyle base =
        (Theme.of(context).textTheme.bodyMedium ?? const TextStyle())
            .copyWith(color: Colors.white, height: 1.25, letterSpacing: 0);
    final Trip trip = report.trip;
    final String? asset = destination?.image;
    final bool hasPicture = photo != null || asset != null;
    if (clear && hasPicture) {
      return _clearCard(context, l, lang, base, w, h, u, asset);
    }

    final String kicker = switch (TripMath.status(trip, AppClock.now())) {
      TripStatus.ended => l.tripCardBack,
      TripStatus.active => l.tripCardNow,
      TripStatus.upcoming => l.tripCardNext,
    };

    final Widget header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            // The plane by the trip's state: landing once back.
            Icon(tripStatusIcon(TripMath.status(trip, AppClock.now())),
                size: 4.6 * u, color: Colors.white.withValues(alpha: 0.9)),
            SizedBox(width: 1.6 * u),
            Expanded(
              child: Text(kicker,
                  style: base.copyWith(
                      fontSize: 3.8 * u,
                      color: Colors.white.withValues(alpha: 0.9))),
            ),
            if (showBranding) _brandTag(base, u),
          ],
        ),
        SizedBox(height: 1 * u),
        Text(
          destination?.nameFor(lang) ?? trip.destination,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: base.copyWith(
            fontSize: 8.6 * u,
            fontWeight: FontWeight.w800,
            shadows: hasPicture ? _textShadow : null,
          ),
        ),
        SizedBox(height: 1.4 * u),
        Wrap(
          spacing: 4 * u,
          runSpacing: 1 * u,
          children: <Widget>[
            if (trip.origin != null)
              _meta(
                  SbIcons.tripTakeoff,
                  tripRoute(
                      trip.origin!,
                      destination?.nameFor(lang) ?? trip.destination,
                      Directionality.of(context)),
                  base,
                  u),
            _meta(Icons.calendar_today_outlined,
                l.tripDaysCount(TripDays.total(trip)), base, u),
            if (trip.travelers > 1)
              _meta(Icons.group_outlined, l.tripTravelersCount(trip.travelers),
                  base, u),
            if (trip.level != null)
              _meta(
                  Icons.sell_outlined, tripLevelLabel(l, trip.level!), base, u),
          ],
        ),
      ],
    );

    // The picture fills everything above the panel and is never covered by
    // it: a gentle shade at the top keeps the place readable, and its lower
    // edge melts into the card colour. With a picture the panel is shorter,
    // so the picture keeps more room.
    return ClipRect(
      child: ColoredBox(
        color: _bg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  if (hasPicture) ...<Widget>[
                    if (photo != null)
                      TripCollage(photos: _photos, gap: 0.8 * u, line: _bg)
                    else
                      Image.asset(asset!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              const SizedBox.shrink()),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            Colors.black.withValues(alpha: 0.45),
                            Colors.black.withValues(alpha: 0),
                            Colors.black.withValues(alpha: 0),
                            _bg,
                          ],
                          stops: const <double>[0, 0.45, 0.82, 1],
                        ),
                      ),
                    ),
                  ] else
                    PositionedDirectional(
                      top: h * 0.16,
                      end: w * 0.05,
                      child: Icon(destinationIcon(destination?.icon),
                          size: w * 0.42,
                          color: Colors.white.withValues(alpha: 0.13)),
                    ),
                  Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                        w * 0.07, h * safeZone, w * 0.07, 0),
                    child: Align(
                      alignment: AlignmentDirectional.topStart,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.topStart,
                        child: SizedBox(width: w * 0.86, child: header),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                  w * 0.07, 2 * u, w * 0.07, h * safeZone),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // Only the details shrink when space is short (a post);
                  // the logo and the QR code keep their size, so the code
                  // still scans.
                  ConstrainedBox(
                    constraints: BoxConstraints(
                        maxHeight:
                            h * (format == TripCardFormat.post ? 0.42 : 0.44)),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.bottomCenter,
                      child: SizedBox(
                        width: w * 0.86,
                        child: _panel(context, l, lang, base, u,
                            compact:
                                hasPicture || format == TripCardFormat.post),
                      ),
                    ),
                  ),
                  if (showBranding) ...<Widget>[
                    SizedBox(height: 3.2 * u),
                    _footer(l, base, u),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const List<Shadow> _textShadow = <Shadow>[
    Shadow(color: Color(0x66000000), blurRadius: 8),
  ];

  Widget _meta(IconData icon, String text, TextStyle base, double u) => Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon,
              size: 3.6 * u,
              color: base.color ?? Colors.white,
              shadows: base.shadows),
          SizedBox(width: 1.2 * u),
          Flexible(
            child: Text(text,
                overflow: TextOverflow.ellipsis,
                style: base.copyWith(fontSize: 3.4 * u)),
          ),
        ],
      );

  /// The white panel: total, categories, and the budget when there is one.
  /// [compact] (with a picture): the categories as one short legend and no
  /// repeated tiles, so the picture keeps more of the card.
  Widget _panel(BuildContext context, AppLocalizations l, AppLang lang,
      TextStyle base, double u,
      {bool compact = false}) {
    final TripReport r = report;
    final TextStyle ink = base.copyWith(color: _ink);
    final TextStyle muted = base.copyWith(color: _muted, fontSize: 3 * u);
    String money(Money m) => _money(m);
    String pct(double share) => _pct(context, (share * 100).round());

    // The essentials in a fixed order, the rest together as "Other".
    final List<TripItemShare> cats = _grouped();

    final Widget headline;
    if (!percentOnly) {
      headline = Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(l.tripTotalSpent, style: muted),
                Text(money(r.spent),
                    style: ink.copyWith(
                        fontSize: 8 * u, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              if (r.perPerson != null)
                Text(l.tripPerPerson(money(r.perPerson!)), style: muted),
              Text(l.tripPerDay(money(r.dailyAverage)), style: muted),
            ],
          ),
        ],
      );
    } else if (r.hasBudget) {
      headline = Text(l.tripUsedPct(r.usedPct!),
          style: ink.copyWith(fontSize: 5.2 * u, fontWeight: FontWeight.w800));
    } else {
      headline = Text(l.tripByCategory,
          style: ink.copyWith(fontSize: 4.4 * u, fontWeight: FontWeight.w700));
    }

    final List<Widget> rows = <Widget>[
      for (int i = 0; i < cats.length; i++)
        Padding(
          // Tighter beside a picture.
          padding: EdgeInsetsDirectional.only(top: (compact ? 1.1 : 1.6) * u),
          child: Row(
            children: <Widget>[
              Container(
                width: 2.2 * u,
                height: 2.2 * u,
                decoration: BoxDecoration(
                  color: tripItemColor(cats[i].item),
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: 2 * u),
              Icon(tripItemIcon(cats[i].item),
                  size: 4 * u, color: _muted),
              SizedBox(width: 1.6 * u),
              Expanded(
                child: Text(tripItemLabel(l, cats[i].item),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ink.copyWith(fontSize: 3.6 * u)),
              ),
              Text(percentOnly ? pct(cats[i].share) : money(cats[i].amount),
                  style: ink.copyWith(
                      fontSize: 3.8 * u, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
    ];

    return Container(
      padding: EdgeInsets.all(5 * u),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(5 * u),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          headline,
          SizedBox(height: 3 * u),
          _segments(cats, u),
          SizedBox(height: 0.6 * u),
          // Up to four items: one aligned list. More: two columns, each
          // name with its value under it, so eight fit at full text size.
          if (cats.length > _listMax)
            Padding(
              padding: EdgeInsetsDirectional.only(top: 2.4 * u),
              child: _itemGrid(
                l,
                cats,
                u,
                label: base.copyWith(color: _muted, fontSize: 3 * u),
                value: ink.copyWith(
                    fontSize: 3.8 * u, fontWeight: FontWeight.w800),
                text: (TripItemShare c) =>
                    percentOnly ? pct(c.share) : money(c.amount),
              ),
            )
          else
            ...rows,
          if (r.hasBudget) ...<Widget>[
            Padding(
              padding: EdgeInsets.symmetric(vertical: 3 * u),
              child: const Divider(height: 1, color: _track),
            ),
            // In percentages the plan is always 100%: one bar says it all.
            if (!percentOnly) ...<Widget>[
              _bar(l.tripPlanned, money(r.budget!),
                  r.budget!.minorUnits / _scale, _mark, ink, muted, u),
              SizedBox(height: 2 * u),
            ],
            _bar(
                l.tripActual,
                percentOnly ? _pct(context, r.usedPct!) : money(r.spent),
                r.spent.minorUnits / _scale,
                r.overBudget ? _bad : _good,
                ink,
                muted,
                u),
            if (r.underBudget) ...<Widget>[
              SizedBox(height: 3 * u),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  padding: EdgeInsetsDirectional.symmetric(
                      horizontal: 3 * u, vertical: 1.2 * u),
                  decoration: BoxDecoration(
                    color: _good.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10 * u),
                  ),
                  child: Text(l.tripSavedPct(r.savedPct!),
                      style: ink.copyWith(
                          color: _good,
                          fontSize: 3.6 * u,
                          fontWeight: FontWeight.w800)),
                ),
              ),
            ],
            if (!compact) SizedBox(height: 3 * u),
            if (!compact)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _tile(
                      l.tripDailyAverage,
                      percentOnly
                          ? _pct(context, r.dailyPctOfBudget!)
                          : money(r.dailyAverage),
                      ink,
                      muted,
                      u),
                  _tile(
                      r.overBudget ? l.tripOverBudget : l.tripSavedLabel,
                      percentOnly
                          ? _pct(context,
                              r.overBudget ? r.overPct! : (r.savedPct ?? 0))
                          : money(r.overBudget
                              ? r.spent - r.budget!
                              : r.difference!),
                      ink.copyWith(color: r.overBudget ? _bad : _good),
                      muted,
                      u),
                  if (r.top != null)
                    _tile(
                        l.tripTopSpentOn, // in the traveller's own words
                        _topLabel(l),
                        ink,
                        muted,
                        u),
                ],
              ),
          ],
        ],
      ),
    );
  }

  /// Money on the card: whole amounts without ".00", so it reads at a glance.
  static String _money(Money m) =>
      MoneyFormatter.format(m, trimWholeDecimals: true);

  /// A percentage that looks the same everywhere on the card. In a
  /// right-to-left language a lone "22%" and "22%" after a word were drawn
  /// differently ("22%" vs "%22"); the Arabic letter mark puts every one in
  /// the same order as inside a sentence.
  static String _pct(BuildContext context, int value) =>
      Directionality.of(context) == TextDirection.rtl
          ? '؜$value%'
          : '$value%';

  /// What anyone planning a trip asks about, always in this order so cards
  /// compare at a glance: flights, stay (or the agency package), food,
  /// transport, activities, shopping & gifts, internet & phone. Shown only
  /// when spent on; emergencies and anything else go under "Other".
  static const List<TripItem> essentials = <TripItem>[
    TripItem.flights,
    TripItem.stay,
    TripItem.package,
    TripItem.food,
    TripItem.transport,
    TripItem.activities,
    TripItem.gifts,
    TripItem.connectivity,
  ];

  /// The [essentials] spent on, in their fixed order, then everything else
  /// together as "Other", so the lines always add up to the total.
  List<TripItemShare> _grouped() {
    final TripReport r = report;
    final List<TripItemShare> shown = <TripItemShare>[
      for (final TripItem item in essentials)
        ...r.categories.where(
            (TripItemShare c) => c.item == item && c.amount.minorUnits > 0),
    ];
    final List<TripItemShare> rest =
        r.categories.where((TripItemShare c) => !shown.contains(c)).toList();
    final int restMinor =
        rest.fold<int>(0, (int a, TripItemShare c) => a + c.amount.minorUnits);
    return <TripItemShare>[
      ...shown,
      if (restMinor > 0)
        TripItemShare(
          TripItem.other,
          Money(restMinor, r.currency),
          rest.fold<double>(0, (double a, TripItemShare c) => a + c.share),
        ),
    ];
  }

  /// Above this many items the card uses the two-column grid.
  static const int _listMax = 4;

  /// The items two by two: the item's icon in its colour, its name, and its
  /// value under the name. Half the lines of a list at the same text size.
  Widget _itemGrid(
    AppLocalizations l,
    List<TripItemShare> cats,
    double u, {
    required TextStyle label,
    required TextStyle value,
    required String Function(TripItemShare) text,
    List<Shadow>? iconShadows,
  }) {
    Widget cell(TripItemShare c) => Row(
          children: <Widget>[
            Icon(tripItemIcon(c.item),
                size: 4.6 * u,
                color: tripItemColor(c.item),
                shadows: iconShadows),
            SizedBox(width: 1.8 * u),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(tripItemLabel(l, c.item),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: label),
                  Text(text(c),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: value),
                ],
              ),
            ),
          ],
        );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (int i = 0; i < cats.length; i += 2)
          Padding(
            padding: EdgeInsetsDirectional.only(top: i == 0 ? 0 : 2 * u),
            child: Row(
              children: <Widget>[
                Expanded(child: cell(cats[i])),
                SizedBox(width: 3 * u),
                Expanded(
                    child: i + 1 < cats.length
                        ? cell(cats[i + 1])
                        : const SizedBox.shrink()),
              ],
            ),
          ),
      ],
    );
  }

  /// The largest item; two when they are tied ("Transport · Flights").
  String _topLabel(AppLocalizations l) {
    final List<TripItemShare> cats = report.categories;
    final TripItemShare top = cats.first;
    return cats
        .where((TripItemShare c) => c.amount.minorUnits == top.amount.minorUnits)
        .take(2)
        .map((TripItemShare c) => tripItemLabel(l, c.item))
        .join(' · ');
  }

  double get _scale {
    final TripReport r = report;
    final int a = r.budget!.minorUnits;
    final int b = r.spent.minorUnits;
    return (a > b ? a : b).toDouble();
  }

  Widget _segments(List<TripItemShare> cats, double u) =>
      SizedBox(
        height: 2.6 * u,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < cats.length; i++) ...<Widget>[
              if (i > 0) SizedBox(width: 0.8 * u),
              Expanded(
                flex: (cats[i].share * 1000).round().clamp(1, 1000),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tripItemColor(cats[i].item),
                    borderRadius: BorderRadius.circular(2 * u),
                  ),
                ),
              ),
            ],
          ],
        ),
      );

  Widget _bar(String label, String value, double ratio, Color fill,
          TextStyle ink, TextStyle muted, double u) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(child: Text(label, style: muted)),
              Text(value,
                  style: ink.copyWith(
                      fontSize: 3.4 * u, fontWeight: FontWeight.w700)),
            ],
          ),
          SizedBox(height: 1 * u),
          ClipRRect(
            borderRadius: BorderRadius.circular(2 * u),
            child: SizedBox(
              height: 2.2 * u,
              child: Stack(
                children: <Widget>[
                  const Positioned.fill(child: ColoredBox(color: _track)),
                  FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: ratio.clamp(0.0, 1.0),
                    heightFactor: 1,
                    child: ColoredBox(color: fill),
                  ),
                ],
              ),
            ),
          ),
        ],
      );

  Widget _tile(String label, String value, TextStyle ink, TextStyle muted,
          double u) =>
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: muted.copyWith(fontSize: 2.8 * u)),
            SizedBox(height: 0.6 * u),
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ink.copyWith(
                    fontSize: 3.6 * u, fontWeight: FontWeight.w800)),
          ],
        ),
      );

  /// The logo, the line, and the QR code to the app.
  /// The clear template: the picture fills the card; a soft shade at the top
  /// and the bottom carries the place, the total, the categories in one line,
  /// and, once, the brand with the QR code.
  Widget _clearCard(BuildContext context, AppLocalizations l, AppLang lang,
      TextStyle base, double w, double h, double u, String? asset) {
    final TripReport r = report;
    final Trip trip = r.trip;
    String money(Money m) => _money(m);
    String pct(double share) => _pct(context, (share * 100).round());
    // The user's colour for every word; the picture stays as it is. A soft
    // halo in the opposite tone keeps the words readable on any photo.
    // On the dark see-through card the words are always white.
    final Color fg = frostedCard ? Colors.white : textColor;
    final bool darkWords = fg.computeLuminance() < 0.35; // dark words
    final List<Shadow> glassShade = <Shadow>[
      Shadow(
          color: darkWords
              ? Colors.white.withValues(alpha: 0.6)
              : Colors.black.withValues(alpha: 0.5),
          blurRadius: 8),
      Shadow(
          color: darkWords
              ? Colors.white.withValues(alpha: 0.35)
              : Colors.black.withValues(alpha: 0.3),
          blurRadius: 2),
    ];
    final List<Shadow> shade = glassShade;
    final TextStyle onGlass = base.copyWith(color: fg, shadows: glassShade);
    final TextStyle softGlass = base.copyWith(
        color: fg.withValues(alpha: 0.85), shadows: glassShade);
    final TextStyle soft = softGlass;
    // The Pro theme's accent, lightly, on the default white words only.
    final Color? accent = fg == Colors.white ? skin?.accent : null;
    // The user's accent, if any, for the two big words (place and total),
    // with a halo that suits the accent itself.
    TextStyle accented(Color? c) => c == null
        ? onGlass
        : base.copyWith(color: c, shadows: <Shadow>[
            Shadow(
                color: c.computeLuminance() < 0.35
                    ? Colors.white.withValues(alpha: 0.6)
                    : Colors.black.withValues(alpha: 0.5),
                blurRadius: 8),
          ]);
    // The total: the user's accent, else the theme's touch.
    final TextStyle bigWords = accented(accentColor ?? accent);
    // The place: the user's accent only.
    final TextStyle placeWords = accented(accentColor);
    final Color good = darkWords ? _good : const Color(0xFF34D399);
    final String kicker = switch (TripMath.status(trip, AppClock.now())) {
      TripStatus.ended => l.tripCardBack,
      TripStatus.active => l.tripCardNow,
      TripStatus.upcoming => l.tripCardNext,
    };

    // The essentials and "Other", adding up to the total.
    final List<TripItemShare> cats = _grouped();
    final Widget categories = cats.length > _listMax
        ? _itemGrid(
            l,
            cats,
            u,
            label: softGlass.copyWith(fontSize: 3 * u),
            value: onGlass.copyWith(
                fontSize: 3.8 * u, fontWeight: FontWeight.w800),
            iconShadows: glassShade,
            text: (TripItemShare c) =>
                percentOnly ? pct(c.share) : money(c.amount),
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < cats.length; i++)
                Padding(
                  padding:
                      EdgeInsetsDirectional.only(top: i == 0 ? 0 : 1.2 * u),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 2 * u,
                        height: 2 * u,
                        decoration: BoxDecoration(
                            color: tripItemColor(cats[i].item),
                            shape: BoxShape.circle),
                      ),
                      SizedBox(width: 2 * u),
                      Expanded(
                        child: Text(tripItemLabel(l, cats[i].item),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: softGlass.copyWith(fontSize: 3.4 * u)),
                      ),
                      SizedBox(width: 2 * u),
                      Text(
                          percentOnly
                              ? pct(cats[i].share)
                              : money(cats[i].amount),
                          style: onGlass.copyWith(
                              fontSize: 3.5 * u, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
            ],
          );

    // The budget, so the saving has its context: a thin bar of what was
    // used, and the plan beside it (its amount only in values).
    final Widget? budget = !r.hasBudget
        ? null
        : Row(
            children: <Widget>[
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2 * u),
                  child: SizedBox(
                    height: 1.6 * u,
                    child: Stack(
                      children: <Widget>[
                        Positioned.fill(
                            child: ColoredBox(
                                color: fg.withValues(alpha: 0.16))),
                        FractionallySizedBox(
                          alignment: AlignmentDirectional.centerStart,
                          widthFactor: (r.spent.minorUnits / _scale)
                              .clamp(0.0, 1.0),
                          heightFactor: 1,
                          child: ColoredBox(
                              color: r.overBudget
                                  ? const Color(0xFFF87171)
                                  : good),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );

    final String? caption = !percentOnly
        ? l.tripTotalSpent
        : r.hasBudget
            ? l.tripUsedPct(r.usedPct!)
            : null;

    final Widget details = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (r.underBudget)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              margin: EdgeInsetsDirectional.only(bottom: 2.4 * u),
              padding: EdgeInsetsDirectional.symmetric(
                  horizontal: 3 * u, vertical: 1 * u),
              decoration: BoxDecoration(
                color: fg.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10 * u),
                border: Border.all(
                    color: accent?.withValues(alpha: 0.85) ??
                        good.withValues(alpha: 0.6)),
              ),
              child: Text(l.tripSavedPct(r.savedPct!),
                  style: onGlass.copyWith(
                      color: darkWords ? _good : Colors.white,
                      fontSize: 3.4 * u,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        if (caption != null)
          Text(caption,
              style: percentOnly
                  ? bigWords.copyWith(
                      fontSize: 5.6 * u, fontWeight: FontWeight.w800)
                  : softGlass.copyWith(fontSize: 3.2 * u)),
        if (!percentOnly) ...<Widget>[
          Text(money(r.spent),
              style: bigWords.copyWith(
                  fontSize: 9.4 * u, fontWeight: FontWeight.w800)),
          // What belongs to the total sits right under it, on the same side.
          Text(
              <String>[
                l.tripPerDay(money(r.dailyAverage)),
                if (r.hasBudget) '${l.tripPlanned} ${money(r.budget!)}',
              ].join('  ·  '),
              style: softGlass.copyWith(fontSize: 3.2 * u)),
        ],
        if (budget != null) ...<Widget>[
          SizedBox(height: 1.8 * u),
          budget,
        ],
        SizedBox(height: 2.6 * u),
        // The coloured bar, as in the app: one segment per item, in the
        // same order as the list.
        _segments(cats, u),
        SizedBox(height: 2.4 * u),
        categories,
      ],
    );

    final Widget branding = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.symmetric(vertical: 3 * u),
          child: Container(
              height: 1,
              color: accent?.withValues(alpha: 0.7) ??
                  fg.withValues(alpha: 0.2)),
        ),
        // The brand, once.
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: <Widget>[
              _appIcon(7.4 * u),
              SizedBox(width: 2 * u),
              Expanded(
                child: Text(
                  '${AppConfig.parentBrand} · ${AppConfig.appName}',
                  style: onGlass.copyWith(
                      fontSize: 3.6 * u, fontWeight: FontWeight.w700),
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(1.6 * u),
                child: SvgPicture.string(
                  ShareQr.svg(AppConfig.appShareUrl, size: 256),
                  width: 16 * u,
                  height: 16 * u,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    // The picture, untouched; a thin white seam between collage photos.
    final Widget picture = photo != null
        ? TripCollage(photos: _photos, gap: w / 100 * 0.5, line: Colors.white)
        : Image.asset(asset!,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink());

    // The place, its days and level.
    final Widget header = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                  tripStatusIcon(
                      TripMath.status(trip, AppClock.now())),
                  size: 4.4 * u,
                  color: fg.withValues(alpha: 0.85),
                  shadows: shade),
              SizedBox(width: 1.6 * u),
              Expanded(
                child: Text(kicker,
                    style: soft.copyWith(
                        fontSize: 3.6 * u, shadows: shade)),
              ),
            ],
          ),
          SizedBox(height: 0.8 * u),
          Text(
            destination?.nameFor(lang) ?? trip.destination,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: placeWords.copyWith(
                fontSize: 9 * u, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 1.2 * u),
          Wrap(
            spacing: 4 * u,
            children: <Widget>[
              if (trip.origin != null)
                _meta(
                    SbIcons.tripTakeoff,
                    tripRoute(
                        trip.origin!,
                        destination?.nameFor(lang) ?? trip.destination,
                        Directionality.of(context)),
                    onGlass,
                    u),
              _meta(Icons.calendar_today_outlined,
                  l.tripDaysCount(TripDays.total(trip)), onGlass, u),
              if (trip.travelers > 1)
                _meta(Icons.group_outlined,
                    l.tripTravelersCount(trip.travelers), onGlass,
                    u),
              if (trip.level != null)
                _meta(Icons.sell_outlined,
                    tripLevelLabel(l, trip.level!), onGlass, u),
            ],
          ),
        ],
      );

    final double side = w * 0.07;

    final Widget panel = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // The figures shrink, never overflow; the brand and its QR code
        // keep their size.
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.bottomCenter,
            child: SizedBox(width: w - 2 * side, child: details),
          ),
        ),
        if (showBranding) branding,
      ],
    );

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          ColoredBox(color: Color.lerp(_bg, Colors.black, 0.4)!),
          picture,
          if (frostedCard)
            // The photo whole, and one dark see-through card at the bottom
            // holding everything.
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                  w * 0.05, h * safeZone, w * 0.05, h * safeZone),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  padding: EdgeInsets.all(5 * u),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.52),
                    borderRadius: BorderRadius.circular(5 * u),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      header,
                      SizedBox(height: 3 * u),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topCenter,
                          child: SizedBox(
                              width: w * 0.9 - 10 * u, child: details),
                        ),
                      ),
                      if (showBranding) branding,
                    ],
                  ),
                ),
              ),
            )
          else
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
                side, h * safeZone, side, h * safeZone),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                header,
                // Always a gap under the place: the figures never climb over
                // it, and take at most a little over half the card.
                SizedBox(height: 4 * u),
                Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: h * 0.56),
                      child: panel,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// The app icon, rounded like on a phone.
  Widget _appIcon(double size) => ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.24),
        child: Image.asset(appIconAsset, width: size, height: size),
      );

  static const String appIconAsset = 'assets/brand/app-icon.png';

  /// The fixed brand mark at the top: icon + "SmartBudget".
  Widget _brandTag(TextStyle base, double u) => Container(
        padding: EdgeInsetsDirectional.fromSTEB(1 * u, 1 * u, 2.6 * u, 1 * u),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(10 * u),
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _appIcon(5.6 * u),
              SizedBox(width: 1.6 * u),
              Text(AppConfig.appName,
                  style: base.copyWith(
                      fontSize: 3.2 * u, fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );

  /// The logo lockup ("DGOTIX · SmartBudget" with the app icon), the line,
  /// and the QR code to the app.
  Widget _footer(AppLocalizations l, TextStyle base, double u) => Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // The brand reads left to right in every language.
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _appIcon(9 * u),
                      SizedBox(width: 2.2 * u),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          SvgPicture.asset(
                            'assets/brand/dgotix-logo-mono.svg',
                            height: 3.8 * u,
                            colorFilter: const ColorFilter.mode(
                                Colors.white, BlendMode.srcIn),
                          ),
                          SizedBox(height: 0.6 * u),
                          Text(AppConfig.appName,
                              style: base.copyWith(
                                  fontSize: 3.8 * u,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.3 * u)),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 1.8 * u),
                Text(l.tripCardTracked,
                    style: base.copyWith(
                        fontSize: 3.3 * u, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          SizedBox(width: 3 * u),
          ClipRRect(
            borderRadius: BorderRadius.circular(2 * u),
            child: SvgPicture.string(
              ShareQr.svg(AppConfig.appShareUrl, size: 256),
              width: 19 * u,
              height: 19 * u,
            ),
          ),
        ],
      );
}

/// One to four pictures filling their box, split by thin lines in [line]:
/// two side by side (or one above the other in a tall box), three as one
/// big and two small, four as a grid. Each picture is cropped to its cell,
/// never stretched.
class TripCollage extends StatelessWidget {
  const TripCollage(
      {super.key, required this.photos, required this.gap, required this.line});

  final List<Uint8List> photos;
  final double gap;
  final Color line;

  Widget _cell(Uint8List bytes) => Image.memory(bytes,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true);

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) return const SizedBox.shrink();
    if (photos.length == 1) return _cell(photos.first);
    return LayoutBuilder(builder: (BuildContext context, BoxConstraints box) {
      final bool tall = box.maxHeight > box.maxWidth;
      Widget split(List<Widget> parts, {required bool across, List<int>? flex}) {
        final List<Widget> kids = <Widget>[];
        for (int i = 0; i < parts.length; i++) {
          if (i > 0) {
            kids.add(across ? SizedBox(width: gap) : SizedBox(height: gap));
          }
          kids.add(Expanded(flex: flex?[i] ?? 1, child: parts[i]));
        }
        return across ? Row(children: kids) : Column(children: kids);
      }

      final List<Widget> cells = photos.map(_cell).toList();
      final Widget grid = switch (cells.length) {
        2 => split(cells, across: !tall),
        3 => split(<Widget>[
            cells[0],
            split(<Widget>[cells[1], cells[2]], across: tall),
          ], across: !tall, flex: <int>[3, 2]),
        _ => split(<Widget>[
            split(<Widget>[cells[0], cells[1]], across: true),
            split(<Widget>[cells[2], cells[3]], across: true),
          ], across: false),
      };
      return ColoredBox(color: line, child: grid);
    });
  }
}


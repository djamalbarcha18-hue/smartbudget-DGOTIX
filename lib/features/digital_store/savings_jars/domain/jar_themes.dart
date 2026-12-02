import 'package:flutter/foundation.dart';

/// The little shapes scattered on a card.
enum JarDecor { hearts, sparkles, coins, none }

/// The look of a printable savings card: colours only (ARGB) plus its
/// decoration, so the screen preview and the PDF draw from the same values.
/// A theme never changes the card's data or amounts.
@immutable
class JarTheme {
  const JarTheme({
    required this.id,
    required this.page,
    required this.pageAlt,
    required this.header,
    required this.onHeader,
    required this.highlight,
    required this.ribbon,
    required this.onRibbon,
    required this.accent,
    required this.jarFill,
    required this.jarBorder,
    required this.jarLid,
    required this.onLid,
    required this.ink,
    required this.muted,
    required this.doneFill,
    required this.onDone,
    this.decor = JarDecor.hearts,
    this.dark = false,
  });

  final String id;

  /// The page, top to bottom (a soft gradient).
  final int page;
  final int pageAlt;

  /// The title pill and its text; [highlight] colours the title's numbers.
  final int header;
  final int onHeader;
  final int highlight;

  /// The "save 10,000,000" ribbon under the title.
  final int ribbon;
  final int onRibbon;

  /// Progress bar, decorations, small highlights.
  final int accent;

  /// A jar still to save: glass body, border, lid and its number.
  final int jarFill;
  final int jarBorder;
  final int jarLid;
  final int onLid;

  final int ink;
  final int muted;

  /// A saved jar and the tick on it.
  final int doneFill;
  final int onDone;

  final JarDecor decor;

  /// Light text on a dark page.
  final bool dark;

  /// The same template in the user's own colour: the title, lids, saved
  /// jars and decorations follow it; the page and text stay readable.
  JarTheme withAccent(int c) => JarTheme(
        id: id,
        page: page,
        pageAlt: pageAlt,
        header: c,
        onHeader: _onColour(c),
        highlight: highlight,
        ribbon: ribbon,
        onRibbon: onRibbon,
        accent: c,
        jarFill: jarFill,
        jarBorder: mix(c, jarFill, 0.55),
        jarLid: c,
        onLid: _onColour(c),
        ink: ink,
        muted: muted,
        doneFill: c,
        onDone: _onColour(c),
        decor: decor,
        dark: dark,
      );

  /// [a] blended toward [b] by [t] (0 = a, 1 = b), opaque.
  static int mix(int a, int b, double t) {
    int ch(int shift) {
      final int x = (a >> shift) & 0xFF;
      final int y = (b >> shift) & 0xFF;
      return (x + (y - x) * t).round().clamp(0, 255);
    }

    return 0xFF000000 | (ch(16) << 16) | (ch(8) << 8) | ch(0);
  }

  /// Black or white, whichever reads on [c].
  static int _onColour(int c) {
    final double r = ((c >> 16) & 0xFF) / 255;
    final double g = ((c >> 8) & 0xFF) / 255;
    final double b = (c & 0xFF) / 255;
    final double lum = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    return lum > 0.6 ? 0xFF0F172A : 0xFFFFFFFF;
  }
}

abstract final class JarThemes {
  static const JarTheme classicBlue = JarTheme(
    id: 'classicBlue',
    page: 0xFFF3F8FF,
    pageAlt: 0xFFDDEAFF,
    header: 0xFF1D4ED8,
    onHeader: 0xFFFFFFFF,
    highlight: 0xFFFFC21A,
    ribbon: 0xFFFFFFFF,
    onRibbon: 0xFF0B1B3F,
    accent: 0xFF2563EB,
    jarFill: 0xFFFFFFFF,
    jarBorder: 0xFF93B8F5,
    jarLid: 0xFF1D4ED8,
    onLid: 0xFFFFFFFF,
    ink: 0xFF0B1B3F,
    muted: 0xFF5E6E8C,
    doneFill: 0xFF1D4ED8,
    onDone: 0xFFFFFFFF,
  );

  static const JarTheme premiumDark = JarTheme(
    id: 'premiumDark',
    page: 0xFF0B1120,
    pageAlt: 0xFF16213A,
    header: 0xFF1C2742,
    onHeader: 0xFFF8FAFC,
    highlight: 0xFFE7C45A,
    ribbon: 0xFF131C31,
    onRibbon: 0xFFF1F5F9,
    accent: 0xFFD4AF37,
    jarFill: 0xFF131C31,
    jarBorder: 0xFF3B4A66,
    jarLid: 0xFFD4AF37,
    onLid: 0xFF0B1120,
    ink: 0xFFF1F5F9,
    muted: 0xFF94A3B8,
    doneFill: 0xFFD4AF37,
    onDone: 0xFF0B1120,
    decor: JarDecor.sparkles,
    dark: true,
  );

  static const JarTheme minimalWhite = JarTheme(
    id: 'minimalWhite',
    page: 0xFFFFFFFF,
    pageAlt: 0xFFF6F8FB,
    header: 0xFF0F172A,
    onHeader: 0xFFFFFFFF,
    highlight: 0xFF38BDF8,
    ribbon: 0xFFF1F5F9,
    onRibbon: 0xFF0F172A,
    accent: 0xFF0F172A,
    jarFill: 0xFFFFFFFF,
    jarBorder: 0xFFCBD5E1,
    jarLid: 0xFF334155,
    onLid: 0xFFFFFFFF,
    ink: 0xFF0F172A,
    muted: 0xFF64748B,
    doneFill: 0xFF0F172A,
    onDone: 0xFFFFFFFF,
    decor: JarDecor.none,
  );

  static const JarTheme kids = JarTheme(
    id: 'kids',
    page: 0xFFFFF8E7,
    pageAlt: 0xFFFFE9C2,
    header: 0xFFFF8A3D,
    onHeader: 0xFFFFFFFF,
    highlight: 0xFFFFE14D,
    ribbon: 0xFFFFFFFF,
    onRibbon: 0xFF3B2412,
    accent: 0xFF7C3AED,
    jarFill: 0xFFFFFFFF,
    jarBorder: 0xFFFFC56B,
    jarLid: 0xFF22C55E,
    onLid: 0xFFFFFFFF,
    ink: 0xFF3B2412,
    muted: 0xFF8A6B4E,
    doneFill: 0xFF22C55E,
    onDone: 0xFFFFFFFF,
    decor: JarDecor.coins,
  );

  /// Soft and feminine: blush pages, pastel-pink title and lids, deep
  /// rose numbers and little hearts.
  static const JarTheme pink = JarTheme(
    id: 'pink',
    page: 0xFFFFF7FA,
    pageAlt: 0xFFFDE4EE,
    header: 0xFFF8B4CF,
    onHeader: 0xFF2A0B1B,
    highlight: 0xFFC2185B,
    ribbon: 0xFFFDE2EC,
    onRibbon: 0xFF2A0B1B,
    accent: 0xFFE84D8A,
    jarFill: 0xFFFFFFFF,
    jarBorder: 0xFFF5B8CF,
    jarLid: 0xFFF8A5C6,
    onLid: 0xFF3D1024,
    ink: 0xFF2A0B1B,
    muted: 0xFF9A6178,
    doneFill: 0xFFE84D8A,
    onDone: 0xFFFFFFFF,
  );

  static const JarTheme greenGrowth = JarTheme(
    id: 'greenGrowth',
    page: 0xFFF3FBF6,
    pageAlt: 0xFFDDF3E5,
    header: 0xFF15803D,
    onHeader: 0xFFFFFFFF,
    highlight: 0xFFFDE047,
    ribbon: 0xFFFFFFFF,
    onRibbon: 0xFF0D2818,
    accent: 0xFF16A34A,
    jarFill: 0xFFFFFFFF,
    jarBorder: 0xFF9AD9B0,
    jarLid: 0xFF15803D,
    onLid: 0xFFFFFFFF,
    ink: 0xFF0D2818,
    muted: 0xFF5B7A66,
    doneFill: 0xFF16A34A,
    onDone: 0xFFFFFFFF,
    decor: JarDecor.sparkles,
  );

  /// The house style: deep navy, the brand blue and a gold highlight.
  static const JarTheme dgotix = JarTheme(
    id: 'dgotix',
    page: 0xFFF7F9FC,
    pageAlt: 0xFFE4ECF8,
    header: 0xFF0B1B3F,
    onHeader: 0xFFFFFFFF,
    highlight: 0xFFFFC21A,
    ribbon: 0xFFFFFFFF,
    onRibbon: 0xFF0B1B3F,
    accent: 0xFF1680F7,
    jarFill: 0xFFFFFFFF,
    jarBorder: 0xFFB8CCEA,
    jarLid: 0xFF0B1B3F,
    onLid: 0xFFFFFFFF,
    ink: 0xFF0B1B3F,
    muted: 0xFF5E6E8C,
    doneFill: 0xFF1680F7,
    onDone: 0xFFFFFFFF,
    decor: JarDecor.sparkles,
  );

  static const List<JarTheme> all = <JarTheme>[
    classicBlue,
    premiumDark,
    minimalWhite,
    kids,
    pink,
    greenGrowth,
    dgotix,
  ];

  /// Colours a user can give any template.
  static const List<int> accents = <int>[
    0xFF1D4ED8, // blue
    0xFF0EA5E9, // sky
    0xFF0D9488, // teal
    0xFF16A34A, // green
    0xFFCA8A04, // gold
    0xFFF97316, // orange
    0xFFDC2626, // red
    0xFFE84D8A, // pink
    0xFF7C3AED, // purple
    0xFF0B1B3F, // navy
  ];

  static JarTheme byId(String id) => all
      .firstWhere((JarTheme t) => t.id == id, orElse: () => classicBlue);

  /// The theme a card is drawn with: its template, in its own colour.
  static JarTheme resolve(String id, int? accent) {
    final JarTheme t = byId(id);
    return accent == null ? t : t.withAccent(accent);
  }
}

import 'package:flutter/foundation.dart';

/// The look of a printable savings card: colours only (ARGB), so the screen
/// preview and the PDF draw from the same values. A theme never changes the
/// card's data or amounts.
@immutable
class JarTheme {
  const JarTheme({
    required this.id,
    required this.page,
    required this.header,
    required this.onHeader,
    required this.accent,
    required this.jarFill,
    required this.jarBorder,
    required this.jarLid,
    required this.ink,
    required this.muted,
    required this.doneFill,
    required this.onDone,
    this.dark = false,
  });

  final String id;

  /// The page background.
  final int page;

  /// The title band and its text.
  final int header;
  final int onHeader;

  /// Progress bar, target badge, small highlights.
  final int accent;

  /// A jar still to save.
  final int jarFill;
  final int jarBorder;
  final int jarLid;

  /// Numbers and labels.
  final int ink;
  final int muted;

  /// A saved jar and the tick on it.
  final int doneFill;
  final int onDone;

  /// Light text on a dark page.
  final bool dark;
}

abstract final class JarThemes {
  static const JarTheme classicBlue = JarTheme(
    id: 'classicBlue',
    page: 0xFFF4F8FF,
    header: 0xFF1680F7,
    onHeader: 0xFFFFFFFF,
    accent: 0xFF1680F7,
    jarFill: 0xFFFFFFFF,
    jarBorder: 0xFF9CC6FB,
    jarLid: 0xFF1680F7,
    ink: 0xFF0F172A,
    muted: 0xFF64748B,
    doneFill: 0xFF1680F7,
    onDone: 0xFFFFFFFF,
  );

  static const JarTheme premiumDark = JarTheme(
    id: 'premiumDark',
    page: 0xFF0B1120,
    header: 0xFF111A2E,
    onHeader: 0xFFF8FAFC,
    accent: 0xFFD4AF37,
    jarFill: 0xFF131C31,
    jarBorder: 0xFF334155,
    jarLid: 0xFFD4AF37,
    ink: 0xFFF1F5F9,
    muted: 0xFF94A3B8,
    doneFill: 0xFFD4AF37,
    onDone: 0xFF0B1120,
    dark: true,
  );

  static const JarTheme minimalWhite = JarTheme(
    id: 'minimalWhite',
    page: 0xFFFFFFFF,
    header: 0xFFFFFFFF,
    onHeader: 0xFF0F172A,
    accent: 0xFF0F172A,
    jarFill: 0xFFFFFFFF,
    jarBorder: 0xFFCBD5E1,
    jarLid: 0xFF94A3B8,
    ink: 0xFF0F172A,
    muted: 0xFF64748B,
    doneFill: 0xFF0F172A,
    onDone: 0xFFFFFFFF,
  );

  static const JarTheme kids = JarTheme(
    id: 'kids',
    page: 0xFFFFF8E7,
    header: 0xFFFF8A3D,
    onHeader: 0xFFFFFFFF,
    accent: 0xFF7C3AED,
    jarFill: 0xFFFFFFFF,
    jarBorder: 0xFFFFC56B,
    jarLid: 0xFF22C55E,
    ink: 0xFF3B2412,
    muted: 0xFF8A6B4E,
    doneFill: 0xFF22C55E,
    onDone: 0xFFFFFFFF,
  );

  static const JarTheme pink = JarTheme(
    id: 'pink',
    page: 0xFFFFF5F8,
    header: 0xFFE84D8A,
    onHeader: 0xFFFFFFFF,
    accent: 0xFFE84D8A,
    jarFill: 0xFFFFFFFF,
    jarBorder: 0xFFF8B4CD,
    jarLid: 0xFFE84D8A,
    ink: 0xFF3D1024,
    muted: 0xFF9A6178,
    doneFill: 0xFFE84D8A,
    onDone: 0xFFFFFFFF,
  );

  static const JarTheme greenGrowth = JarTheme(
    id: 'greenGrowth',
    page: 0xFFF3FBF6,
    header: 0xFF15803D,
    onHeader: 0xFFFFFFFF,
    accent: 0xFF16A34A,
    jarFill: 0xFFFFFFFF,
    jarBorder: 0xFF9AD9B0,
    jarLid: 0xFF15803D,
    ink: 0xFF0D2818,
    muted: 0xFF5B7A66,
    doneFill: 0xFF16A34A,
    onDone: 0xFFFFFFFF,
  );

  /// The house style: deep navy with the brand blue.
  static const JarTheme dgotix = JarTheme(
    id: 'dgotix',
    page: 0xFFF7F9FC,
    header: 0xFF0B1B3F,
    onHeader: 0xFFFFFFFF,
    accent: 0xFF1680F7,
    jarFill: 0xFFFFFFFF,
    jarBorder: 0xFFB8CCEA,
    jarLid: 0xFF0B1B3F,
    ink: 0xFF0B1B3F,
    muted: 0xFF5E6E8C,
    doneFill: 0xFF0B1B3F,
    onDone: 0xFFFFFFFF,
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

  static JarTheme byId(String id) => all
      .firstWhere((JarTheme t) => t.id == id, orElse: () => classicBlue);
}

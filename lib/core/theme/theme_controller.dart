import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';

/// Controls the active [ThemeMode] and persists it per viewer.
///
/// Until the user picks one, the app follows the phone's own light/dark
/// setting ([ThemeMode.system]). The choice is stored
/// in shared_preferences — a per-viewer convenience, never financial data — and
/// every read/write is guarded so a storage failure can never break the app.
/// The colours of the light theme: Classic (free) or a Pro theme.
enum AppThemeStyle { classic, beige, aurora, blush, emerald }

/// The themes people can choose now. Emerald Night and Royal Aurora come later
/// (owner's plan: about six months and a year after the launch).
const List<AppThemeStyle> launchedThemeStyles = <AppThemeStyle>[
  AppThemeStyle.classic,
  AppThemeStyle.beige,
  AppThemeStyle.blush,
];

/// The themes this build offers.
const List<AppThemeStyle> availableThemeStyles =
    AppEnv.allProThemes ? AppThemeStyle.values : launchedThemeStyles;

/// Whether a theme is one of the dark Pro themes (Emerald Night, Royal
/// Aurora): choosing it switches the app to the dark mode.
bool isDarkProTheme(AppThemeStyle style) =>
    style == AppThemeStyle.emerald || style == AppThemeStyle.aurora;

/// The colours a theme shows, as app.dart builds it: Emerald Night and Royal
/// Aurora are the dark Pro themes (their light side stays classic), the
/// others are light.
DsColors themeColors(AppThemeStyle style, {required bool dark}) => dark
    ? switch (style) {
        AppThemeStyle.emerald => DsColors.emerald,
        AppThemeStyle.aurora => DsColors.aurora,
        _ => DsColors.dark,
      }
    : switch (style) {
        AppThemeStyle.beige => DsColors.beige,
        AppThemeStyle.blush => DsColors.blush,
        _ => DsColors.light,
      };

/// The chosen light-theme colours (see AppEnv.proThemes). Stored on the
/// device only.
final themeStyleProvider =
    NotifierProvider<ThemeStyleController, AppThemeStyle>(
        ThemeStyleController.new);

class ThemeStyleController extends Notifier<AppThemeStyle> {
  static const String _key = 'sb_theme_style';

  /// The earlier on/off setting for beige.
  static const String _oldKey = 'sb_theme_calm';

  @override
  AppThemeStyle build() {
    _load();
    return AppThemeStyle.classic;
  }

  Future<void> _load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? stored = prefs.getString(_key);
      // Themes that were replaced: Pomegranate is now Blush, Black Gold is
      // now Emerald Night.
      final String? name = switch (stored) {
        'pomegranate' => AppThemeStyle.blush.name,
        'black' => AppThemeStyle.emerald.name,
        'sage' => AppThemeStyle.aurora.name,
        _ => stored,
      };
      if (name != null) {
        state = availableThemeStyles.firstWhere(
            (AppThemeStyle s) => s.name == name,
            orElse: () => AppThemeStyle.classic);
      } else if (prefs.getBool(_oldKey) ?? false) {
        state = AppThemeStyle.beige;
      }
    } catch (_) {
      // Keep the default.
    }
  }

  Future<void> set(AppThemeStyle style) async {
    state = style;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, style.name);
      await prefs.remove(_oldKey);
    } catch (_) {
      // Non-fatal.
    }
  }
}

final themeModeProvider =
    NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

class ThemeModeController extends Notifier<ThemeMode> {
  static const String _key = 'sb_theme_mode';

  @override
  ThemeMode build() {
    _load();
    // Nothing chosen yet: dark or light as the phone is.
    return ThemeMode.system;
  }

  Future<void> _load() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_key);
      if (raw != null) state = _parse(raw);
    } catch (_) {
      // Ignore — keep the default. Storage is optional.
    }
  }

  /// The other mode from the one shown. While following the phone, "shown"
  /// is the phone's own setting.
  Future<void> toggle() {
    final bool dark = switch (state) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark,
    };
    return set(dark ? ThemeMode.light : ThemeMode.dark);
  }

  Future<void> set(ThemeMode mode) async {
    state = mode;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, mode.name);
    } catch (_) {
      // Non-fatal.
    }
  }

  ThemeMode _parse(String raw) => switch (raw) {
        'light' => ThemeMode.light,
        'system' => ThemeMode.system,
        _ => ThemeMode.dark,
      };
}

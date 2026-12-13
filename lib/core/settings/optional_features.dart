import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Features each user turns on only if they want them (Settings → Features).
/// Hidden means out of the menu, search, Home and the bell; nothing is
/// deleted: the data stays, syncs and is backed up, and turning a feature
/// back on shows it as it was.
enum OptionalFeature {
  /// Daret / rotating savings group.
  daret,

  /// Sadaqah (or giving) planner.
  giving,

  /// Season budgets (Ramadan, Eid, back to school…).
  seasons,

  /// Gold, silver and other metals kept as savings.
  metals,

  /// Crypto holdings.
  crypto,

  /// The weekly summary in the bell.
  weeklyDigest,
}

abstract final class OptionalFeatures {
  static const String _key = 'sb_optional_features';

  /// On for a new user: the holdings (in a folded part of the menu).
  static const Set<OptionalFeature> defaults = <OptionalFeature>{
    OptionalFeature.metals,
    OptionalFeature.crypto,
  };

  static final ValueNotifier<Set<OptionalFeature>> enabled =
      ValueNotifier<Set<OptionalFeature>>(defaults);

  static bool isOn(OptionalFeature f) => enabled.value.contains(f);

  /// Read once at start, before the first frame.
  static Future<void> load() async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      final List<String>? saved = p.getStringList(_key);
      if (saved == null) return;
      enabled.value = <OptionalFeature>{
        for (final OptionalFeature f in OptionalFeature.values)
          if (saved.contains(f.name)) f,
      };
    } catch (_) {
      // Keep the defaults.
    }
  }

  static int _writes = 0;

  /// Turns [f] on or off. The screens follow at once; the choice is saved
  /// right after (only the last of several quick taps is kept).
  static Future<void> set(OptionalFeature f, bool on) async {
    enabled.value = <OptionalFeature>{
      ...enabled.value.where((OptionalFeature x) => x != f),
      if (on) f,
    };
    final int write = ++_writes;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      if (write != _writes) return;
      await p.setStringList(
          _key, <String>[for (final OptionalFeature x in enabled.value) x.name]);
    } catch (_) {
      // Non-fatal: the screens already follow the choice.
    }
  }
}

/// [OptionalFeatures.enabled] for providers that depend on it.
final optionalFeaturesProvider = Provider<Set<OptionalFeature>>((ref) {
  void changed() => ref.invalidateSelf();
  OptionalFeatures.enabled.addListener(changed);
  ref.onDispose(() => OptionalFeatures.enabled.removeListener(changed));
  return OptionalFeatures.enabled.value;
});

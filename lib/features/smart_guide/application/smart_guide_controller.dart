import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/features/smart_guide/domain/smart_guide.dart';

/// The SmartGuide tour: which step is on screen, and whether this device has
/// finished or skipped it. Only that flag is saved, on the device (like the
/// theme or the language), never on the account: signing in, signing up or a
/// subscription have nothing to do with it.
final smartGuideProvider =
    NotifierProvider<SmartGuideController, SmartGuideState>(
        SmartGuideController.new);

class SmartGuideController extends Notifier<SmartGuideState> {
  /// Device-wide preference key (not per account, see [AccountKeys]).
  static const String prefsKey = 'sb_smart_guide_done';

  @override
  SmartGuideState build() {
    _load();
    return const SmartGuideState();
  }

  Future<void> _load() async {
    bool done = false;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      done = p.getBool(prefsKey) ?? false;
    } catch (_) {
      // Storage unavailable: offer the tour (it can be skipped).
    }
    state = state.copyWith(loaded: true, done: state.done || done);
  }

  int get _last => kSmartGuideSteps.length - 1;

  /// Runs the tour from the first step (also from Settings, after it was
  /// finished).
  void start() => state = state.copyWith(loaded: true, index: () => 0);

  void next() {
    final int? i = state.index;
    if (i == null) return;
    if (i >= _last) {
      finish();
    } else {
      state = state.copyWith(index: () => i + 1);
    }
  }

  void back() {
    final int? i = state.index;
    if (i == null || i == 0) return;
    state = state.copyWith(index: () => i - 1);
  }

  /// Leaves the tour before its end; it is not offered again on its own.
  void skip() => finish();

  void finish() {
    state = state.copyWith(done: true, index: () => null);
    _save();
  }

  /// Someone who is not new (records already here): no tour, quietly.
  void markNotNew() {
    if (state.done) return;
    state = state.copyWith(done: true);
    _save();
  }

  Future<void> _save() async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setBool(prefsKey, true);
    } catch (_) {
      // Non-fatal: at worst the tour is offered once more.
    }
  }
}

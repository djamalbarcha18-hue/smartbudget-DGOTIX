import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/notifications/application/notifications_controller.dart';
import 'package:smartbudget/features/notifications/domain/notification_feed.dart';

/// Events the user hid from the dashboard's Smart Focus, per account, on the
/// device only (no server calls). The ids are the bell's own, which carry
/// their date or month, so a hidden event comes back when its situation
/// renews (a new due date, a new month) — never the same one on every open.
/// `null` until loaded.
final focusHiddenProvider =
    NotifierProvider<FocusHiddenController, Set<String>?>(
        FocusHiddenController.new);

class FocusHiddenController extends Notifier<Set<String>?> {
  late String _key;

  @override
  Set<String>? build() {
    final String userId = ref.watch(authControllerProvider).user?.id ?? 'guest';
    _key = 'sb_focus_hidden_$userId';
    _load();
    return null;
  }

  Future<void> _load() async {
    Set<String> hidden = <String>{};
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      hidden = (p.getStringList(_key) ?? const <String>[]).toSet();
    } catch (_) {
      // Unavailable storage: nothing hidden.
    }
    state ??= hidden;
  }

  /// Hides [id], keeping only ids still in the bell so the list never grows.
  Future<void> hide(String id) async {
    final Set<String> active = <String>{
      for (final FeedItem f in ref.read(notificationsProvider)) f.id,
    };
    final Set<String> next = <String>{
      ...?state?.where(active.contains),
      id,
    };
    state = next;
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setStringList(_key, next.toList());
    } catch (_) {
      // Non-fatal: hidden for this session.
    }
  }
}

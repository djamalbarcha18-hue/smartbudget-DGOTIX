import 'package:flutter/foundation.dart';

/// What a notification is about. Each kind has its own soft colour and icon
/// (see `AppNotificationCard`).
enum NotifyType { success, error, warning, info }

/// An optional button on a notification («Undo», «Sign out»…).
@immutable
class NotifyAction {
  const NotifyAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;
}

/// One in-app notification, as handed to the [AppNotificationHost].
@immutable
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.message,
    required this.duration,
    this.title,
    this.action,
  });

  final int id;
  final NotifyType type;
  final String message;
  final String? title;
  final Duration duration;
  final NotifyAction? action;

  /// Same words and kind: shown again, it only restarts the timer.
  bool sameContentAs(AppNotification other) =>
      type == other.type &&
      message == other.message &&
      title == other.title &&
      action?.label == other.action?.label;
}

/// The app's single notification manager: every page reports success,
/// errors, warnings and information through it (never through a
/// SnackBar), and `AppNotificationHost` at the root of the app shows them.
///
/// No BuildContext is needed, so it is safe after an `await`:
///
/// ```dart
/// AppNotify.success(l.backupDone);
/// AppNotify.error(l.importFailed);
/// AppNotify.info(l.inviteCopied);
/// AppNotify.success(msg, action: NotifyAction(label: l.undo, onPressed: undo));
/// ```
///
/// One notification is on screen at a time: a new one takes the place of
/// the current one, and the same message again just stays a little longer.
abstract final class AppNotify {
  /// How long a notification stays (it can be closed sooner by hand).
  static const Duration defaultDuration = Duration(seconds: 3);

  /// A notification with a button stays longer, so it can be pressed.
  static const Duration actionDuration = Duration(seconds: 5);

  /// The notification to show now (null: none). Read by the host.
  static final ValueNotifier<AppNotification?> current =
      ValueNotifier<AppNotification?>(null);

  static int _seq = 0;
  static AppNotification? _last;

  /// The most recent notification asked for, even if already gone (tests).
  static AppNotification? get last => _last;

  static void show(
    String message, {
    NotifyType type = NotifyType.info,
    String? title,
    Duration? duration,
    NotifyAction? action,
  }) {
    final String text = message.trim();
    if (text.isEmpty) return;
    final AppNotification n = AppNotification(
      id: ++_seq,
      type: type,
      message: text,
      title: title,
      action: action,
      duration: duration ??
          (action != null ? actionDuration : defaultDuration),
    );
    _last = n;
    current.value = n;
  }

  static void success(String message,
          {String? title, Duration? duration, NotifyAction? action}) =>
      show(message,
          type: NotifyType.success,
          title: title,
          duration: duration,
          action: action);

  static void error(String message,
          {String? title, Duration? duration, NotifyAction? action}) =>
      show(message,
          type: NotifyType.error,
          title: title,
          duration: duration,
          action: action);

  static void warning(String message,
          {String? title, Duration? duration, NotifyAction? action}) =>
      show(message,
          type: NotifyType.warning,
          title: title,
          duration: duration,
          action: action);

  static void info(String message,
          {String? title, Duration? duration, NotifyAction? action}) =>
      show(message,
          type: NotifyType.info,
          title: title,
          duration: duration,
          action: action);

  /// Closes the notification with [id] (or whichever is showing).
  static void dismiss([int? id]) {
    final AppNotification? now = current.value;
    if (now == null) return;
    if (id == null || now.id == id) current.value = null;
  }

  /// Clears everything (e.g. tests, signing out).
  @visibleForTesting
  static void reset() {
    current.value = null;
    _last = null;
  }
}

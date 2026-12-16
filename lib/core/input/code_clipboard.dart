import 'package:flutter/services.dart';

/// Reads a one-time code (emailed or from an authenticator app) from the
/// clipboard: its digits only, at most [maxLength]. Empty when the clipboard
/// holds no digits or the browser refuses to share it.
///
/// For the paste buttons beside code fields: on some phones the keyboard
/// opening moves the field and closes the long-press paste menu.
abstract final class CodeClipboard {
  static Future<String> digits({int maxLength = 6}) async {
    try {
      final ClipboardData? d = await Clipboard.getData(Clipboard.kTextPlain);
      final String all = (d?.text ?? '').replaceAll(RegExp(r'[^0-9]'), '');
      return all.length > maxLength ? all.substring(0, maxLength) : all;
    } catch (_) {
      return '';
    }
  }
}

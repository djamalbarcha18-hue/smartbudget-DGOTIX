import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Remembers that a password-reset code was just emailed, so the code screen
/// comes back when the user returns from their mail app.
///
/// On low-memory phones (a Redmi 9A, say) Android often closes the app while
/// the user is in Gmail copying the code; without this the app restarted on
/// the sign-in screen and the code step was lost.
///
/// Only the email address and the time are kept, never the code or a
/// password. The entry lasts as long as the code does (Supabase › Email OTP
/// expiration: 900 s).
class PendingReset {
  PendingReset._();

  static const String _key = 'sb_pending_reset';
  static const Duration ttl = Duration(minutes: 15);

  static Future<void> save(String email, {DateTime? now}) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _key,
          jsonEncode(<String, Object>{
            'email': email.trim(),
            'at': (now ?? DateTime.now()).millisecondsSinceEpoch,
          }));
    } catch (_) {
      // Best effort: without it the user just asks for the code again.
    }
  }

  /// The email a code was sent to in the last [ttl], or null.
  static Future<String?> load({DateTime? now}) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_key);
      if (raw == null) return null;
      final Map<String, dynamic> m = jsonDecode(raw) as Map<String, dynamic>;
      final String email = (m['email'] as String? ?? '').trim();
      final DateTime at =
          DateTime.fromMillisecondsSinceEpoch((m['at'] as num?)?.toInt() ?? 0);
      final Duration age = (now ?? DateTime.now()).difference(at);
      if (email.isEmpty || age.isNegative || age > ttl) {
        await prefs.remove(_key);
        return null;
      }
      return email;
    } catch (_) {
      return null;
    }
  }

  static Future<void> clear() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }
}

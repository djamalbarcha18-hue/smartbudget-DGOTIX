import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:smartbudget/core/money/centimes.dart';
import 'package:smartbudget/core/settings/optional_features.dart';
import 'package:smartbudget/core/settings/islamic_features.dart';
import 'package:smartbudget/features/daret/application/daret_import.dart';
import 'package:smartbudget/app.dart';
import 'package:smartbudget/core/app_restart.dart';
import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/features/referrals/application/referral_claim.dart';
import 'package:smartbudget/features/referrals/data/referral_service.dart';
import 'package:smartbudget/core/errors/app_error_view.dart';
import 'package:smartbudget/core/l10n/latin_digits.dart';
import 'package:smartbudget/core/storage/legacy_cleanup.dart';
import 'package:smartbudget/core/storage/persistent_storage.dart';
import 'package:smartbudget/core/storage/record_lists_setup.dart';
import 'package:smartbudget/core/storage/save_health.dart';
import 'package:smartbudget/core/storage/unload_guard.dart';
import 'package:smartbudget/core/time/network_time.dart';
import 'package:smartbudget/core/errors/error_reporter.dart';
import 'package:smartbudget/features/app_lock/application/app_lock_controller.dart';
import 'package:smartbudget/features/app_lock/data/lock_store.dart';
import 'package:smartbudget/features/app_lock/domain/lock_config.dart';
import 'package:smartbudget/features/reminders/data/reminder_notifications.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Last-resort handlers: an uncaught error is noted (and, once the owner
  // turns reports on, counted anonymously), never silently lost.
  installErrorHandlers(ErrorReporter(send: defaultErrorSender()));

  // A part of the screen that fails to draw shows a short line and a way
  // home, not the plain grey box that left the app looking stuck. (While
  // developing, Flutter's own error screen stays, with the details.)
  if (!kDebugMode) {
    ErrorWidget.builder =
        (FlutterErrorDetails details) => AppErrorView(details: details);
  }

  // Every date (including the Arabic date picker) uses Latin digits 0-9.
  LatinDigits.enforce();

  // Draw under the status and navigation bars on every Android version, as
  // Android 15 does anyway; the shell keeps the content clear of them.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge).ignore();
  }

  // Production backend is initialized ONLY when configured. With no credentials
  // the app runs entirely on the local dev backend (fake), so the free web demo
  // works with zero setup.
  if (AppEnv.hasSupabase) {
    await Supabase.initialize(
      url: AppEnv.supabaseUrl,
      // The key itself is unchanged (it is already an sb_publishable_ one);
      // only the parameter was renamed. AppEnv keeps the SUPABASE_ANON_KEY
      // define so no workflow or repository secret has to be renamed.
      publishableKey: AppEnv.supabaseAnonKey,
    );
  }

  // An invite link carries its code in the address; note it now, long before
  // there is an account to attach it to.
  const ReferralClaim(ReferralService()).remember(Uri.base).ignore();
  // The same for a daret a member shared by link.
  DaretPending.remember(Uri.base).ignore();

  // Notes a tap on the daily reminder that opened the app.
  if (ReminderNotifications.supported) {
    ReminderNotifications.instance.init().ignore();
  }

  AppRestart.register(_start);
  await _start();
}

/// Everything that must run again when the app restarts after its local data
/// was erased (mobile has no page reload): a fresh [ProviderScope] (new key),
/// the lock read again.
Future<void> _start() async {
  // Correct "now" against world time before the first screen, so the current
  // month and due dates are right even when the device clock is wrong. Capped
  // so a slow or offline start is never held up (the clock then falls back to
  // device time and re-syncs later).
  await NetworkTime()
      .sync()
      .timeout(const Duration(milliseconds: 1500), onTimeout: () => false);

  // Financial data lives in the browser's storage: ask the browser not to
  // evict it under storage pressure. Fire-and-forget — never blocks startup.
  requestPersistentStorage().ignore();

  // Licenses of the fonts bundled for offline use (assets/google_fonts).
  LicenseRegistry.addLicense(() async* {
    for (final String f in <String>['Inter', 'NotoNaskhArabic']) {
      yield LicenseEntryWithLineBreaks(<String>[f],
          await rootBundle.loadString('assets/google_fonts/OFL-$f.txt'));
    }
    // The app's typeface.
    yield LicenseEntryWithLineBreaks(<String>['IBM Plex'],
        await rootBundle.loadString('assets/fonts/OFL-IBMPlex.txt'));
    // The Arabic greetings on the Ramadan and Eid cards.
    yield LicenseEntryWithLineBreaks(<String>['Aref Ruqaa'],
        await rootBundle.loadString('assets/fonts/ruqaa/OFL-ArefRuqaa.txt'));
    // The trip item icons in SbIcons are Lucide's.
    yield LicenseEntryWithLineBreaks(<String>['Lucide'],
        await rootBundle.loadString('assets/fonts/LICENSE-Lucide.txt'));
  });

  // Erase personal AI keys saved by earlier versions (no longer supported).
  removeRetiredLocalData().ignore();

  // On the web, warn before leaving while some changes couldn't be stored.
  guardUnload(() => SaveHealth.failing.value);

  // Where the user's lists are kept (the device database is behind
  // INDEXED_DB; docs/LOCAL_DATABASE.md). Before any of them is read.
  await chooseRecordLists();

  // "Show Islamic features": read before the first frame so the menu never
  // flickers.
  await IslamicFeatures.load();
  await OptionalFeatures.load();
  await Centimes.load();

  // Read before the first frame so a locked app never shows its content.
  final LockConfig lock = await LockStore.load();
  final LockAttempts lockAttempts = await LockStore.loadAttempts();

  runApp(
    ProviderScope(
      key: UniqueKey(),
      overrides: <Override>[
        initialLockConfigProvider.overrideWithValue(lock),
        initialLockAttemptsProvider.overrideWithValue(lockAttempts),
      ],
      child: const SmartBudgetApp(),
    ),
  );
}

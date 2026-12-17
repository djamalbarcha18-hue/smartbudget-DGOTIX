import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/features/sadaqah/application/sadaqah_controller.dart';
import 'package:smartbudget/features/referrals/presentation/referral_celebration.dart';
import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/features/referrals/application/referral_claim.dart';
import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/localization/fallback_localizations.dart';
import 'package:smartbudget/core/localization/locale_controller.dart';
import 'package:smartbudget/core/router/app_router.dart';
import 'package:smartbudget/core/money/number_style.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/settings/number_style_controller.dart';
import 'package:smartbudget/core/theme/theme_controller.dart';
import 'package:smartbudget/core/theme/theme_reveal.dart';
import 'package:smartbudget/core/time/clock_sync_controller.dart';
import 'package:smartbudget/design_system/notifications/app_notification_host.dart';
import 'package:smartbudget/design_system/theme/ds_readable.dart';
import 'package:smartbudget/design_system/theme/ds_theme.dart';
import 'package:smartbudget/features/app_lock/presentation/app_lock_gate.dart';
import 'package:smartbudget/features/billing/application/entitlement_controller.dart';
import 'package:smartbudget/features/privacy/presentation/money_privacy_host.dart';
import 'package:smartbudget/features/reminders/application/reminder_controller.dart';
import 'package:smartbudget/features/settings/presentation/language_picker.dart';
import 'package:smartbudget/features/shell/offline_banner.dart';
import 'package:smartbudget/features/shell/save_problem_banner.dart';
import 'package:smartbudget/features/sync/application/sync_controller.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/shell/trial_reminder_banner.dart';
import 'package:smartbudget/features/shell/update_banner.dart';
import 'package:smartbudget/features/wallets/application/wallets_controller.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Single router instance for the app lifetime (auth-guarded).
final _routerProvider = Provider<GoRouter>((ref) => buildRouter(ref));

/// Root widget. Wires theme (dark/light, no reload), locale (RTL/LTR
/// flips automatically), and routing. Business logic lives in features, never
/// here.
class SmartBudgetApp extends ConsumerWidget {
  const SmartBudgetApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeMode themeMode = ref.watch(themeModeProvider);
    final AppThemeStyle style = AppEnv.proThemes
        ? ref.watch(themeStyleProvider)
        : AppThemeStyle.classic;
    final Locale locale = ref.watch(localeProvider);
    final AppLang lang = AppLang.fromCode(locale.languageCode);
    final GoRouter router = ref.watch(_routerProvider);
    // Keeps the periodic world-time sync running for the app's lifetime.
    ref.listen(clockSyncProvider, (_, __) {});
    // Gives older foreign-currency transactions their base-currency value.
    ref.listen(baseValueBackfillProvider, (_, __) {});
    // Converts budgets set in an earlier base currency.
    ref.listen(budgetCurrencyBackfillProvider, (_, __) {});
    // Moves the screens to the new month when one starts while open.
    ref.listen(periodFollowerProvider, (_, __) {});
    // Keeps this device and the account's cloud copy in step.
    ref.listen(syncControllerProvider, (_, __) {});
    // Re-reads the plan from the server when the app comes back into view.
    ref.listen(entitlementRefreshProvider, (_, __) {});
    // Attaches a waiting invite to the account that just signed in.
    ref.listen(referralRedeemProvider, (_, __) {});
    // Until the user picks a base currency, it follows the language (Turkish
    // shows lira, Malay ringgit…); the first transaction settles it.
    ref.listen(localeProvider, (Locale? prev, Locale next) {
      if (prev?.languageCode != next.languageCode) {
        ref
            .read(baseCurrencyProvider.notifier)
            .followLanguage(AppLang.fromCode(next.languageCode));
      }
    });
    // Amounts follow the number style chosen in Settings.
    ref.listen(
        numberStyleProvider, (_, NumberStyle next) => applyNumberStyle(next));
    // The daily reminder (Android): scheduled again whenever its plan changes
    // (settings, language, or something recorded today).
    ref.listen(reminderPlanProvider, (_, ReminderPlan? next) {
      if (next != null) applyReminderPlan(next).ignore();
    });
    // The Sadaqah Planner's reminders (Android, only once the user turns
    // them on): scheduled again when the planner, the language or the
    // "Islamic features" choice changes.
    ref.listen(sadaqahPlanProvider, (_, SadaqahPlan? next) {
      if (next != null) applySadaqahPlan(next);
    });
    ref.listen(transactionsProvider, (_, AsyncValue<List<Transaction>> next) {
      if (next.valueOrNull?.isNotEmpty ?? false) {
        ref.read(baseCurrencyProvider.notifier).keep().ignore();
      }
    });

    return MaterialApp.router(
      title: '${AppConfig.appName} — by ${AppConfig.parentBrand}',
      debugShowCheckedModeBanner: false,
      // Urdu swaps the font family (DsTypography), so the theme follows the
      // language.
      theme: switch (style) {
        AppThemeStyle.classic => DsTheme.light(lang: lang),
        AppThemeStyle.beige => DsTheme.beige(lang: lang),
        AppThemeStyle.blush => DsTheme.blush(lang: lang),
        // The dark Pro themes: the light theme stays classic.
        AppThemeStyle.emerald ||
        AppThemeStyle.aurora =>
          DsTheme.light(lang: lang),
      },
      darkTheme: switch (style) {
        AppThemeStyle.emerald => DsTheme.emerald(lang: lang),
        AppThemeStyle.aurora => DsTheme.aurora(lang: lang),
        _ => DsTheme.dark(lang: lang),
      },
      themeMode: themeMode,
      // Theme changes are shown by ThemeReveal; a lerp under it would show
      // half-mixed colours as the circle passes.
      themeAnimationDuration: Duration.zero,
      locale: locale,
      supportedLocales: SupportedLocales.all,
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        ...AppLocalizations.localizationsDelegates,
        ...fallbackLocalizationsDelegates,
      ],
      routerConfig: router,
      builder: (BuildContext context, Widget? child) =>
          AnnotatedRegion<SystemUiOverlayStyle>(
        value: _systemBars(Theme.of(context).brightness),
        // Larger text and icons on a phone (tablets and desktops unchanged).
        child: DsReadable(
            child: ThemeRevealHost(
          child: LanguageSwitchCurtain(
            child: AppLockGate(
                // In-app notifications (AppNotify), inside the lock so
                // nothing shows over the lock screen.
                child: AppNotificationHost(
                    child: MoneyPrivacyHost(
                    child: OfflineBanner(
                        child: SaveProblemBanner(
                            child: ReferralCelebration(
                                router: router,
                                child: TrialReminderBanner(
                                    router: router,
                                    child: UpdateBanner(
                                        child: child ??
                                            const SizedBox.shrink())))))))),
          ),
        )),
      ),
    );
  }

  /// Clear status and navigation bars over the app's own background (Android
  /// draws apps edge to edge), with icons that read on the current theme.
  static SystemUiOverlayStyle _systemBars(Brightness theme) {
    final Brightness icons =
        theme == Brightness.dark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: icons,
      statusBarBrightness: theme, // iOS
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: icons,
      systemNavigationBarContrastEnforced: false,
    );
  }
}

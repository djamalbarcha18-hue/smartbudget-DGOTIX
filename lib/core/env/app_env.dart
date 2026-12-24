import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;

/// Compile-time environment configuration.
///
/// Secrets are NEVER hardcoded or committed. They are injected at build time via
/// `--dart-define` (or `--dart-define-from-file`). When no Supabase project is
/// configured, the app falls back to a local fake backend so it runs and can be
/// tested immediately — with zero credentials.
///
/// Example:
///   flutter run -d chrome \
///     --dart-define=SUPABASE_URL=https://xxx.supabase.co \
///     --dart-define=SUPABASE_ANON_KEY=eyJ...
abstract final class AppEnv {
  static const String supabaseUrl =
      String.fromEnvironment('SUPABASE_URL', defaultValue: '');

  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');

  /// True only when a real Supabase project is configured. Drives which
  /// [AuthRepository] implementation the app binds at startup.
  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// Human-readable backend label (for diagnostics / settings screen).
  static String get backendLabel => hasSupabase ? 'Supabase' : 'Local (dev)';

  /// Public base URL of the owner's Market Intelligence proxy (a Supabase Edge
  /// Function or similar). This is NON-SECRET (a plain URL). The proxy holds the
  /// provider API keys server-side and picks the data provider — the OWNER
  /// configures the provider there, never the end user, and no key ever ships
  /// in the frontend. Injected at build time, e.g.:
  ///   --dart-define=MARKET_API_URL=https://xxx.functions.supabase.co/market-proxy
  static const String marketApiUrl =
      String.fromEnvironment('MARKET_API_URL', defaultValue: '');

  /// True when a market proxy URL is configured; drives whether the commodity
  /// categories fetch live data or render "unavailable".
  static bool get hasMarketApi => marketApiUrl.isNotEmpty;

  /// Public base URL of the owner's Parallel-market proxy (a Supabase Edge
  /// Function or similar). Like [marketApiUrl] this is NON-SECRET: the owner
  /// chooses each country's parallel-rate source server-side, and no key ships
  /// in the frontend. Injected at build time, e.g.:
  ///   --dart-define=PARALLEL_API_URL=https://xxx.functions.supabase.co/parallel-proxy
  static const String parallelApiUrl =
      String.fromEnvironment('PARALLEL_API_URL', defaultValue: '');

  /// True when a parallel-market proxy URL is configured; drives whether the
  /// country parallel rows fetch live data or render "unavailable".
  static bool get hasParallelApi => parallelApiUrl.isNotEmpty;

  /// Cloudflare Turnstile site key (public by design). When set, sign-in,
  /// sign-up and password-reset requests first pass a Turnstile check and send
  /// its token to Supabase Auth, which verifies it once CAPTCHA protection is
  /// turned on there (Authentication > Attack Protection). Empty: no check.
  static const String turnstileSiteKey =
      String.fromEnvironment('TURNSTILE_SITE_KEY', defaultValue: '');

  /// Where the check page (web/turnstile.html) is served for the Android app;
  /// the web app frames its own copy. Must be a hostname allowed for the
  /// Turnstile site key.
  static const String turnstilePageUrl = String.fromEnvironment(
      'TURNSTILE_PAGE_URL',
      defaultValue: 'https://smartbudget.dgotix.com/turnstile.html');

  /// Beta: every paid feature is unlocked for everyone (PRO limits, yearly
  /// extras) and upgrade prompts are hidden. ON while the app is in beta; turn
  /// it off when paid plans go live by building with
  ///   --dart-define=BETA_ALL_ACCESS=false
  /// (the server mirror is the BETA_ALL_ACCESS Edge Function secret).
  ///
  /// Follows the same switch in a store build: while the app is in beta the
  /// store app is open too. When the beta ends (build with
  /// `BETA_ALL_ACCESS=false`) the store app applies the free plan's limits and
  /// reads the account's plan from the server, so a subscription bought on the
  /// website works there, but it never offers or links to a payment (see
  /// [storeFreeMode]).
  /// Store-shots builds only: canned AI and receipt answers, so the real
  /// screens can be filmed without a server. Never set in a release.
  static const bool demoAi = bool.fromEnvironment('DEMO_AI');

  static const bool betaAllAccess =
      bool.fromEnvironment('BETA_ALL_ACCESS', defaultValue: true);

  /// A store build after the beta: plan limits apply, the account's plan comes
  /// from the server, and nothing in the app sells, prices or links to a
  /// payment. Google Play and the App Store only allow their own billing for
  /// digital subscriptions inside the app.
  static const bool storeFreeMode = storeBuild && !betaAllAccess;

  /// «Continue with Google» on the sign-in and sign-up pages: hidden in every
  /// build until the owner sets up Google in Supabase (docs/GOOGLE_SIGN_IN.md)
  /// and builds with `--dart-define=GOOGLE_SIGN_IN=true`.
  static const bool googleSignIn =
      bool.fromEnvironment('GOOGLE_SIGN_IN', defaultValue: false);

  /// The Google OAuth client id of the website (public, not a secret). When
  /// set, the website signs in with Google's own button on this site
  /// (web/google_signin.html) and hands the result to Supabase: Google comes
  /// back to this site, not to the Supabase address, and the consent screen
  /// can show the app's name once Google verifies it (docs/GOOGLE_SIGN_IN.md).
  /// Empty: the Supabase redirect is used.
  static const String googleWebClientId =
      String.fromEnvironment('GOOGLE_WEB_CLIENT_ID', defaultValue: '');

  /// Choosing an icon and colour for one's own categories (a Pro extra):
  /// shown in every build since Dec 2026 (the icon is picked from the name;
  /// `--dart-define=CATEGORY_ICON_PICKER=false` hides it again). The
  /// built-in category badges are always shown.
  static const bool categoryIconPicker =
      bool.fromEnvironment('CATEGORY_ICON_PICKER', defaultValue: true);

  /// The device database (IndexedDB) for the user's records on the web,
  /// instead of one localStorage text per list: off in every build until
  /// built with `--dart-define=INDEXED_DB=true` (docs/LOCAL_DATABASE.md).
  static const bool indexedDb =
      bool.fromEnvironment('INDEXED_DB', defaultValue: false);

  /// SmartTrip (trips and their expenses), still in the works: shown in
  /// debug builds and in builds made with `--dart-define=SMART_TRIP=true`,
  /// hidden in every published build until it launches.
  static const bool smartTrip =
      kDebugMode || bool.fromEnvironment('SMART_TRIP', defaultValue: false);

  /// The day the Ramadan and seasonal parts take for today (yyyy-MM-dd), to
  /// look at them out of season in the owner's preview:
  /// `--dart-define=RAMADAN_TODAY=2027-02-17`. Ignored in the store build.
  // tools/store-shots only: `?rt=yyyy-MM-dd` in the page address picks the
  // day, so one demo build can film before, during and after Ramadan.
  static final String ramadanToday = storeBuild
      ? ''
      : (Uri.base.queryParameters['rt'] ??
          const String.fromEnvironment('RAMADAN_TODAY', defaultValue: ''));

  /// DGOTIX Digital Store (Savings Jars and the digital products to come),
  /// not launched: shown in debug builds and in WEB builds made with
  /// `--dart-define=DIGITAL_STORE=true`. Never in the Google Play build
  /// ([storeBuild]), whatever the flag: the store is on the official site
  /// only for now. Launch = add the flag to the web build in
  /// .github/workflows/deploy-web.yml.
  static const bool digitalStore = !storeBuild &&
      (kDebugMode || bool.fromEnvironment('DIGITAL_STORE', defaultValue: false));

  /// Crypto (holdings, prices, USDT in the converter): on the website, not in
  /// the Google Play build for now. Google asks an organization account of
  /// apps with crypto wallets; this one only notes amounts, and leaving it
  /// out avoids the question at the first review (owner, 2026-12-25). Data
  /// already saved is kept, synced and counted in the zakat. Back with
  /// `--dart-define=CRYPTO=true`.
  static const bool crypto =
      !storeBuild || bool.fromEnvironment('CRYPTO', defaultValue: false);

  /// Challenges (no-side-spending runs), put aside for a later update: not
  /// every user wants behaviour challenges, so they are hidden in every
  /// published build. Shown in debug builds and with
  /// `--dart-define=CHALLENGES=true` (the owner preview). Saved challenges
  /// are kept, synced and backed up as before.
  static const bool challenges =
      kDebugMode || bool.fromEnvironment('CHALLENGES', defaultValue: false);

  /// Partner offers in SmartTrip (eSIM, hotels, airlines…), not launched:
  /// shown in debug builds and with `--dart-define=PARTNER_OFFERS=true`.
  static const bool partnerOffers =
      kDebugMode || bool.fromEnvironment('PARTNER_OFFERS', defaultValue: false);

  /// Made-up sample offers to see the slots before real partners exist:
  /// debug builds and `--dart-define=DEMO_OFFERS=true` only.
  static const bool demoOffers =
      kDebugMode || bool.fromEnvironment('DEMO_OFFERS', defaultValue: false);

  /// Anonymous trip totals (docs/APP_STATS.md): off in every build, debug
  /// included, until the owner turns them on with
  /// `--dart-define=ANON_STATS=true`. Off, nothing is sent and neither the
  /// Settings switch nor the Privacy Policy paragraph is shown.
  static const bool anonStats =
      bool.fromEnvironment('ANON_STATS', defaultValue: false);

  /// Anonymous error reports (docs/ERROR_REPORTS.md): off in every build,
  /// debug included, until the owner has applied supabase/error_reports.sql
  /// and builds with `--dart-define=ERROR_REPORTS=true`. Off, nothing is sent
  /// and neither the Settings switch nor the Privacy Policy paragraph shows.
  static const bool errorReports =
      bool.fromEnvironment('ERROR_REPORTS', defaultValue: false);

  /// The theme colours picker with the Pro themes (launchedThemeStyles):
  /// `--dart-define=PRO_THEMES_LAUNCH=true`, set in the website's and the
  /// Google Play builds (the owner's preview uses the older PRO_THEMES).
  static const bool proThemes = kDebugMode ||
      bool.fromEnvironment('PRO_THEMES', defaultValue: false) ||
      bool.fromEnvironment('PRO_THEMES_LAUNCH', defaultValue: false);

  /// The Google Play / App Store build (`--dart-define=STORE_BUILD=true`):
  /// no outside payment, no developer tools.
  static const bool storeBuild =
      bool.fromEnvironment('STORE_BUILD', defaultValue: false);

  /// The web app was opened with `?paytest=1`: during the beta it then offers
  /// checkout so payments can be tried end to end — but only while the server
  /// reports that every payment method is a sandbox (see
  /// `paymentTestModeProvider`), so it can never take real money.
  static bool get payTestRequested =>
      kIsWeb && !storeBuild && Uri.base.queryParameters['paytest'] == '1';

  /// The «Have a coupon?» box. Off until checkout applies the discount and
  /// records the redemption (create-checkout ignores coupons today, so the
  /// price shown would not be the price charged). Turn on with
  /// --dart-define=COUPONS=true once that is in place and tested.
  static const bool coupons =
      bool.fromEnvironment('COUPONS', defaultValue: false);

  /// The calculator's business tools (margin, bill split, recording the
  /// result) require PRO only when this is on. Off for now, so they can be
  /// tried by everyone; turn on with --dart-define=CALC_PRO_GATE=true.
  static const bool calculatorProGate =
      bool.fromEnvironment('CALC_PRO_GATE', defaultValue: false);

  /// The settings' developer tools (sample data, plan preview): in debug
  /// builds, or on the web app opened with `?dev=1` — never shown to users
  /// otherwise, and never in the store app.
  static bool get devToolsEnabled =>
      kDebugMode ||
      (kIsWeb && !storeBuild && Uri.base.queryParameters['dev'] == '1');
}

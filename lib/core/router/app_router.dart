import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/features/debts/presentation/credit_debt_sync.dart';
import 'package:smartbudget/features/calculator/presentation/calculator_page.dart'
    deferred as calculator;
import 'package:smartbudget/features/digital_store/digital_store_pages.dart'
    deferred as store;
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/auth/application/mfa_gate.dart';
import 'package:smartbudget/features/auth/presentation/mfa_challenge_page.dart';
import 'package:smartbudget/features/auth/presentation/forgot_password_page.dart';
import 'package:smartbudget/features/auth/presentation/login_page.dart';
import 'package:smartbudget/features/auth/presentation/signup_page.dart';
import 'package:smartbudget/features/assistant/presentation/assistant_page.dart';
import 'package:smartbudget/features/billing/presentation/plans_page.dart';
import 'package:smartbudget/features/dashboard/presentation/dashboard_page.dart';
import 'package:smartbudget/features/challenges/presentation/challenges_page.dart';
import 'package:smartbudget/features/daret/presentation/daret_page.dart';
import 'package:smartbudget/features/debts/presentation/debts_page.dart';
import 'package:smartbudget/features/exchange_rates/presentation/exchange_rates_page.dart';
import 'package:smartbudget/features/expenses/presentation/expenses_page.dart';
import 'package:smartbudget/features/transactions/presentation/transactions_list.dart' show daysFromQuery;
import 'package:smartbudget/features/financial_health/presentation/financial_health_page.dart';
import 'package:smartbudget/features/guide/presentation/guide_page.dart';
import 'package:smartbudget/features/goals/presentation/goals_page.dart';
import 'package:smartbudget/features/income/presentation/income_page.dart';
import 'package:smartbudget/features/legal/domain/legal_content.dart';
import 'package:smartbudget/features/legal/presentation/legal_page.dart';
import 'package:smartbudget/features/markets/presentation/markets_page.dart';
import 'package:smartbudget/features/monthly_budget/presentation/monthly_budget_page.dart';
import 'package:smartbudget/features/onboarding/domain/onboarding.dart';
import 'package:smartbudget/features/onboarding/presentation/onboarding_visit_marker.dart';
import 'package:smartbudget/features/recurring/presentation/recurring_auto_poster.dart';
import 'package:smartbudget/features/recurring/presentation/recurring_page.dart';
import 'package:smartbudget/features/subscriptions/presentation/subscription_reminder_scheduler.dart';
import 'package:smartbudget/features/reports/presentation/reports_page.dart';
import 'package:smartbudget/features/sadaqah/presentation/sadaqah_page.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_basket_page.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_page.dart';
import 'package:smartbudget/features/seasons/presentation/seasons_page.dart';
import 'package:smartbudget/features/trips/presentation/trip_summary_page.dart';
import 'package:smartbudget/features/trips/presentation/trips_page.dart';
import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/core/router/ds_page.dart';
import 'package:smartbudget/core/update/page_reload.dart';
import 'package:smartbudget/features/sync/presentation/page_skeleton.dart';
import 'package:smartbudget/features/settings/presentation/settings_page.dart';
import 'package:smartbudget/features/shell/app_shell.dart';
import 'package:smartbudget/features/shell/nav_destinations.dart';
import 'package:smartbudget/features/shell/placeholder_page.dart';
import 'package:smartbudget/features/shell/splash_page.dart';
import 'package:smartbudget/features/metals/presentation/metals_page.dart';
import 'package:smartbudget/features/crypto_wallet/presentation/crypto_wallet_page.dart';
import 'package:smartbudget/features/statement_import/presentation/statement_import_page.dart';
import 'package:smartbudget/features/support/presentation/support_page.dart';
import 'package:smartbudget/features/transactions/presentation/transactions_page.dart';
import 'package:smartbudget/features/wallets/presentation/wallets_page.dart';
import 'package:smartbudget/features/zakat/presentation/zakat_engine_page.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Public auth routes (no shell, no guard-away).
const Set<String> _authRoutes = <String>{'/login', '/signup', '/forgot'};

/// Open to everyone, signed in or not (the public policy links).
const Set<String> _publicRoutes = <String>{'/privacy', '/terms'};

/// Builds the router with an auth guard driven by [authControllerProvider].
///
/// - unknown        → splash ('/')
/// - an address with no page → splash ('/'), never «Page Not Found»
/// - unauthenticated → redirected to '/login'
/// - authenticated   → redirected away from auth routes to '/dashboard'
GoRouter buildRouter(Ref ref) {
  // Bridge Riverpod auth changes to go_router's refresh mechanism.
  final ValueNotifier<int> refresh = ValueNotifier<int>(0);
  if (kIsWeb) {
    // Fetched quietly once the app has started, so the calculator opens at
    // once, and still opens after the site was updated under an open app.
    final Timer early = Timer(const Duration(seconds: 8),
        () => calculator.loadLibrary().then((_) {}, onError: (_) {}));
    ref.onDispose(early.cancel);
  }
  ref.listen(authControllerProvider, (_, __) => refresh.value++);
  // Two-step verification owed (or just given): the guard decides again.
  ref.listen(mfaRequiredProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refresh,
    // An address the app has no page for goes to the start, which sends the
    // user on (dashboard or sign-in) instead of showing «Page Not Found». It
    // happens when a sign-in provider comes back with its own data after the
    // «#» this app uses for its pages (e.g. Google, through Supabase).
    onException: (_, __, GoRouter router) => router.go('/'),
    redirect: (BuildContext context, GoRouterState state) {
      final AuthStatus status = ref.read(authControllerProvider).status;
      final String loc = state.matchedLocation;
      if (_publicRoutes.contains(loc)) return null;
      final bool onAuth = _authRoutes.contains(loc);
      final bool onSplash = loc == '/';
      // The page asked for (a link from an e-mail or a notification) is kept
      // through the splash and sign-in as ?from=, and opened afterwards.
      final String? from = safeReturnPath(state.uri.queryParameters['from']);
      String keeping(String to) {
        final String? keep = (onAuth || onSplash)
            ? from
            : safeReturnPath(state.uri.toString());
        return keep == null ? to : '$to?from=${Uri.encodeComponent(keep)}';
      }

      return switch (status) {
        AuthStatus.unknown => onSplash ? null : keeping('/'),
        AuthStatus.unauthenticated => onAuth ? null : keeping('/login'),
        // A sign-in that still owes its two-step code sees only that page.
        AuthStatus.authenticated when ref.read(mfaRequiredProvider) =>
          loc == '/mfa' ? null : '/mfa',
        AuthStatus.authenticated => (onAuth || onSplash || loc == '/mfa')
            ? (from ?? '/dashboard')
            : null,
      };
    },
    routes: <RouteBase>[
      GoRoute(path: '/', builder: (_, __) => const SplashPage()),
      GoRoute(
        path: '/login',
        builder: (_, GoRouterState s) {
          final String? from = safeReturnPath(s.uri.queryParameters['from']);
          return LoginPage(from: from, forPro: cameForPro(from));
        },
      ),
      GoRoute(
        path: '/signup',
        builder: (_, GoRouterState s) {
          final String? from = safeReturnPath(s.uri.queryParameters['from']);
          return SignupPage(from: from, forPro: cameForPro(from));
        },
      ),
      GoRoute(
        path: '/forgot',
        builder: (_, GoRouterState s) => ForgotPasswordPage(
            from: safeReturnPath(s.uri.queryParameters['from'])),
      ),
      GoRoute(path: '/mfa', builder: (_, __) => const MfaChallengePage()),
      GoRoute(
        path: '/privacy',
        builder: (_, GoRouterState s) => PublicLegalPage(
            doc: LegalDoc.privacy, lang: s.uri.queryParameters['lang']),
      ),
      GoRoute(
        path: '/terms',
        builder: (_, GoRouterState s) => PublicLegalPage(
            doc: LegalDoc.terms, lang: s.uri.queryParameters['lang']),
      ),
      ShellRoute(
        builder: (BuildContext context, GoRouterState state, Widget child) =>
            AppShell(
                child: RecurringAutoPoster(
                    child: CreditDebtSync(
                        child: SubscriptionReminderScheduler(child: child)))),
        routes: <RouteBase>[
          GoRoute(
            path: '/dashboard',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: DashboardPage()),
          ),
          GoRoute(
            path: '/transactions',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: TransactionsPage()),
          ),
          GoRoute(
            path: '/income',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: IncomePage()),
          ),
          GoRoute(
            path: '/expenses',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                DsPage<void>(
                    child: ExpensesPage(
                        range: daysFromQuery(state.uri.queryParameters))),
          ),
          GoRoute(
            path: '/recurring',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: RecurringPage()),
          ),
          GoRoute(
            path: '/budget',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: MonthlyBudgetPage()),
          ),
          GoRoute(
            path: '/goals',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: GoalsPage()),
          ),
          GoRoute(
            path: '/wallets',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: WalletsPage()),
          ),
          // Challenges: put aside for a later update (AppEnv.challenges).
          if (AppEnv.challenges)
            GoRoute(
              path: '/challenges',
              pageBuilder: (BuildContext context, GoRouterState state) =>
                  const DsPage<void>(child: ChallengesPage()),
            ),
          GoRoute(
            path: '/ramadan',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: RamadanPage()),
          ),
          GoRoute(
            path: '/ramadan/basket',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: RamadanBasketPage()),
          ),
          GoRoute(
            path: '/seasons',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: SeasonsPage()),
          ),
          if (AppEnv.smartTrip) ...<RouteBase>[
            GoRoute(
              path: '/trips',
              pageBuilder: (BuildContext context, GoRouterState state) =>
                  const DsPage<void>(child: TripsPage()),
            ),
            GoRoute(
              path: '/trips/:id',
              pageBuilder: (BuildContext context, GoRouterState state) =>
                  DsPage<void>(
                      child: TripSummaryPage(
                          tripId: state.pathParameters['id'] ?? '')),
            ),
          ],
          GoRoute(
            path: '/daret',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: DaretPage()),
          ),
          GoRoute(
            // The funding plan is part of Financial goals now.
            path: '/portfolio',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: GoalsPage()),
          ),
          GoRoute(
            path: '/debts',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: DebtsPage()),
          ),
          GoRoute(
            path: '/health',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: FinancialHealthPage()),
          ),
          GoRoute(
            path: '/metals',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: MetalsPage()),
          ),
          if (AppEnv.crypto)
          GoRoute(
            path: '/crypto',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: CryptoWalletPage()),
          ),
          GoRoute(
            path: '/import',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: StatementImportPage()),
          ),
          GoRoute(
            path: '/exchange-rates',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: ExchangeRatesPage()),
          ),
          GoRoute(
            path: '/calculator',
            // Loaded only when opened (a separate part of the web app).
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: _DeferredCalculator()),
          ),
          // DGOTIX Digital Store: not launched (AppEnv.digitalStore), never in
          // the Google Play build; its code loads only when it is opened.
          if (AppEnv.digitalStore) ...<RouteBase>[
            GoRoute(
              path: '/store',
              pageBuilder: (BuildContext context, GoRouterState state) =>
                  const DsPage<void>(
                      child: _DeferredStore(_StoreRoute.home)),
            ),
            GoRoute(
              path: '/store/prints',
              pageBuilder: (BuildContext context, GoRouterState state) =>
                  const DsPage<void>(
                      child: _DeferredStore(_StoreRoute.prints)),
            ),
            GoRoute(
              path: '/store/savings-jars',
              pageBuilder: (BuildContext context, GoRouterState state) =>
                  const DsPage<void>(
                      child: _DeferredStore(_StoreRoute.jarCards)),
            ),
            GoRoute(
              path: '/store/savings-jars/:id',
              pageBuilder: (BuildContext context, GoRouterState state) =>
                  DsPage<void>(
                      child: _DeferredStore(_StoreRoute.jarStudio,
                          id: state.pathParameters['id'] ?? 'new')),
            ),
          ],
          GoRoute(
            path: '/zakat',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: ZakatScreen()),
          ),
          GoRoute(
            path: '/sadaqah',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: SadaqahPage()),
          ),
          GoRoute(
            path: '/reports',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: ReportsPage()),
          ),
          GoRoute(
            path: '/markets',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: MarketsPage()),
          ),
          GoRoute(
            path: '/assistant',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: AssistantPage()),
          ),
          GoRoute(
            path: '/plans',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: PlansPage()),
          ),
          GoRoute(
            path: '/guide',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(
                    child: OnboardingVisitMarker(
                        step: OnboardingStepId.guide, child: GuidePage())),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(
                    child: OnboardingVisitMarker(
                        step: OnboardingStepId.settings, child: SettingsPage())),
            routes: <RouteBase>[
              // One area of the settings (appearance, data...). An unknown
              // name shows the list.
              GoRoute(
                path: ':area',
                pageBuilder: (BuildContext context, GoRouterState state) =>
                    DsPage<void>(
                        child: SettingsPage(
                            area: SettingsArea.byName(
                                state.pathParameters['area']))),
              ),
            ],
          ),
          GoRoute(
            path: '/support',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(child: SupportPage()),
          ),
          GoRoute(
            path: '/legal/privacy',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(
                    child: LegalPage(doc: LegalDoc.privacy)),
          ),
          GoRoute(
            path: '/legal/terms',
            pageBuilder: (BuildContext context, GoRouterState state) =>
                const DsPage<void>(
                    child: LegalPage(doc: LegalDoc.terms)),
          ),
          ..._placeholderRoutes(),
        ],
      ),
    ],
  );
}

/// Sections that already have real screens (excluded from placeholder routes).
const Set<AppSection> _implementedSections = <AppSection>{
  AppSection.dashboard,
  AppSection.challenges,
  AppSection.transactions,
  AppSection.wallets,
  AppSection.income,
  AppSection.expenses,
  AppSection.recurring,
  AppSection.monthlyBudget,
  AppSection.goals,
  AppSection.ramadan,
  AppSection.seasons,
  AppSection.trips,
  AppSection.daret,
  AppSection.portfolio,
  AppSection.metals,
  AppSection.crypto,
  AppSection.debts,
  AppSection.financialHealth,
  AppSection.exchangeRates,
  AppSection.markets,
  AppSection.calculator,
  AppSection.digitalStore,
  AppSection.zakat,
  AppSection.sadaqah,
  AppSection.reports,
  AppSection.aiAssistant,
  AppSection.plans,
  AppSection.guide,
  AppSection.settings,
  AppSection.helpSupport,
};

Iterable<GoRoute> _placeholderRoutes() {
  return AppNav.destinations
      .where((NavDestination d) => !_implementedSections.contains(d.section))
      .map(
        (NavDestination d) => GoRoute(
          path: d.route,
          pageBuilder: (BuildContext context, GoRouterState state) {
            final AppLocalizations l = AppLocalizations.of(context);
            return DsPage<void>(
              child: PlaceholderPage(title: d.label(l), message: l.comingSoon),
            );
          },
        ),
      );
}

/// [path] when it is a page of this app to return to after signing in: an
/// in-app path (never another site), and not the splash or a sign-in page.
String? safeReturnPath(String? path) {
  if (path == null || path.isEmpty) return null;
  if (!path.startsWith('/') || path.startsWith('//') || path.contains('\\')) {
    return null;
  }
  final Uri? u = Uri.tryParse(path);
  if (u == null || u.hasScheme || u.hasAuthority) return null;
  if (u.path == '/' || _authRoutes.contains(u.path)) return null;
  return path;
}

/// Whether someone signing in to open [from] came for Pro: the website's plans
/// page (dgotix.com/pro leads there). Never in the store app, which sells
/// nothing.
bool cameForPro(String? from, {bool website = kIsWeb && !AppEnv.storeBuild}) =>
    website && from != null && Uri.parse(from).path == '/plans';

/// The calculator's code is fetched the first time it is opened.
class _DeferredCalculator extends StatefulWidget {
  const _DeferredCalculator();

  @override
  State<_DeferredCalculator> createState() => _DeferredCalculatorState();
}

class _DeferredCalculatorState extends State<_DeferredCalculator> {
  late final Future<void> _load = calculator.loadLibrary();

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
        future: _load,
        builder: (BuildContext context, AsyncSnapshot<void> snap) =>
            deferredPage(snap, () => calculator.CalculatorPage()),
      );
}

/// A page whose code is fetched when first opened: the loading look meanwhile, and
/// when it can't come (no connection, or the site was updated while the app
/// was open) a message with a button that reloads the app, never a blank page.
@visibleForTesting
Widget deferredPage(AsyncSnapshot<void> snap, Widget Function() page,
    {VoidCallback onReload = reloadPage}) {
  if (snap.connectionState != ConnectionState.done) {
    return const PageSkeleton(child: SizedBox.expand());
  }
  if (snap.hasError) return PageLoadError(onRetry: onReload);
  return page();
}

enum _StoreRoute { home, jarCards, jarStudio, prints }

/// The Digital Store's code is fetched the first time it is opened.
class _DeferredStore extends StatefulWidget {
  const _DeferredStore(this.route, {this.id = 'new'});
  final _StoreRoute route;
  final String id;

  @override
  State<_DeferredStore> createState() => _DeferredStoreState();
}

class _DeferredStoreState extends State<_DeferredStore> {
  late final Future<void> _load = store.loadLibrary();

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
        future: _load,
        builder: (BuildContext context, AsyncSnapshot<void> snap) {
          return deferredPage(snap, () => store.storePage(
            switch (widget.route) {
              _StoreRoute.home => store.StorePage.home,
              _StoreRoute.jarCards => store.StorePage.jarCards,
              _StoreRoute.jarStudio => store.StorePage.jarStudio,
              _StoreRoute.prints => store.StorePage.prints,
            },
            id: widget.id,
          ));
        },
      );
}

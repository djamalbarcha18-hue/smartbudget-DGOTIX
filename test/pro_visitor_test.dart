/// The website's sign-in for someone who came to get Pro (dgotix.com/pro):
/// which account to use is said, Google comes first, and the plans page still
/// opens afterwards, whichever sign-in screen they go through.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/router/app_router.dart';
import 'package:smartbudget/design_system/notifications/app_notification_host.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_glass.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/auth/presentation/auth_helpers.dart';
import 'package:smartbudget/features/auth/presentation/login_page.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

const String _note =
    'To get Pro, sign in with the same email you use in the SmartBudget app.';

/// Opens the sign-in page at [location]; the other screens show their address.
Future<void> _open(WidgetTester tester, String location) async {
  tester.view.physicalSize = const Size(1000, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(<String, Object>{});
  // The test font is wider than the real ones: overflows are ignored.
  final FlutterExceptionHandler? onError = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails d) {
    if (d.exceptionAsString().contains('overflowed')) return;
    onError?.call(d);
  };
  addTearDown(() => FlutterError.onError = onError);
  Widget address(BuildContext _, GoRouterState s) =>
      Scaffold(body: Text('at ${s.uri}'));
  final GoRouter router = GoRouter(
    initialLocation: location,
    routes: <RouteBase>[
      GoRoute(
        path: '/login',
        builder: (_, GoRouterState s) {
          final String? from = safeReturnPath(s.uri.queryParameters['from']);
          return LoginPage(from: from, forPro: cameForPro(from, website: true));
        },
      ),
      GoRoute(path: '/signup', builder: address),
      GoRoute(path: '/forgot', builder: address),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(ProviderScope(
    overrides: <Override>[
      googleSignInEnabledProvider.overrideWithValue(true),
    ],
    child: MaterialApp.router(
      builder: (_, Widget? c) => AppNotificationHost(child: c!),
      theme: ThemeData(
        brightness: Brightness.dark,
        extensions: const <ThemeExtension<dynamic>>[
          DsColors.dark,
          DsGlass.dark
        ],
      ),
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('only the website, and only for the plans page', () {
    expect(cameForPro('/plans', website: true), isTrue);
    expect(cameForPro('/plans?paytest=1', website: true), isTrue);
    expect(cameForPro('/dashboard', website: true), isFalse);
    expect(cameForPro(null, website: true), isFalse);
    // The store app sells nothing: never there.
    expect(cameForPro('/plans', website: false), isFalse);
    expect(cameForPro('/plans'), isFalse);
  });

  test('the page asked for goes along to the other sign-in screens', () {
    expect(keepingFrom('/signup', '/plans'), '/signup?from=%2Fplans');
    expect(keepingFrom('/signup', null), '/signup');
  });

  testWidgets('says to use the same email, with Google first',
      (WidgetTester tester) async {
    await _open(tester, '/login?from=%2Fplans');
    expect(find.text(_note), findsOneWidget);
    final Finder google = find.text('Continue with Google');
    expect(google, findsOneWidget);
    expect(tester.getTopLeft(google).dy,
        lessThan(tester.getTopLeft(find.byType(TextFormField).first).dy));
  });

  testWidgets('any other sign-in is as before', (WidgetTester tester) async {
    await _open(tester, '/login');
    expect(find.text(_note), findsNothing);
    final Finder google = find.text('Continue with Google');
    expect(google, findsOneWidget);
    expect(tester.getTopLeft(google).dy,
        greaterThan(tester.getTopLeft(find.byType(TextFormField).last).dy));
  });

  testWidgets('creating an account still leads to the plans',
      (WidgetTester tester) async {
    await _open(tester, '/login?from=%2Fplans');
    final Finder create = find.text('Create one');
    await tester.ensureVisible(create);
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(find.text('at /signup?from=%2Fplans'), findsOneWidget);
  });
}

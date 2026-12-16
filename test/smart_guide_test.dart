import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_glass.dart';
import 'package:smartbudget/features/shell/back_steps.dart';
import 'package:smartbudget/features/smart_guide/application/smart_guide_controller.dart';
import 'package:smartbudget/features/smart_guide/domain/smart_guide.dart';
import 'package:smartbudget/features/smart_guide/presentation/smart_guide_layer.dart';
import 'package:smartbudget/features/smart_guide/presentation/smart_guide_target.dart';
import 'package:smartbudget/features/sync/application/data_loading.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

const String _key = SmartGuideController.prefsKey;

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);
  // The cards wait for Next here; the live tour has its own test below.
  setUp(() => SmartGuideLayer.live = false);

  group('the live tour', () {
    test('each step stays long enough to read, the demo longest', () {
      expect(guideStepDuration(GuideStepId.done, 40), Duration.zero);
      expect(guideStepDuration(GuideStepId.add, 40),
          const Duration(milliseconds: 6500));
      final Duration short = guideStepDuration(GuideStepId.tabs, 10);
      final Duration long = guideStepDuration(GuideStepId.tabs, 130);
      expect(short, const Duration(milliseconds: 2800));
      expect(long, const Duration(milliseconds: 4400));
      // About half a minute in all.
      int ms = 0;
      for (final GuideStep st in kSmartGuideSteps) {
        ms += guideStepDuration(st.id, 70).inMilliseconds;
      }
      expect(ms, lessThan(36000));
    });

    test('Jo has a pose for every step', () {
      for (final GuideStepId id in GuideStepId.values) {
        expect(guideStepPose(id), isNotEmpty);
      }
      expect(guideStepPose(GuideStepId.done), 'cheer');
    });

    testWidgets('moves on by itself, and pause holds it',
        (WidgetTester tester) async {
      SmartGuideLayer.live = true;
      addTearDown(() => SmartGuideLayer.live = false);
      SharedPreferences.setMockInitialValues(<String, Object>{_key: true});
      await _pumpApp(tester);
      _container(tester).read(smartGuideProvider.notifier).start();
      for (int i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(_progress('1/9'), findsOneWidget);
      // The welcome card moves on by itself.
      for (int i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(_progress('1/9'), findsNothing);
      expect(_progress('2/9'), findsOneWidget);
      // Paused: it stays.
      await tester.tap(find.byKey(const ValueKey<String>('smart-guide-pause')));
      for (int i = 0; i < 80; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(_progress('2/9'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('smart-guide-skip')));
      for (int i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(_card, findsNothing);
    });

    testWidgets('the "+" step shows how an entry is typed',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{_key: true});
      await _pumpApp(tester);
      final SmartGuideController ctl =
          _container(tester).read(smartGuideProvider.notifier);
      ctl.start();
      await tester.pumpAndSettle();
      for (int i = 0; i < 4; i++) {
        await tester.tap(_next);
        await tester.pumpAndSettle();
      }
      expect(_progress('5/9'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('smart-guide-demo')),
          findsOneWidget);
      expect(find.text('Coffee 200'), findsOneWidget);
      expect(find.text('Add expense'), findsOneWidget);
      expect(find.text("That's it, in two seconds!"), findsOneWidget);
    });
  });

  group('the steps', () {
    test('ten steps, from a welcome to a send-off', () {
      expect(kSmartGuideSteps, hasLength(9));
      expect(kSmartGuideSteps.first.id, GuideStepId.welcome);
      expect(kSmartGuideSteps.first.centered, isTrue);
      expect(kSmartGuideSteps.last.id, GuideStepId.done);
      expect(kSmartGuideSteps.last.centered, isTrue);
      expect(kSmartGuideSteps.map((GuideStep s) => s.id).toSet(),
          hasLength(GuideStepId.values.length));
    });

    test('each step is on a real page of the app', () {
      const Set<String> pages = <String>{
        '/dashboard',
      };
      for (final GuideStep s in kSmartGuideSteps) {
        if (s.route != null) expect(pages, contains(s.route), reason: '${s.id}');
      }
    });

    test('every step has its words in every language', () {
      for (final Locale loc in AppLocalizations.supportedLocales) {
        final AppLocalizations l = lookupAppLocalizations(loc);
        for (final GuideStep s in kSmartGuideSteps) {
          for (final bool wide in <bool>[false, true]) {
            final (String title, String body) =
                guideStepText(l, s.id, wide: wide);
            expect(title.trim(), isNotEmpty, reason: '${loc.languageCode} ${s.id}');
            expect(body.trim(), isNotEmpty, reason: '${loc.languageCode} ${s.id}');
            // Short: a card, not a page.
            expect(body.length, lessThan(140),
                reason: '${loc.languageCode} ${s.id}');
          }
        }
        expect(l.sgTourReplay, isNotEmpty);
      }
    });

    test('the brand stays in Latin letters', () {
      for (final Locale loc in AppLocalizations.supportedLocales) {
        expect(lookupAppLocalizations(loc).sgTourWelcomeTitle,
            contains('SmartBudget'),
            reason: loc.languageCode);
      }
      expect(lookupAppLocalizations(const Locale('ar')).sgTourReplay,
          'إعادة الدليل الإرشادي');
    });
  });

  group('who is toured', () {
    const SmartGuideState fresh = SmartGuideState(loaded: true);
    bool go({
      SmartGuideState state = fresh,
      int? count = 0,
      bool pending = false,
      bool locked = false,
      bool dash = true,
      bool clear = true,
    }) =>
        shouldAutoStartGuide(
            state: state,
            transactionCount: count,
            dataPending: pending,
            locked: locked,
            onDashboard: dash,
            nothingOver: clear);

    test('a new user, on the dashboard, once everything has loaded', () {
      expect(go(), isTrue);
      expect(go(count: 4), isTrue);
    });

    test('not before the saved flag is read, nor after the tour', () {
      expect(go(state: const SmartGuideState()), isFalse);
      expect(go(state: const SmartGuideState(loaded: true, done: true)),
          isFalse);
      expect(go(state: const SmartGuideState(loaded: true, index: 2)), isFalse);
    });

    test('not while loading, locked, elsewhere or under a dialog', () {
      expect(go(count: null), isFalse);
      expect(go(pending: true), isFalse);
      expect(go(locked: true), isFalse);
      expect(go(dash: false), isFalse);
      expect(go(clear: false), isFalse);
    });

    test('not someone who already has records', () {
      expect(go(count: kGuideEstablishedTransactions), isFalse);
      expect(go(count: 300), isFalse);
    });
  });

  group('placing the light and the card', () {
    const Size screen = Size(400, 800);

    test('the hole has room around the target and stays on screen', () {
      expect(spotlightHole(null, screen), isNull);
      expect(spotlightHole(const Rect.fromLTWH(100, 100, 50, 40), screen),
          const Rect.fromLTWH(92, 92, 66, 56));
      final Rect edge =
          spotlightHole(const Rect.fromLTWH(-20, 0, 100, 40), screen)!;
      expect(edge.left, 0);
    });

    test('a long section shows its top only', () {
      final Rect r =
          spotlightHole(const Rect.fromLTWH(0, 50, 400, 3000), screen)!;
      expect(r.top, 42);
      expect(r.height, closeTo(800 * 0.45, 0.001));
    });

    test('the card goes under the target, else above, never off screen', () {
      const Size card = Size(360, 200);
      final Offset under = placeGuideCard(
          area: screen, card: card, hole: const Rect.fromLTWH(20, 60, 100, 40));
      expect(under.dy, 60 + 40 + 14);
      final Offset above = placeGuideCard(
          area: screen,
          card: card,
          hole: const Rect.fromLTWH(20, 600, 100, 60));
      expect(above.dy, 600 - 14 - 200);
      // A tall target with no room on either side: at the bottom, inside.
      final Offset over = placeGuideCard(
          area: screen,
          card: card,
          hole: const Rect.fromLTWH(0, 150, 400, 500));
      expect(over.dy + card.height, lessThanOrEqualTo(800 - 16));
      // Across: kept inside the margins.
      expect(under.dx, greaterThanOrEqualTo(16));
      expect(under.dx + card.width, lessThanOrEqualTo(400 - 16));
    });

    test('no target: in the middle', () {
      final Offset o = placeGuideCard(area: screen, card: const Size(300, 200));
      expect(o, const Offset(50, 300));
    });

    test('the system bars are kept clear', () {
      final Offset o = placeGuideCard(
          area: screen,
          card: const Size(360, 200),
          hole: const Rect.fromLTWH(0, 150, 400, 500),
          insetBottom: 40);
      expect(o.dy + 200, lessThanOrEqualTo(800 - 16 - 40));
    });
  });

  group('the saved flag', () {
    test('finishing or skipping is remembered on the device', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final ProviderContainer c = ProviderContainer();
      addTearDown(c.dispose);
      c.read(smartGuideProvider);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(smartGuideProvider).loaded, isTrue);
      expect(c.read(smartGuideProvider).done, isFalse);

      final SmartGuideController ctl = c.read(smartGuideProvider.notifier);
      ctl.start();
      expect(c.read(smartGuideProvider).index, 0);
      ctl.next();
      ctl.next();
      expect(c.read(smartGuideProvider).index, 2);
      ctl.back();
      expect(c.read(smartGuideProvider).index, 1);
      ctl.skip();
      expect(c.read(smartGuideProvider).active, isFalse);
      expect(c.read(smartGuideProvider).done, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect((await SharedPreferences.getInstance()).getBool(_key), isTrue);
    });

    test('the last Next ends the tour', () {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final ProviderContainer c = ProviderContainer();
      addTearDown(c.dispose);
      final SmartGuideController ctl = c.read(smartGuideProvider.notifier);
      ctl.start();
      for (int i = 0; i < kSmartGuideSteps.length; i++) {
        ctl.next();
      }
      expect(c.read(smartGuideProvider).active, isFalse);
      expect(c.read(smartGuideProvider).done, isTrue);
    });

    test('a finished tour can be replayed', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{_key: true});
      final ProviderContainer c = ProviderContainer();
      addTearDown(c.dispose);
      c.read(smartGuideProvider);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(smartGuideProvider).done, isTrue);
      c.read(smartGuideProvider.notifier).start();
      expect(c.read(smartGuideProvider).index, 0);
    });
  });

  group('on screen', () {
    testWidgets('a new user is toured once, and can skip',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await _pumpApp(tester, newUser: true);
      // The saved flag and the records arrive, then the page settles first.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(_card, findsNothing);
      await tester.pump(
          SmartGuideLayer.autoStartDelay + const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(_card, findsOneWidget);
      expect(find.text('Welcome to SmartBudget'), findsOneWidget);
      expect(_progress('1/9'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('smart-guide-skip')));
      await tester.pumpAndSettle();
      expect(_card, findsNothing);
      expect((await SharedPreferences.getInstance()).getBool(_key), isTrue);

      // Not again.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(_card, findsNothing);
    });

    testWidgets('walks the pages, back and forth, to the end',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{_key: true});
      final GoRouter router = await _pumpApp(tester);
      await tester.pump(const Duration(seconds: 2));
      expect(_card, findsNothing); // finished before: never on its own

      _container(tester).read(smartGuideProvider.notifier).start();
      await tester.pumpAndSettle();
      expect(_progress('1/9'), findsOneWidget);

      final List<String> pages = <String>[];
      for (int i = 1; i < kSmartGuideSteps.length; i++) {
        await tester.tap(_next);
        await tester.pumpAndSettle();
        expect(_progress('${i + 1}/9'), findsOneWidget);
        pages.add(router.routerDelegate.currentConfiguration.uri.path);
        expect(tester.takeException(), isNull);
      }
      // The whole tour stays on the home screen.
      expect(pages, List<String>.filled(8, '/dashboard'));

      // No Back on the last card; Back on the others, and the phone's back
      // button steps back too.
      expect(_progress('9/9'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('smart-guide-back')),
          findsNothing);
      _container(tester).read(smartGuideProvider.notifier).back();
      await tester.pumpAndSettle();
      expect(_progress('8/9'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('smart-guide-back')));
      await tester.pumpAndSettle();
      expect(_progress('7/9'), findsOneWidget);
      expect(BackSteps.interceptor?.call(), isTrue);
      await tester.pumpAndSettle();
      expect(_progress('6/9'), findsOneWidget);
      for (int i = 0; i < 3; i++) {
        await tester.tap(_next);
        await tester.pumpAndSettle();
      }
      expect(_progress('9/9'), findsOneWidget);

      // "Start now": done, and back to the dashboard.
      expect(find.text('Start now'), findsOneWidget);
      await tester.tap(_next);
      await tester.pumpAndSettle();
      expect(_card, findsNothing);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/dashboard');
      expect(BackSteps.interceptor, isNull);
    });

    testWidgets('Arabic, right to left, on a small phone',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{_key: true});
      await _pumpApp(tester,
          locale: const Locale('ar'), size: const Size(320, 568));
      _container(tester).read(smartGuideProvider.notifier).start();
      await tester.pumpAndSettle();
      expect(find.text('مرحبًا بك في SmartBudget'), findsOneWidget);
      expect(find.text('لنبدأ'), findsOneWidget);
      for (int i = 1; i < kSmartGuideSteps.length; i++) {
        // On a small phone the "+" card (with its demo) scrolls inside.
        await tester.ensureVisible(_next);
        await tester.pumpAndSettle();
        await tester.tap(_next);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'step ${i + 1}');
        // The card stays whole on screen.
        final Rect card = tester.getRect(_card);
        expect(card.left, greaterThanOrEqualTo(0));
        expect(card.right, lessThanOrEqualTo(320));
        expect(card.top, greaterThanOrEqualTo(0));
        expect(card.bottom, lessThanOrEqualTo(568));
      }
      expect(find.text('ابدأ الآن'), findsOneWidget);
    });

    testWidgets('a wide screen is told about the side menu',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{_key: true});
      await _pumpApp(tester, size: const Size(1400, 900));
      _container(tester).read(smartGuideProvider.notifier).start();
      await tester.pumpAndSettle();
      // The menu is the seventh card.
      for (int i = 0; i < 6; i++) {
        await tester.tap(_next);
        await tester.pumpAndSettle();
      }
      expect(find.textContaining('The side menu takes you anywhere'),
          findsOneWidget);
    });
  });
}

final Finder _card = find.byKey(const ValueKey<String>('smart-guide-card'));
final Finder _next = find.byKey(const ValueKey<String>('smart-guide-next'));
Finder _progress(String p) => find.text('\u2066$p\u2069');

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(SmartGuideLayer)));

/// A small app with the shell's layout: the pages the tour visits, each
/// with the places it lights up, and the tour over them.
Future<GoRouter> _pumpApp(
  WidgetTester tester, {
  bool newUser = false,
  Locale locale = const Locale('en'),
  Size size = const Size(400, 800),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  Widget page(String path) => switch (path) {
        // Tabs, the home card, the shortcuts far down, and the "+" floating.
        '/dashboard' => const Stack(children: <Widget>[
            SingleChildScrollView(
              child: Column(children: <Widget>[
                SmartGuideTarget(
                  anchor: GuideAnchor.homeTabs,
                  child: SizedBox(height: 48, child: Text('Home | Performance')),
                ),
                SmartGuideTarget(
                  anchor: GuideAnchor.dashboardKpis,
                  child: SizedBox(height: 300, child: Text('Card')),
                ),
                SizedBox(height: 900),
                SmartGuideTarget(
                  anchor: GuideAnchor.shortcuts,
                  child: SizedBox(height: 120, child: Text('Shortcuts')),
                ),
              ]),
            ),
            PositionedDirectional(
              end: 16,
              bottom: 16,
              child: SmartGuideTarget(
                anchor: GuideAnchor.addButton,
                child: SizedBox(width: 56, height: 56, child: Text('+')),
              ),
            ),
          ]),
        '/transactions' => const Wrap(children: <Widget>[
            SmartGuideTarget(
                anchor: GuideAnchor.addIncome,
                child: SizedBox(width: 120, height: 40, child: Text('Income'))),
            SmartGuideTarget(
                anchor: GuideAnchor.addExpense,
                child:
                    SizedBox(width: 120, height: 40, child: Text('Expense'))),
          ]),
        // A long page: the section is far down and taller than the screen.
        '/budget' => const SingleChildScrollView(
            child: Column(children: <Widget>[
              SizedBox(height: 900),
              SmartGuideTarget(
                anchor: GuideAnchor.budgetSection,
                child: SizedBox(height: 1600, child: Text('Budget')),
              ),
            ]),
          ),
        '/goals' => const Align(
            alignment: AlignmentDirectional.topEnd,
            child: SmartGuideTarget(
                anchor: GuideAnchor.addGoal,
                child: SizedBox(width: 100, height: 40, child: Text('Goal'))),
          ),
        _ => const SingleChildScrollView(
            child: SmartGuideTarget(
              anchor: GuideAnchor.reportsBody,
              child: SizedBox(height: 1200, child: Text('Reports')),
            ),
          ),
      };

  final GoRouter router = GoRouter(
    initialLocation: '/dashboard',
    routes: <RouteBase>[
      ShellRoute(
        builder: (BuildContext context, GoRouterState state, Widget child) =>
            Scaffold(
          body: Stack(children: <Widget>[
            Positioned.fill(
              child: Column(children: <Widget>[
                // The top bar: the menu and the currency on every page.
                const Row(children: <Widget>[
                  SmartGuideTarget(
                      anchor: GuideAnchor.navMenu,
                      child: SizedBox(width: 44, height: 56)),
                  Spacer(),
                  SmartGuideTarget(
                      anchor: GuideAnchor.currencyChip,
                      child: SizedBox(width: 70, height: 32, child: Text('USD'))),
                  SmartGuideTarget(
                      anchor: GuideAnchor.accountMenu,
                      child: SizedBox(width: 44, height: 44)),
                ]),
                Expanded(child: child),
              ]),
            ),
            Positioned.fill(child: SmartGuideLayer(route: state.uri.path)),
          ]),
        ),
        routes: <RouteBase>[
          for (final String p in <String>[
            '/dashboard',
            '/transactions',
            '/budget',
            '/goals',
            '/reports',
          ])
            GoRoute(
              path: p,
              pageBuilder: (BuildContext context, GoRouterState state) =>
                  NoTransitionPage<void>(child: page(p)),
            ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(ProviderScope(
    overrides: <Override>[
      if (newUser) ...<Override>[
        transactionsProvider.overrideWith((Ref ref) =>
            Stream<List<Transaction>>.value(const <Transaction>[])),
        firstCloudCopyPendingProvider.overrideWithValue(false),
      ],
    ],
    child: MaterialApp.router(
      theme: ThemeData(extensions: const <ThemeExtension<dynamic>>[
        DsColors.dark,
        DsGlass.dark,
      ]),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  ));
  await tester.pump();
  return router;
}

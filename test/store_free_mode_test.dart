// The Google Play build after the beta (STORE_BUILD on, BETA_ALL_ACCESS off):
// the free plan's limits apply, the account's plan comes from the server, and
// nothing sells, prices or links to a payment.
//
// These checks only mean something with those build settings, so they run
// when the suite is started with them (CI does) and are skipped otherwise:
//   flutter test --dart-define=STORE_BUILD=true \
//     --dart-define=BETA_ALL_ACCESS=false test/store_free_mode_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_glass.dart';
import 'package:smartbudget/features/assistant/presentation/ai_usage_card.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/auth/domain/auth_user.dart';
import 'package:smartbudget/features/billing/application/entitlement_controller.dart';
import 'package:smartbudget/features/billing/data/trial_service.dart';
import 'package:smartbudget/features/billing/domain/entitlement.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/domain/feature_gate.dart';
import 'package:smartbudget/features/billing/domain/plan.dart';
import 'package:smartbudget/features/billing/presentation/plans_page.dart';
import 'package:smartbudget/features/billing/presentation/store_pro_page.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_popup.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';
import 'package:smartbudget/features/shell/nav_destinations.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

class _SignedIn extends AuthController {
  @override
  AuthState build() => const AuthState(
      status: AuthStatus.authenticated,
      user: AuthUser(id: 'u1', email: 'a@test'));
}

/// A server that says yes.
class _Trial implements TrialService {
  bool started = false;

  @override
  Future<TrialStart> start() async {
    started = true;
    return TrialStart.ok(DateTime.utc(2099, 1, 15, 12));
  }
}

Widget _app(Widget home, {List<Override> overrides = const <Override>[]}) =>
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData(extensions: const <ThemeExtension<dynamic>>[
          DsColors.light,
          DsGlass.light,
        ]),
        home: Scaffold(body: home),
      ),
    );

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('the store app shows the same support and contact inboxes', () {
    expect(AppConfig.supportEmails,
        <String>['support@dgotix.com', 'contactdgotix@gmail.com']);
    expect(AppConfig.supportEmail, 'support@dgotix.com');
  }, skip: !AppEnv.storeBuild);

  test('no crypto page in the Google Play build', () {
    expect(AppEnv.crypto, isFalse);
    expect(
        AppNav.destinations
            .where((NavDestination d) => d.section == AppSection.crypto),
        isEmpty);
    // The other holdings stay.
    expect(
        AppNav.destinations
            .where((NavDestination d) => d.section == AppSection.metals),
        isNotEmpty);
  }, skip: !AppEnv.storeBuild);

  const bool on = AppEnv.storeFreeMode;

  test('the mode is what the build settings say', () {
    expect(AppEnv.storeFreeMode, AppEnv.storeBuild && !AppEnv.betaAllAccess);
  }, skip: !on);

  group('the plan comes from the account, not from the build', () {
    test('a free account is on the free plan', () {
      final ProviderContainer c = ProviderContainer(overrides: <Override>[
        remoteEntitlementProvider
            .overrideWith((Ref ref) async => Entitlement.free),
      ]);
      addTearDown(c.dispose);
      expect(c.read(effectivePlanProvider), Plan.free);
    }, skip: !on);

    test('an account with Pro (bought on the website) has Pro here', () async {
      final ProviderContainer c = ProviderContainer(overrides: <Override>[
        remoteEntitlementProvider.overrideWith(
            (Ref ref) async => const Entitlement(plan: Plan.pro)),
      ]);
      addTearDown(c.dispose);
      await c.read(remoteEntitlementProvider.future);
      expect(c.read(effectivePlanProvider), Plan.pro);
    }, skip: !on);

    test('the free plan limits apply (a daret, a goal...)', () {
      expect(
          FeatureGate.evaluate(Feature.goals, plan: Plan.free, used: 2).allowed,
          isFalse);
      expect(
          FeatureGate.evaluate(Feature.goals, plan: Plan.pro, used: 2).allowed,
          isTrue);
    }, skip: !on);
  });

  group('nothing sells', () {
    testWidgets('the plans page says what Pro adds: no price, no buy button',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await tester.pumpWidget(_app(const PlansPage(), overrides: <Override>[
        remoteEntitlementProvider
            .overrideWith((Ref ref) async => Entitlement.free),
      ]));
      await tester.pump();
      expect(find.text('Pro features'), findsOneWidget);
      expect(find.textContaining('Some features are part of the Pro plan'),
          findsOneWidget);
      for (final String bad in <String>[
        r'$',
        'per month',
        'per year',
        'Upgrade',
        'Subscribe',
        'coupon',
        'Coupon',
        'trial',
        'Manage subscription',
      ]) {
        expect(find.textContaining(bad), findsNothing, reason: bad);
      }
      expect(find.byType(FilledButton), findsNothing);
      expect(find.byType(ElevatedButton), findsNothing);
      // What it adds, and in words only where it is bought.
      expect(find.text('Smart help'), findsOneWidget);
      expect(find.textContaining('80 answers a month'), findsOneWidget);
      expect(find.text('No limit'), findsWidgets);
      // Near the top and again at the end.
      final Finder where = find.textContaining(kStoreProSite);
      expect(where, findsNWidgets(2));
      // Google Play allows the words, not a direct link.
      expect(find.ancestor(of: where, matching: find.byType(InkWell)),
          findsNothing);
      for (final Text w in tester.widgetList<Text>(where)) {
        expect(w.textSpan, isNull);
      }
    }, skip: !on);

    testWidgets('a FREE account can start its free trial from the Pro page',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(780, 1800);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final _Trial trial = _Trial();
      await tester.pumpWidget(_app(const PlansPage(), overrides: <Override>[
        authControllerProvider.overrideWith(_SignedIn.new),
        remoteEntitlementProvider.overrideWith((Ref ref) async => trial.started
            ? Entitlement(
                trialPlan: Plan.pro,
                trialExpiresAt: DateTime.utc(2099, 1, 15, 12),
                trialUsed: true)
            : Entitlement.free),
        trialServiceProvider.overrideWithValue(trial),
      ]));
      await tester.pumpAndSettle();
      expect(find.text('Try Pro free for 14 days'), findsOneWidget);
      expect(find.textContaining('No card needed'), findsOneWidget);
      expect(find.textContaining(r'$'), findsNothing);
      await tester.tap(find.text('Start free trial'));
      await tester.pumpAndSettle();
      expect(trial.started, isTrue);
      expect(find.text('Start free trial'), findsNothing);
      expect(find.textContaining("You're trying Pro until"), findsWidgets);
      await tester.pump(const Duration(seconds: 6)); // the notice goes away
      await tester.pumpAndSettle();
    }, skip: !on);

    testWidgets('a used trial is not offered again',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(780, 1800);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await tester.pumpWidget(_app(const PlansPage(), overrides: <Override>[
        authControllerProvider.overrideWith(_SignedIn.new),
        remoteEntitlementProvider.overrideWith(
            (Ref ref) async => const Entitlement(trialUsed: true)),
      ]));
      await tester.pumpAndSettle();
      expect(find.text('Start free trial'), findsNothing);
      expect(find.textContaining(kStoreProSite), findsNWidgets(2));
    }, skip: !on);

    testWidgets('DGOTIX AI on Free says it is in Pro, not "0 of 0 used"',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await tester.pumpWidget(_app(const AiUsageCard(), overrides: <Override>[
        remoteEntitlementProvider
            .overrideWith((Ref ref) async => Entitlement.free),
      ]));
      await tester.pumpAndSettle();
      expect(find.textContaining('0 of 0'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.textContaining('80 answers a month'), findsOneWidget);
      expect(find.text('Pro features'), findsOneWidget);
      expect(find.textContaining(kStoreProSite), findsOneWidget);
    }, skip: !on);

    testWidgets('an account with Pro is not told where to subscribe',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await tester.pumpWidget(_app(const PlansPage(), overrides: <Override>[
        remoteEntitlementProvider.overrideWith(
            (Ref ref) async => const Entitlement(plan: Plan.pro)),
      ]));
      await tester.pumpAndSettle();
      expect(find.text("You're on Pro"), findsOneWidget);
      expect(find.textContaining(kStoreProSite), findsNothing);
    }, skip: !on);

    testWidgets('a locked feature says what it brings and opens the Pro page',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await tester.pumpWidget(_app(Builder(
          builder: (BuildContext context) => TextButton(
              onPressed: () => UpgradeSheet.show(
                  context,
                  FeatureGate.evaluate(Feature.healthDetails,
                      plan: Plan.free)),
              child: const Text('open')))));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('What helps, what hurts and what to do next'),
          findsOneWidget);
      // Where Pro is bought, in words that can't be pressed.
      final Finder where = find.textContaining(kStoreProSite);
      expect(where, findsOneWidget);
      expect(tester.widget<Text>(where).textSpan, isNull);
      await tester.tap(find.text('Discover Pro features'));
      await tester.pumpAndSettle();
      expect(find.text('Pro features'), findsOneWidget);
      expect(find.text('Smart help'), findsOneWidget);
    }, skip: !on);

    testWidgets('the upgrade pop-up is what Pro adds, with one way out',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await tester.pumpWidget(_app(Builder(
          builder: (BuildContext context) => TextButton(
              onPressed: () => UpgradePopup.show(context),
              child: const Text('open')))));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Pro features'), findsOneWidget);
      expect(find.textContaining('sign in with it'), findsOneWidget);
      expect(find.text('Not now'), findsOneWidget);
      expect(find.textContaining(r'$'), findsNothing);
      expect(find.text('Upgrade now'), findsNothing);
    }, skip: !on);

    testWidgets('a reached limit says what Pro lifts, with no button to plans',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final GateDecision d =
          FeatureGate.evaluate(Feature.goals, plan: Plan.free, used: 2);
      await tester.pumpWidget(_app(UpgradeSheet(decision: d)));
      await tester.pump();
      expect(find.textContaining('A Pro account has no limit here'),
          findsOneWidget);
      expect(find.text('See plans'), findsNothing);
      expect(find.textContaining('Upgrade to'), findsNothing);
      expect(find.textContaining(kStoreProSite), findsOneWidget);
      expect(find.text('Not now'), findsOneWidget);
    }, skip: !on);
  });
}

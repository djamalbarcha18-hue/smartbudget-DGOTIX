import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/localization/fallback_localizations.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_glass.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/billing/application/feature_gate_provider.dart';
import 'package:smartbudget/features/billing/domain/feature_gate.dart';
import 'package:smartbudget/features/notifications/application/notifications_controller.dart';
import 'package:smartbudget/features/notifications/domain/notification_feed.dart';
import 'package:smartbudget/features/notifications/presentation/notification_center.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

AppAlert _alert(AlertKind kind, AlertSeverity severity, String key) =>
    AppAlert(
      kind: kind,
      severity: severity,
      subject: key,
      focusKey: key,
      amount: Money.fromDouble(120, 'DZD'),
      route: '/budget',
    );

final List<FeedItem> _feed = <FeedItem>[
  FeedItem(
      id: 'over',
      alert: _alert(AlertKind.budgetOver, AlertSeverity.high, 'transport')),
  FeedItem(
      id: 'near',
      alert: _alert(AlertKind.budgetNear, AlertSeverity.medium, 'housing')),
  FeedItem(
      id: 'forecast',
      alert:
          _alert(AlertKind.budgetForecast, AlertSeverity.high, 'education')),
];

void main() {
  group('grouping', () {
    test('smart analyses form their own group, the rest follow severity', () {
      expect(notifGroupOf(_feed[0].alert), NotifGroup.urgent);
      expect(notifGroupOf(_feed[1].alert), NotifGroup.warning);
      expect(notifGroupOf(_feed[2].alert), NotifGroup.smart);
      expect(
          notifGroupOf(_alert(
              AlertKind.recurringUpcoming, AlertSeverity.info, 'rent')),
          NotifGroup.payments);
      expect(
          notifGroupOf(_alert(
              AlertKind.subscriptionRenewal, AlertSeverity.medium, 'netflix')),
          NotifGroup.payments);
      expect(
          notifGroupOf(
              _alert(AlertKind.backupDue, AlertSeverity.info, '')),
          NotifGroup.info);
    });
  });

  group('read state', () {
    test('marking one as read keeps the others unread and prunes old ids',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'sb_notif_seen_guest': <String>['gone'],
      });
      final ProviderContainer c = ProviderContainer();
      addTearDown(c.dispose);
      c.read(seenNotificationsProvider);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await c
          .read(seenNotificationsProvider.notifier)
          .markRead('over', <String>['over', 'near']);
      expect(c.read(seenNotificationsProvider), <String>{'over'});
      // Kept across a restart: read once, never counted again.
      final SharedPreferences p = await SharedPreferences.getInstance();
      expect(p.getStringList('sb_notif_seen_guest'), <String>['over']);
    });
  });

  group('panel', () {
    Future<List<int>> pump(
      WidgetTester tester, {
      List<FeedItem> items = const <FeedItem>[],
      Set<String> unread = const <String>{},
      bool smartAllowed = true,
      Locale locale = const Locale('en'),
    }) async {
      final List<int> marks = <int>[];
      await tester.pumpWidget(ProviderScope(
        overrides: <Override>[
          notificationsProvider.overrideWithValue(items),
          unreadNotificationsProvider.overrideWithValue(unread),
          featureGateProvider.overrideWith(
            (ref, f) => GateDecision(
              feature: f,
              allowed: smartAllowed,
              reason: smartAllowed ? GateReason.ok : GateReason.needsUpgrade,
            ),
          ),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            ...AppLocalizations.localizationsDelegates,
            ...fallbackLocalizationsDelegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(
            brightness: Brightness.dark,
            extensions: const <ThemeExtension<dynamic>>[
              DsColors.dark,
              DsGlass.dark,
            ],
          ),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 360,
                child: NotificationCenterPanel(
                  maxHeight: 520,
                  onOpen: (_) {},
                  onGo: (_) {},
                  onMarkAllRead: () => marks.add(1),
                  onPlans: () {},
                ),
              ),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      return marks;
    }

    testWidgets('groups in order: urgent, warnings, smart insights',
        (WidgetTester tester) async {
      await pump(tester, items: _feed, unread: <String>{'over', 'near'});
      final AppLocalizations l =
          await AppLocalizations.delegate.load(const Locale('en'));
      final double urgent = tester.getTopLeft(find.text(l.notifGroupUrgent)).dy;
      final double warning =
          tester.getTopLeft(find.text(l.notifGroupWarning)).dy;
      final double smart = tester.getTopLeft(find.text(l.smartAlertsTitle)).dy;
      expect(urgent, lessThan(warning));
      expect(warning, lessThan(smart));
      expect(find.text('${l.notifTabUnread} (2)'), findsOneWidget);
    });

    testWidgets('the Unread tab filters, and Mark all as read is offered',
        (WidgetTester tester) async {
      final List<int> marks =
          await pump(tester, items: _feed, unread: <String>{'near'});
      final AppLocalizations l =
          await AppLocalizations.delegate.load(const Locale('en'));
      await tester.tap(find.text('${l.notifTabUnread} (1)'));
      await tester.pumpAndSettle();
      expect(find.text(l.alertTitleBudgetNear), findsOneWidget);
      expect(find.text(l.alertTitleBudgetOver), findsNothing);
      await tester.tap(find.text(l.notifMarkAllRead));
      expect(marks, <int>[1]);
    });

    testWidgets('nothing unread: no Mark all button, a calm caught-up state',
        (WidgetTester tester) async {
      await pump(tester, items: _feed);
      final AppLocalizations l =
          await AppLocalizations.delegate.load(const Locale('en'));
      expect(find.text(l.notifMarkAllRead), findsNothing);
      await tester.tap(find.text('${l.notifTabUnread} (0)'));
      await tester.pumpAndSettle();
      expect(find.text(l.notifAllCaughtUp), findsOneWidget);
    });

    testWidgets('empty: an all-clear state; the Pro offer is apart',
        (WidgetTester tester) async {
      await pump(tester, smartAllowed: false);
      final AppLocalizations l =
          await AppLocalizations.delegate.load(const Locale('en'));
      expect(find.text(l.alertsAllClearTitle), findsOneWidget);
      expect(find.text(l.alertsAllClear), findsOneWidget);
      expect(find.text(l.smartAlertsLocked), findsOneWidget);
      expect(find.text(l.notifGroupUrgent), findsNothing);
    });

    testWidgets('Arabic (RTL) renders cleanly', (WidgetTester tester) async {
      await pump(tester,
          items: _feed,
          unread: <String>{'over'},
          locale: const Locale('ar'));
      final AppLocalizations l =
          await AppLocalizations.delegate.load(const Locale('ar'));
      expect(tester.takeException(), isNull);
      expect(find.text(l.notifMarkAllRead), findsOneWidget);
      expect(Directionality.of(tester.element(find.text(l.notifGroupUrgent))),
          TextDirection.rtl);
    });
  });
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/design_system/notifications/app_notification_card.dart';
import 'package:smartbudget/design_system/notifications/app_notification_host.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_glass.dart';

/// The unified in-app notifications (AppNotify + AppNotificationHost).
void main() {
  setUp(AppNotify.reset);

  Future<void> pumpHost(
    WidgetTester tester, {
    Brightness brightness = Brightness.dark,
    TextDirection direction = TextDirection.ltr,
    EdgeInsets padding = EdgeInsets.zero,
  }) async {
    final bool dark = brightness == Brightness.dark;
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(
        brightness: brightness,
        extensions: <ThemeExtension<dynamic>>[
          dark ? DsColors.dark : DsColors.light,
          dark ? DsGlass.dark : DsGlass.light,
        ],
      ),
      builder: (BuildContext context, Widget? child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(padding: padding),
        child: Directionality(
          textDirection: direction,
          child: AppNotificationHost(child: child!),
        ),
      ),
      home: const Scaffold(body: SizedBox.expand()),
    ));
  }

  testWidgets('shows a notification and hides it after 3 seconds',
      (WidgetTester tester) async {
    await pumpHost(tester);
    AppNotify.success('Saved');
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2500));
    expect(find.text('Saved'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
  });

  testWidgets('the close button hides it at once',
      (WidgetTester tester) async {
    await pumpHost(tester);
    AppNotify.info('Hello');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsNothing);
    expect(AppNotify.current.value, isNull);
  });

  testWidgets('a button runs its action and closes the notification',
      (WidgetTester tester) async {
    await pumpHost(tester);
    int undone = 0;
    AppNotify.success('Added',
        action: NotifyAction(label: 'Undo', onPressed: () => undone++));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(undone, 1);
    expect(find.text('Added'), findsNothing);
  });

  testWidgets('one at a time: a new message replaces the current one',
      (WidgetTester tester) async {
    await pumpHost(tester);
    AppNotify.info('First');
    await tester.pumpAndSettle();
    AppNotify.error('Second');
    await tester.pumpAndSettle();
    expect(find.text('First'), findsNothing);
    expect(find.text('Second'), findsOneWidget);
    expect(find.byType(AppNotificationCard), findsOneWidget);
  });

  testWidgets('each kind has its own icon', (WidgetTester tester) async {
    await pumpHost(tester);
    final Map<NotifyType, IconData> icons = <NotifyType, IconData>{
      NotifyType.success: Icons.check_circle_outline_rounded,
      NotifyType.error: Icons.error_outline_rounded,
      NotifyType.warning: Icons.warning_amber_rounded,
      NotifyType.info: Icons.info_outline_rounded,
    };
    for (final MapEntry<NotifyType, IconData> e in icons.entries) {
      AppNotify.show('Message ${e.key.name}', type: e.key);
      await tester.pumpAndSettle();
      expect(find.byIcon(e.value), findsOneWidget);
    }
  });

  testWidgets('stays below the status bar (SafeArea)',
      (WidgetTester tester) async {
    await pumpHost(tester, padding: const EdgeInsets.only(top: 40));
    AppNotify.warning('Careful');
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(AppNotificationCard)).dy,
        greaterThanOrEqualTo(40));
  });

  testWidgets('Arabic (RTL): the icon sits on the right of the text',
      (WidgetTester tester) async {
    await pumpHost(tester, direction: TextDirection.rtl);
    AppNotify.success('تم حفظ التغييرات');
    await tester.pumpAndSettle();
    final double icon =
        tester.getCenter(find.byIcon(Icons.check_circle_outline_rounded)).dx;
    final double text = tester.getCenter(find.text('تم حفظ التغييرات')).dx;
    expect(icon, greaterThan(text));
  });

  testWidgets('French (LTR): the icon sits on the left of the text',
      (WidgetTester tester) async {
    await pumpHost(tester);
    AppNotify.success('Modifications enregistrées');
    await tester.pumpAndSettle();
    final double icon =
        tester.getCenter(find.byIcon(Icons.check_circle_outline_rounded)).dx;
    final double text =
        tester.getCenter(find.text('Modifications enregistrées')).dx;
    expect(icon, lessThan(text));
  });

  testWidgets('renders in the light theme too', (WidgetTester tester) async {
    await pumpHost(tester, brightness: Brightness.light);
    AppNotify.error('Could not save');
    await tester.pumpAndSettle();
    expect(find.text('Could not save'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('empty messages are ignored', () {
    AppNotify.info('   ');
    expect(AppNotify.current.value, isNull);
  });

  test('no page uses the old SnackBar / ScaffoldMessenger any more', () {
    final RegExp legacy =
        RegExp(r'showSnackBar|ScaffoldMessenger\.(of|maybeOf)|SnackBar\(');
    final List<String> offenders = <String>[
      for (final FileSystemEntity f
          in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            !f.path.contains('${Platform.pathSeparator}gen${Platform.pathSeparator}') &&
            legacy.hasMatch(f.readAsStringSync()))
          f.path,
    ];
    expect(offenders, isEmpty,
        reason: 'Use AppNotify (design_system/notifications) instead.');
  });
}

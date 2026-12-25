import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/localization/fallback_localizations.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_glass.dart';
import 'package:smartbudget/features/quick_entry/presentation/quick_entry_sheet.dart';
import 'package:smartbudget/features/trips/presentation/trip_editor_sheet.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Sheets opened from a page inside a Scaffold, as the app's pages are: the
/// field being typed in must stay above the keyboard.
void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  // The phone the bug was seen on: 360 x 785, a keyboard about 320 high.
  const double height = 785;
  const double keyboard = 320;

  Future<void> open(WidgetTester tester,
      Future<void> Function(BuildContext) show) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(720, height * 2);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          ...AppLocalizations.localizationsDelegates,
          ...fallbackLocalizationsDelegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData(extensions: const <ThemeExtension<dynamic>>[
          DsColors.light,
          DsGlass.light,
        ]),
        home: Scaffold(
          body: Builder(
            builder: (BuildContext page) => TextButton(
              onPressed: () => show(page),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> raiseKeyboard(WidgetTester tester) async {
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboard * 2);
    await tester.pumpAndSettle();
  }

  testWidgets('quick entry: the field stays above the keyboard',
      (WidgetTester tester) async {
    await open(tester, QuickEntrySheet.show);
    await raiseKeyboard(tester);
    expect(tester.getRect(find.byType(TextField)).bottom,
        lessThanOrEqualTo(height - keyboard));
  });

  testWidgets('quick entry: while typing, the tips leave room for the entry',
      (WidgetTester tester) async {
    await open(tester, QuickEntrySheet.show);
    final AppLocalizations l =
        await AppLocalizations.delegate.load(const Locale('ar'));
    await raiseKeyboard(tester);
    expect(find.text(l.quickHint), findsOneWidget);
    final EditableTextState before =
        tester.state<EditableTextState>(find.byType(EditableText));
    await tester.enterText(find.byType(TextField), 'قهوة 200');
    await tester.pumpAndSettle();
    expect(find.text(l.quickHint), findsNothing);
    // Still the same field, focused: the keyboard doesn't close mid-word.
    expect(tester.state<EditableTextState>(find.byType(EditableText)), before);
    expect(before.widget.focusNode.hasFocus, isTrue);
    final Rect field = tester.getRect(find.byType(TextField));
    expect(field.top, greaterThanOrEqualTo(0));
    expect(field.bottom, lessThanOrEqualTo(height - keyboard));

    // The keyboard closed: everything is back.
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(find.text(l.quickHint), findsOneWidget);
  });

  testWidgets('a long form scrolls its field above the keyboard',
      (WidgetTester tester) async {
    await open(tester, TripEditorSheet.show);
    await tester.tap(find.byType(TextField).first);
    await raiseKeyboard(tester);
    expect(tester.getRect(find.byType(TextField).first).bottom,
        lessThanOrEqualTo(height - keyboard));
  });
}

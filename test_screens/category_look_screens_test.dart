// ignore_for_file: invalid_use_of_visible_for_testing_member
// Screenshots of the smart icon for a new category, for review before merge.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/l10n/latin_digits.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/design_system/theme/ds_theme.dart';
import 'package:smartbudget/features/auth/application/auth_controller.dart';
import 'package:smartbudget/features/billing/application/entitlement_controller.dart';
import 'package:smartbudget/features/billing/domain/plan.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/transactions/presentation/category_picker.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

Future<void> _loadFonts() async {
  final List<dynamic> manifest = json.decode(
      await rootBundle.loadString('FontManifest.json')) as List<dynamic>;
  for (final dynamic f in manifest) {
    final FontLoader loader = FontLoader(f['family'] as String);
    for (final dynamic a in f['fonts'] as List<dynamic>) {
      loader.addFont(rootBundle.load(a['asset'] as String));
    }
    await loader.load();
  }
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    LatinDigits.enforce();
    await _loadFonts();
  });

  int n = 0;
  Transaction t(String cat) => Transaction(
        id: '${n++}',
        date: DateTime(2026, 12, 1),
        type: TransactionType.expense,
        category: cat,
        amount: const Money(1000, 'EUR'),
        createdAt: DateTime(2026, 12, 1),
      );

  Future<void> open(WidgetTester tester, Plan plan, String name) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final List<Transaction> txns = <Transaction>[t('الطعام'), t('النقل')];
    await tester.pumpWidget(ProviderScope(
      overrides: <Override>[
        currentAccountIdProvider.overrideWithValue('preview'),
        effectivePlanProvider.overrideWithValue(plan),
        transactionsProvider
            .overrideWith((Ref ref) => Stream<List<Transaction>>.value(txns)),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        localizationsDelegates: const <LocalizationsDelegate<Object>>[
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DsTheme.light(lang: AppLang.ar).copyWith(
            textTheme: DsTheme.light(lang: AppLang.ar).textTheme.apply(
                fontFamily: 'SbPlexArabic',
                fontFamilyFallback: <String>['SbInter'])),
        home: Builder(
          builder: (BuildContext context) => Scaffold(
            body: Center(
              child: TextButton(
                key: const Key('open'),
                onPressed: () => CategoryPickerSheet.show(context,
                    type: TransactionType.expense, selected: 'الطعام'),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    await tester.tap(find.byKey(const Key('open')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.descendant(
            of: find.byType(AlertDialog), matching: find.byType(TextField)),
        name);
    await tester.pumpAndSettle();
  }

  testWidgets('smart icon pro', (WidgetTester tester) async {
    await open(tester, Plan.pro, 'قارورة غاز');
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/category_icon_1_pro_gas.png'));
  });

  testWidgets('smart icon pro other name', (WidgetTester tester) async {
    await open(tester, Plan.pro, 'Boulangerie');
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/category_icon_2_pro_bread.png'));
  });

  testWidgets('smart icon all icons sheet', (WidgetTester tester) async {
    await open(tester, Plan.pro, 'قارورة غاز');
    await tester.tap(find.byKey(const ValueKey<String>('allCategoryIcons')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/category_icon_3_sheet.png'));
  });

  testWidgets('smart icon free', (WidgetTester tester) async {
    await open(tester, Plan.free, 'الصيدلية');
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/category_icon_4_free.png'));
  });

  testWidgets('smart icon free sheet', (WidgetTester tester) async {
    await open(tester, Plan.free, 'الصيدلية');
    await tester.tap(find.byKey(const ValueKey<String>('allCategoryIcons')));
    await tester.pumpAndSettle();
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/category_icon_5_free_sheet.png'));
  });
}

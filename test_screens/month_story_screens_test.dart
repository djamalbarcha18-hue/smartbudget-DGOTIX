// ignore_for_file: invalid_use_of_visible_for_testing_member
// Screenshots of "Your month's story" pages, for review before "publish".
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
import 'package:smartbudget/features/budget/application/budget_controller.dart';
import 'package:smartbudget/features/budget/domain/budget_target.dart';
import 'package:smartbudget/features/month_story/presentation/month_story_page.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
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

int _n = 0;
Transaction _t(int m, int day, TransactionType type, String cat, int cents) =>
    Transaction(
      id: '${_n++}',
      date: DateTime(2026, m, day),
      type: type,
      category: cat,
      amount: Money(cents, 'EUR'),
      createdAt: DateTime(2026, m, day),
    );

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    LatinDigits.enforce();
    await _loadFonts();
  });

  final List<Transaction> txns = <Transaction>[
    _t(11, 1, TransactionType.income, 'راتب أساسي', 220000),
    _t(11, 2, TransactionType.expense, 'السكن', 60000),
    _t(11, 3, TransactionType.expense, 'الطعام', 3000),
    _t(11, 6, TransactionType.expense, 'الطعام', 4000),
    _t(11, 8, TransactionType.expense, 'النقل', 1500),
    _t(11, 10, TransactionType.expense, 'الطعام', 2500),
    _t(11, 14, TransactionType.expense, 'الفواتير', 9000),
    _t(11, 15, TransactionType.expense, 'الطعام', 3500),
    _t(11, 21, TransactionType.expense, 'النقل', 1000),
    _t(11, 27, TransactionType.expense, 'الطعام', 6000),
    _t(10, 1, TransactionType.income, 'راتب أساسي', 200000),
    _t(10, 2, TransactionType.expense, 'السكن', 160000),
  ];

  for (final Locale locale in const <Locale>[Locale('ar'), Locale('en')]) {
    testWidgets('story ${locale.languageCode}', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues(
          <String, Object>{'sb_base_currency': 'EUR'});
      await tester.pumpWidget(ProviderScope(
        overrides: <Override>[
          currentAccountIdProvider.overrideWithValue('preview'),
          transactionsProvider
              .overrideWith((Ref ref) => Stream<List<Transaction>>.value(txns)),
          budgetsProvider.overrideWith((Ref ref) =>
              Stream<List<BudgetTarget>>.value(<BudgetTarget>[
                BudgetTarget(
                    id: 'b',
                    year: 2026,
                    month: 11,
                    category: 'الطعام',
                    planned: const Money(25000, 'EUR'),
                    createdAt: DateTime(2026, 11)),
              ])),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: locale,
          localizationsDelegates: const <LocalizationsDelegate<Object>>[
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          theme: DsTheme.dark(
                  lang: locale.languageCode == 'ar' ? AppLang.ar : AppLang.en)
              .copyWith(
                  textTheme: DsTheme.dark().textTheme.apply(
                      fontFamily: 'SbPlexArabic',
                      fontFamilyFallback: <String>['SbInter'])),
          home: const MonthStoryPage(year: 2026, month: 11),
        ),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump(const Duration(seconds: 1));
      final PageController c = (tester.widget(find.byType(PageView)) as PageView)
          .controller!;
      for (int i = 0; i < 6; i++) {
        c.jumpToPage(i);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump();
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('goldens/story_${locale.languageCode}_${i + 1}.png'));
      }
    });
  }
}

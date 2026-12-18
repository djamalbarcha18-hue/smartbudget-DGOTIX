// ignore_for_file: invalid_use_of_visible_for_testing_member
// Screenshot of the category grid picker, for review before "publish".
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

  testWidgets('category picker ar', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final List<Transaction> txns = <Transaction>[
      for (int i = 0; i < 6; i++) t('الطعام'),
      for (int i = 0; i < 4; i++) t('النقل'),
      for (int i = 0; i < 3; i++) t('المطاعم'),
      t('الفواتير'),
    ];
    await tester.pumpWidget(ProviderScope(
      overrides: <Override>[
        currentAccountIdProvider.overrideWithValue('preview'),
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
    await expectLater(find.byType(MaterialApp),
        matchesGoldenFile('goldens/category_picker_ar.png'));
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/features/support/presentation/rate_app_tile.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

void main() {
  testWidgets('opens the app page on Google Play', (WidgetTester tester) async {
    final List<Uri> opened = <Uri>[];
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(
          extensions: const <ThemeExtension<dynamic>>[DsColors.dark]),
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(
        body: RateAppTile(open: (Uri u) async {
          opened.add(u);
          return true;
        }),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rate SmartBudget on Google Play'));
    await tester.pumpAndSettle();
    expect(opened.single.toString(),
        'https://play.google.com/store/apps/details?id=com.dgotix.smartbudget');
  });

  test('only in the app from the store', () {
    expect(RateAppTile.available, AppEnv.storeBuild);
  });
}

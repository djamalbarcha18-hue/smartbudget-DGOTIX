import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/design_system/components/currency_suffix.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';

void main() {
  testWidgets('an amount field with a currency stays one line high in a dialog',
      (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(extensions: const <ThemeExtension<dynamic>>[
        DsColors.dark,
      ]),
      home: const Scaffold(
        body: AlertDialog(
          title: Text('Set budget'),
          content: TextField(
            decoration: InputDecoration(
              labelText: 'Amount',
              suffixIcon: CurrencySuffix('EUR'),
            ),
          ),
        ),
      ),
    ));
    await tester.pump();
    expect(tester.getSize(find.byType(TextField)).height, lessThan(90));
    expect(find.text('EUR'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/design_system/components/trend_icon.dart';

void main() {
  test('a signed figure is kept in one left-to-right piece', () {
    expect(ltr('−45.6%'), '\u2066−45.6%\u2069');
  });

  testWidgets('trend arrows are not mirrored in right-to-left languages',
      (WidgetTester tester) async {
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.rtl,
      child: TrendIcon(Icons.trending_down_rounded),
    ));
    final BuildContext iconContext = tester.element(find.byType(Icon));
    expect(Directionality.of(iconContext), TextDirection.ltr);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/design_system/brand/dgotix_brand_lockup.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  test('only Black Gold keeps the colored logo on a dark surface', () {
    expect(BrandAssets.keepsColoredLogo(DsColors.black), isTrue);
    for (final DsColors c in <DsColors>[
      DsColors.dark,
      DsColors.light,
      DsColors.beige,
      DsColors.sage,
      DsColors.pomegranate,
    ]) {
      expect(BrandAssets.keepsColoredLogo(c), isFalse);
    }
  });

  test('on dark: the blue mark kept, only the dark letters lightened', () {
    const OnDarkLogoColors m = OnDarkLogoColors(Color(0xFFF5F0E6));
    expect(m.substitute(null, 'path', 'fill', BrandAssets.logoBlue),
        BrandAssets.logoBlue);
    expect(m.substitute(null, 'path', 'fill', const Color(0xFF111827)),
        const Color(0xFFF5F0E6));
  });

  for (final (String name, DsColors c, Brightness b) in <(String, DsColors, Brightness)>[
    ('light', DsColors.light, Brightness.light),
    ('beige', DsColors.beige, Brightness.light),
    ('sage', DsColors.sage, Brightness.light),
    ('pomegranate', DsColors.pomegranate, Brightness.light),
    ('black gold', DsColors.black, Brightness.dark),
  ]) {
    testWidgets('$name: "Budget" keeps the logo blue', (WidgetTester t) async {
      await t.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: b, extensions: <ThemeExtension<dynamic>>[c]),
        home: const Scaffold(body: Center(child: DgotixBrandLockup(badge: 'PRO'))),
      ));
      final RichText rich = t
          .widgetList<RichText>(find.byType(RichText))
          .firstWhere((RichText r) => r.text.toPlainText().contains('Budget'));
      Color? budget;
      rich.text.visitChildren((InlineSpan s) {
        if (s is TextSpan && s.text == 'Budget') budget = s.style?.color;
        return true;
      });
      expect(budget, BrandAssets.logoBlue);
    });
  }
}

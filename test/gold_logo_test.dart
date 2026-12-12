import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';

void main() {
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
}

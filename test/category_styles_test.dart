import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:smartbudget/design_system/theme/ds_theme.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/features/transactions/application/category_styles_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/transactions/presentation/category_badge.dart';

void main() {
  chartColorTests();
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('look encodes, decodes and rejects junk', () {
    final CustomCategoryLook? l = CustomCategoryLook.decode('cart|food');
    expect(l!.iconKey, 'cart');
    expect(l.familyName, 'food');
    expect(CustomCategoryLook.decode('nope'), isNull);
    expect(CustomCategoryLook.decode(null), isNull);
  });

  test('a picked look is saved, reloaded and removed', () async {
    final ProviderContainer c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(categoryStylesProvider);
    await c.read(categoryStylesProvider.notifier).set(TransactionType.expense,
        'Coffee', const CustomCategoryLook('coffee', 'food'));
    expect(c.read(categoryStylesProvider)['e:Coffee']!.iconKey, 'coffee');

    final ProviderContainer again = ProviderContainer();
    addTearDown(again.dispose);
    again.read(categoryStylesProvider);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(again.read(categoryStylesProvider)['e:Coffee']!.familyName, 'food');

    await again
        .read(categoryStylesProvider.notifier)
        .remove(TransactionType.expense, 'Coffee');
    expect(again.read(categoryStylesProvider), isEmpty);
  });

  testWidgets('the badge of a user-made category shows the picked icon',
      (WidgetTester tester) async {
    final ProviderContainer c = ProviderContainer();
    addTearDown(c.dispose);
    await c.read(categoryStylesProvider.notifier).set(TransactionType.expense,
        'Coffee', const CustomCategoryLook('coffee', 'food'));
    await tester.pumpWidget(UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        theme: DsTheme.light(),
        home: const Scaffold(
            body: CategoryBadge(
                category: 'Coffee', type: TransactionType.expense)),
      ),
    ));
    expect(find.byIcon(pickableCategoryIcons['coffee']!), findsOneWidget);
  });

  test('every pickable icon key is unique and families exclude income', () {
    // 24 first, then 32 more (Dec 2026); keys are stored, so the first 24
    // must stay as they were.
    expect(pickableCategoryIcons.length, 56);
    expect(pickableCategoryIcons.keys.take(3), <String>['cart', 'food', 'coffee']);
    expect(pickableCategoryIcons.values.toSet().length,
        pickableCategoryIcons.length);
    expect(pickableFamilies.any((CategoryFamily f) => f.isIncome), isFalse);
    expect(
        pickableIncomeFamilies.every((CategoryFamily f) => f.isIncome), isTrue);
  });
}

void chartColorTests() {
  group('chart colours follow the category families', () {
    const DsColors c = DsColors.light;
    test('built-in categories take their family colour, repeats shift', () {
      final List<Color> out = chartColorsFor(
          <String>['الطعام', 'المطاعم', 'السكن', 'الوقود'],
          TransactionType.expense,
          const <String, CustomCategoryLook>{},
          c,
          Brightness.light);
      // Each built-in category keeps its own colour, the same as its badge.
      expect(out[0], ExpenseTone.orange.light);
      expect(out[1], ExpenseTone.red.light);
      expect(out[2], ExpenseTone.brown.light);
      expect(out[3], ExpenseTone.wine.light);
      expect(out.toSet().length, 4);
    });

    test('a user-made category charts in the colour the user picked', () {
      final List<Color> out = chartColorsFor(
          <String>['Coffee'],
          TransactionType.expense,
          const <String, CustomCategoryLook>{
            'e:Coffee': CustomCategoryLook('coffee', 'lifestyle')
          },
          c,
          Brightness.light);
      expect(out.single,
          familyColor(CategoryFamily.lifestyle, c, Brightness.light));
    });

    test('one family on the ring: distinct colours, none like Other', () {
      for (final Brightness b in Brightness.values) {
        // Housing, bills, internet and repairs are all "basics" (blue);
        // instalments and insurance are "commitments" (slate).
        final List<Color> out = chartColorsFor(
            <String>[
              'السكن',
              'الفواتير',
              'الاتصالات والإنترنت',
              'الأقساط والقروض',
              'التأمين',
              'الصيانة والإصلاح',
            ],
            TransactionType.expense,
            const <String, CustomCategoryLook>{},
            c,
            b);
        expect(out.toSet().length, out.length);
        expect(out, isNot(contains(chartOtherColor(b))));
        for (final Color x in out) {
          final HSLColor h = HSLColor.fromColor(x);
          final HSLColor o = HSLColor.fromColor(chartOtherColor(b));
          // Not a grey of the same lightness as Other.
          expect(
              (h.lightness - o.lightness).abs() > 0.08 || h.saturation > 0.25,
              isTrue);
        }
      }
    });

    test('expense tones are warm; every built-in category has a tone', () {
      for (final CategoryTone t in ExpenseTone.all) {
        final double hue = HSLColor.fromColor(t.light).hue;
        // Reds, oranges, ambers, browns, pinks and plums: no greens or blues.
        expect(hue < 50 || hue > 270, isTrue, reason: '$hue');
      }
      for (final String cat in <String>['الطعام', 'السكن', 'الفواتير']) {
        expect(categoryToneOf(cat, TransactionType.expense), isNotNull);
      }
      expect(categoryToneOf('راتب أساسي', TransactionType.income),
          IncomeTone.emerald);
      for (final CategoryTone t in IncomeTone.all) {
        final double hue = HSLColor.fromColor(t.light).hue;
        // Greens, teal and blues only.
        expect(hue > 80 && hue < 240, isTrue, reason: '$hue');
      }
    });

    test('income charts use the income colours', () {
      final List<Color> out = chartColorsFor(
          <String>['راتب أساسي'],
          TransactionType.income,
          const <String, CustomCategoryLook>{},
          c,
          Brightness.light);
      expect(
          out.single, IncomeTone.emerald.light);
    });
  });
}

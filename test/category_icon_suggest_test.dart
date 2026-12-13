import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/features/transactions/domain/category_icon_suggest.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/transactions/presentation/category_badge.dart';

void main() {
  test('every icon is in exactly one group, and every group key exists', () {
    final List<String> all = <String>[
      for (final List<String> g in categoryIconGroups) ...g,
    ];
    expect(all.toSet().length, all.length);
    expect(all.toSet(), pickableCategoryIcons.keys.toSet());
  });

  test('income sees the income icons first', () {
    expect(categoryIconGroupsFor(TransactionType.income).first,
        contains('salary'));
    expect(categoryIconGroupsFor(TransactionType.expense).first,
        contains('cart'));
  });

  test('names give the icon that fits', () {
    String? top(String n) {
      final List<String> s = suggestCategoryIcons(n, max: 1);
      return s.isEmpty ? null : s.first;
    }

    expect(top('قارورة غاز'), 'gasBottle');
    expect(top('البوطة'), 'gasBottle');
    expect(top('سونلغاز'), 'bolt');
    expect(top('الخضر والفواكه'), 'vegetables');
    expect(top('الخبز'), 'bread');
    expect(top('حلاق'), 'barber');
    expect(top('الصيدلية'), 'pharmacy');
    expect(top('كراء المحل'), 'rent');
    expect(top('Loyer'), 'rent');
    expect(top('Boulangerie'), 'bread');
    expect(top('Pharmacie'), 'pharmacy');
    expect(top('Essence'), 'fuel');
    expect(top('Salaire'), 'salary');
    expect(top('Netflix'), 'subscription');
    expect(top('Taxi Yassir'), 'taxi');
    expect(top('xyz'), isNull);
    expect(top(''), isNull);
  });

  test('Latin words match from the start of a word only', () {
    expect(suggestCategoryIcons('oscar'), isNot(contains('car')));
  });

  test('every suggested icon exists and has a colour family', () {
    for (final String k in pickableCategoryIcons.keys) {
      expect(familyForIcon(k, TransactionType.expense),
          isIn(CategoryFamily.values.map((CategoryFamily f) => f.name)));
      expect(familyForIcon(k, TransactionType.income),
          isIn(pickableIncomeFamilies.map((CategoryFamily f) => f.name)));
    }
    for (final TransactionType t in TransactionType.values) {
      for (final String k in defaultCategoryIcons(t)) {
        expect(pickableCategoryIcons, contains(k));
      }
    }
  });

  test('Arabic spelling variants are one word', () {
    expect(normalizeCategoryWord('مكافأة'), normalizeCategoryWord('مكافاه'));
    expect(normalizeCategoryWord('Épargne'), 'epargne');
  });
}

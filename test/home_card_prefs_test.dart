import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/features/dashboard/application/home_card_prefs.dart';
import 'package:smartbudget/features/dashboard/presentation/home_card_palette.dart';

/// WCAG contrast of two solid colours.
double _contrast(Color a, Color b) {
  final double x = a.computeLuminance(), y = b.computeLuminance();
  return ((x > y ? x : y) + 0.05) / ((x > y ? y : x) + 0.05);
}

void main() {
  test('every card colour: words read on its lightest part', () {
    for (final HomeCardColor x in HomeCardColor.values) {
      final HomeCardPalette p =
          HomeCardPalette.of(x, const Color(0xFF1680F7));
      expect(_contrast(Colors.white, p.top), greaterThan(7), reason: x.name);
      expect(_contrast(p.soft, p.top), greaterThan(4.5), reason: x.name);
      expect(_contrast(p.softer, p.mid), greaterThan(4.5), reason: x.name);
      expect(_contrast(p.good, p.bottom), greaterThan(4.5), reason: x.name);
      expect(_contrast(HomeCardPalette.red, p.mid), greaterThan(4.5),
          reason: x.name);
    }
    expect(HomeCardPrefs.decode('ring|forest').color, HomeCardColor.forest);
  });

  test('round trip', () {
    const HomeCardPrefs p = HomeCardPrefs(
      style: HomeCardStyle.tiles,
      color: HomeCardColor.gold,
      rows: <HomeRow>[HomeRow.due, HomeRow.goals],
      hiddenRows: <HomeRow>{HomeRow.goals},
    );
    expect(HomeCardPrefs.decode(p.encode()), p);
  });

  test('nothing stored or damaged: the defaults, part by part', () {
    expect(HomeCardPrefs.decode(null), HomeCardPrefs.defaults);
    expect(HomeCardPrefs.decode('???'), HomeCardPrefs.defaults);
    final HomeCardPrefs p = HomeCardPrefs.decode('ring|nope|goals');
    expect(p.style, HomeCardStyle.ring);
    expect(p.color, HomeCardColor.theme);
    // Every row once: the stored ones first, then the missing ones.
    expect(p.rows, <HomeRow>[HomeRow.goals, HomeRow.due]);
  });

  test('a stored health row (moved to Performance) is dropped', () {
    final HomeCardPrefs p = HomeCardPrefs.decode('premium|theme|health,due|health');
    expect(p.rows, <HomeRow>[HomeRow.due, HomeRow.goals]);
    expect(p.hiddenRows, isEmpty);
  });

  test('big figure and small figures: stored, and always four different', () {
    const HomeCardPrefs p = HomeCardPrefs(
      head: HomeHead.balance,
      figures: <HomeFigure>[
        HomeFigure.spentToday,
        HomeFigure.income,
        HomeFigure.topCategory,
        HomeFigure.expense,
      ],
    );
    expect(HomeCardPrefs.decode(p.encode()), p);
    // Damaged or repeated: filled from the defaults, never twice.
    final HomeCardPrefs q =
        HomeCardPrefs.decode('premium|theme|||net|income,income,zzz');
    expect(q.head, HomeHead.net);
    expect(q.figures, <HomeFigure>[
      HomeFigure.income,
      HomeFigure.expense,
      HomeFigure.net,
      HomeFigure.savingsRate,
    ]);
  });

  test('a figure that is the big figure or a row is not on the card twice',
      () {
    expect(HomeFigure.net.sameAs(HomeHead.net), isTrue);
    expect(HomeFigure.balance.sameAs(HomeHead.balance), isTrue);
    expect(HomeFigure.income.sameAs(HomeHead.net), isFalse);
    expect(HomeFigure.goals.row, HomeRow.goals);
  });
}

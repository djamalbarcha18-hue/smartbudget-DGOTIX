import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/features/dashboard/application/home_card_prefs.dart';

void main() {
  test('round trip', () {
    const HomeCardPrefs p = HomeCardPrefs(
      style: HomeCardStyle.tiles,
      color: HomeCardColor.gold,
      rows: <HomeRow>[HomeRow.due, HomeRow.health, HomeRow.goals],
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
    expect(p.rows, <HomeRow>[HomeRow.goals, HomeRow.health, HomeRow.due]);
  });
}

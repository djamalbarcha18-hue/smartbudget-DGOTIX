import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/features/shell/nav_destinations.dart';

void main() {
  test('every page is in the menu once, or reached from one that is', () {
    final List<AppSection> shown = <AppSection>[
      ...AppMenu.main,
      ...AppMenu.monthly,
      for (final List<AppSection> f in AppMenu.folds.values) ...f,
      ...AppMenu.footer,
    ];
    expect(shown.toSet().length, shown.length); // no item twice
    for (final AppSection s in AppSection.values) {
      if (s == AppSection.plans) continue; // the upgrade card
      expect(shown.contains(s) || AppMenu.within.containsKey(s), isTrue,
          reason: '$s');
    }
  });

  test('ordered by how often: daily, monthly, then folded', () {
    expect(AppMenu.main.first, AppSection.dashboard);
    expect(AppMenu.main, contains(AppSection.transactions));
    expect(AppMenu.main.length, lessThanOrEqualTo(5));
    // Subscriptions & recurring right after the budget (owner's choice,
    // 2026-11-26), both always shown.
    expect(AppMenu.monthly.first, AppSection.monthlyBudget);
    expect(AppMenu.monthly.indexOf(AppSection.recurring), 1);
    expect(AppMenu.foldOf(AppSection.recurring), isNull);
    // Once a year or in a season: folded, last (owner's choice, 2026-12-12).
    expect(AppMenu.folds.keys.last, NavFold.occasions);
    expect(AppMenu.foldOf(AppSection.zakat), NavFold.occasions);
    expect(AppMenu.foldOf(AppSection.seasons), NavFold.occasions);
  });

  test('the page shown lights its item and opens its fold', () {
    expect(AppMenu.selectedFor('/'), AppSection.dashboard);
    expect(AppMenu.selectedFor('/expenses'), AppSection.transactions);
    expect(AppMenu.selectedFor('/guide'), AppSection.helpSupport);
    expect(AppMenu.selectedFor('/zakat'), AppSection.zakat);
    expect(AppMenu.foldOf(AppSection.zakat), NavFold.occasions);
    expect(AppMenu.foldOf(AppSection.debts), isNull);
    expect(AppMenu.foldOf(AppSection.metals), NavFold.markets);
    expect(AppMenu.foldOf(AppSection.dashboard), isNull);
  });

  test('"new" only on the Islamic features (and SmartTrip, later)', () {
    expect(
        <AppSection>{
          for (final NavDestination d in AppNav.all)
            if (d.isNew) d.section,
        },
        <AppSection>{
          AppSection.seasons,
          AppSection.zakat,
          AppSection.sadaqah,
          AppSection.trips,
        });
  });
}

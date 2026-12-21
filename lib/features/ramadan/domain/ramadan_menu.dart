import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/core/settings/islamic_features.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/features/ramadan/domain/season_slot.dart';
import 'package:smartbudget/features/seasons/domain/season.dart';

/// Today for the seasonal parts: the app's clock, or the day set for the
/// owner's preview ([AppEnv.ramadanToday]).
abstract final class SeasonClock {
  static DateTime today() {
    final DateTime n =
        DateTime.tryParse(AppEnv.ramadanToday) ?? AppClock.now();
    return DateTime(n.year, n.month, n.day);
  }
}

/// Whether the menu has "Ramadan budget" now: in season, for users who chose
/// to see the Islamic features.
abstract final class RamadanMenu {
  static bool get visible =>
      IslamicFeatures.chosen.value &&
      IslamicFeatures.enabled.value &&
      visibleOn(SeasonClock.today());

  static bool visibleOn(DateTime today) =>
      RamadanMoment.of(const <SeasonPlan>[], today).inSeason;
}

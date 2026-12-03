/// Which country profile (market) a user's zakat is computed for, and the
/// rules that apply. A market listed in [ZakatMarkets.enabled] uses its own
/// profile (official nisab, local school); every other market (Saudi Arabia,
/// Europe…) uses the global profile in the user's base currency.
library;

import 'package:smartbudget/features/zakat/domain/engine/profiles/algeria_profile.dart';
import 'package:smartbudget/features/zakat/domain/engine/profiles/global_profile.dart';
import 'package:smartbudget/features/zakat/domain/engine/zakat_profile.dart';
import 'package:smartbudget/features/zakat/domain/engine/zakat_rules.dart';
import 'package:smartbudget/features/zakat/domain/engine/zakat_settings.dart';

abstract final class ZakatMarkets {
  /// The country profiles in use. Adding one is a separate, approved step.
  static final List<ZakatProfile> enabled = <ZakatProfile>[algeriaZakatProfile];

  static ZakatProfile? byCountry(String code) {
    for (final ZakatProfile p in enabled) {
      if (p.code == code) return p;
    }
    return null;
  }

  /// The profile for [settings]: the country the user chose (the global
  /// profile when that country has none), else the one whose currency is the
  /// app's [baseCurrency], else the global profile in [baseCurrency]. Never
  /// null.
  static ZakatProfile resolve(ZakatSettings settings, String baseCurrency) {
    final String? chosen = settings.country;
    if (chosen != null) {
      // A chosen country without its own profile gets the global one, even
      // when the base currency belongs to another country's profile.
      return byCountry(chosen) ?? GlobalZakatProfile.forCurrency(baseCurrency);
    }
    for (final ZakatProfile p in enabled) {
      if (p.currency == baseCurrency) return p;
    }
    return GlobalZakatProfile.forCurrency(baseCurrency);
  }

  /// The rules for [profile] under the school in [settings]. The profile's
  /// own (approved) rules when the school is the profile's; another school's
  /// preset otherwise, marked not approved until it is reviewed for that
  /// country, so its results show as provisional.
  ///
  /// The global profile has no school choice (yet): its approved rules are
  /// used as they are, except that someone who picked the silver standard in
  /// the earlier screen keeps it.
  static ZakatRules rulesFor(ZakatProfile profile, ZakatSettings settings) {
    final ZakatRules base = profile.defaultRules;
    if (GlobalZakatProfile.isGlobal(profile)) {
      return settings.legacyStandard == 'silver'
          ? base.copyWith(
              version: '${base.version}+silver', nisabBasis: NisabBasis.silver)
          : base;
    }
    if (settings.school == base.school) return base;
    return ZakatSchools.apply(settings.school, base)
        .copyWith(version: '${base.version}+${settings.school.name}', approved: false);
  }
}

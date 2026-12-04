/// Which country profile (market) a user's zakat is computed for, and the
/// rules that apply. A market listed in [ZakatMarkets.enabled] uses its own
/// profile (official nisab, local school); every other market (Saudi Arabia,
/// Europe…) uses the global profile in the user's base currency.
library;

import 'package:smartbudget/features/zakat/domain/engine/profiles/algeria_profile.dart';
import 'package:smartbudget/features/zakat/domain/engine/profiles/global_profile.dart';
import 'package:smartbudget/features/zakat/domain/engine/profiles/saudi_profile.dart';
import 'package:smartbudget/features/zakat/domain/engine/zakat_profile.dart';
import 'package:smartbudget/features/zakat/domain/engine/zakat_rules.dart';
import 'package:smartbudget/features/zakat/domain/engine/zakat_settings.dart';

abstract final class ZakatMarkets {
  /// The country profiles in use. Adding one is a separate, approved step.
  static final List<ZakatProfile> enabled = <ZakatProfile>[
    algeriaZakatProfile,
    saudiZakatProfile,
  ];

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

  /// The schools a user can pick (each preset reviewed and approved).
  static const List<ZakatSchool> selectableSchools = <ZakatSchool>[
    ZakatSchool.hanafi,
    ZakatSchool.maliki,
    ZakatSchool.saudiFatwa,
  ];

  /// The nisab standards a user can pick in [profile]: the official amount
  /// only where the country announces one.
  static List<NisabBasis> selectableBases(ZakatProfile profile) => <NisabBasis>[
        if (profile.officialNisab.isNotEmpty) NisabBasis.official,
        NisabBasis.gold,
        NisabBasis.silver,
        NisabBasis.lowerOfTwo,
      ];

  /// The rules for [profile] under the user's choices in [settings]:
  /// - no choice: the profile's own approved rules (for the global profile,
  ///   the silver standard picked in the earlier screen is kept);
  /// - a school: that school's preset on top of the profile's rules (the
  ///   choices no school settles, like debt deduction, stay the profile's);
  /// - a nisab standard and the worn-jewellery choice on top of that. A
  ///   jewellery choice other than the school's makes the rules "custom".
  /// Every step is named in the version kept with a saved calculation.
  static ZakatRules rulesFor(ZakatProfile profile, ZakatSettings settings) {
    final ZakatRules base = profile.defaultRules;
    ZakatRules r = base;

    final ZakatSchool? school = settings.school;
    if (school != null && school != ZakatSchool.custom && school != r.school) {
      r = ZakatSchools.apply(school, r)
          .copyWith(version: '${r.version}+${school.name}');
    }

    NisabBasis? basis = settings.nisabBasis;
    if (basis == null &&
        GlobalZakatProfile.isGlobal(profile) &&
        settings.legacyStandard == 'silver') {
      basis = NisabBasis.silver;
    }
    if (basis != null &&
        basis != r.nisabBasis &&
        selectableBases(profile).contains(basis)) {
      r = r.copyWith(
        version: '${r.version}+${basis.name}',
        nisabBasis: basis,
        // The Saudi fatwa settles the nisab itself: another one is custom.
        school: r.school == ZakatSchool.saudiFatwa ? ZakatSchool.custom : null,
      );
    }

    final WornJewelryPolicy? jewelry = settings.wornJewelry;
    if (jewelry != null && jewelry != r.wornJewelry) {
      r = r.copyWith(
        version: '${r.version}+jewelry-${jewelry.name}',
        wornJewelry: jewelry,
        school: ZakatSchool.custom,
      );
    }
    return r;
  }
}

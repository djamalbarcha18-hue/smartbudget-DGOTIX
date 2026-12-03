/// Every market without its own profile (Europe, the Gulf, the Americas…):
/// one profile, in the user's base currency, with no official nisab.
///
/// The rules are the simplest to follow anywhere, so nobody is asked to pick
/// a school before seeing an answer (approved by the owner on 3 Dec 2026):
/// - nisab: 85 g of pure gold at the app's (or the user's) gold price;
/// - Hanafi on what a school settles: money acquired during the hawl joins
///   it and only the hawl's start and end count (the user needs no full
///   history), receivables expected to be repaid are added every year;
/// - debts falling due within twelve months are deducted.
/// Shown as the method followed, never as a fatwa.
library;

import 'package:smartbudget/features/zakat/domain/engine/zakat_profile.dart';
import 'package:smartbudget/features/zakat/domain/engine/zakat_rules.dart';

abstract final class GlobalZakatProfile {
  /// Not a country: ISO 3166 keeps "ZZ" for user-assigned use.
  static const String code = 'ZZ';

  static const ZakatRules rules = ZakatRules(
    version: 'intl-2026.12-hanafi',
    approved: true,
    school: ZakatSchool.hanafi,
    nisabBasis: NisabBasis.gold,
    acquiredWealth: AcquiredWealthPolicy.joinToHawl,
    nisabContinuity: NisabContinuity.startAndEnd,
    wornJewelry: WornJewelryPolicy.zakatable,
    retainedShares: RetainedSharesPolicy.zakatablePartElseFullValue,
    debtDeduction: DebtDeductionPolicy.dueWithin12Months,
    receivables: ReceivablesPolicy.yearly,
    rounding: RoundingPolicy.halfUp,
  );

  /// The profile for a user whose base currency is [currency].
  static ZakatProfile forCurrency(String currency) => ZakatProfile(
        code: code,
        currency: currency,
        officialNisab: const <OfficialNisab>[],
        defaultRules: rules,
      );

  static bool isGlobal(ZakatProfile p) => p.code == code;
}

/// Saudi Arabia: the fatwa of Ibn Baz and the Permanent Committee, the one
/// most people there follow (approved by the owner on 4 Dec 2026):
/// - nisab: the lower of 85 g of gold and 595 g of silver (silver today),
///   as decided by the Council of Senior Scholars and the Muslim World
///   League's Fiqh Academy for paper money;
/// - worn jewellery is zakatable;
/// - the user's own debts don't reduce zakat;
/// - each new sum has its own hawl, and the wealth must stay at nisab
///   throughout (Hanbali, with the majority);
/// - money lent to a solvent debtor is added every year.
/// There is no official nisab amount for individuals: it follows the gold
/// and silver prices of the zakat date. Shown as the method followed, never
/// as a fatwa.
library;

import 'package:smartbudget/features/zakat/domain/engine/zakat_profile.dart';
import 'package:smartbudget/features/zakat/domain/engine/zakat_rules.dart';

final ZakatProfile saudiZakatProfile = ZakatProfile(
  code: 'SA',
  currency: 'SAR',
  officialNisab: const <OfficialNisab>[],
  defaultRules: ZakatSchools.apply(
    ZakatSchool.saudiFatwa,
    const ZakatRules(
      version: 'sa-2026.12-lajna',
      approved: true,
      nisabBasis: NisabBasis.lowerOfTwo,
      acquiredWealth: AcquiredWealthPolicy.minimumBalance,
      nisabContinuity: NisabContinuity.throughout,
      wornJewelry: WornJewelryPolicy.zakatable,
      retainedShares: RetainedSharesPolicy.zakatablePartElseFullValue,
      debtDeduction: DebtDeductionPolicy.none,
      receivables: ReceivablesPolicy.yearly,
      rounding: RoundingPolicy.halfUp,
    ),
  ),
);

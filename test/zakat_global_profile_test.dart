import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/debts/domain/debt.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/wallets/domain/wallet.dart';
import 'package:smartbudget/features/zakat/domain/engine/profiles/algeria_profile.dart';
import 'package:smartbudget/features/zakat/domain/engine/profiles/global_profile.dart';
import 'package:smartbudget/features/zakat/domain/engine/profiles/saudi_profile.dart';
import 'package:smartbudget/features/zakat/domain/engine/zakat_engine.dart';
import 'package:smartbudget/features/zakat/domain/engine/zakat_market.dart';
import 'package:smartbudget/features/zakat/domain/engine/zakat_profile.dart';
import 'package:smartbudget/features/zakat/domain/engine/zakat_record.dart';
import 'package:smartbudget/features/zakat/domain/engine/zakat_rules.dart';
import 'package:smartbudget/features/zakat/domain/engine/zakat_settings.dart';
import 'package:smartbudget/features/zakat/domain/zakat_assembler.dart';

/// EUR and SAR both have 2 decimals.
int cents(num whole) => (whole * 100).round();

final DateTime today = DateTime(2026, 12, 3);

/// More than a lunar year before [today].
final DateTime start = DateTime(2025, 11, 1);
final DateTime created = DateTime(2025, 1, 1);

Wallet general(num whole, String cur) =>
    Wallet.general(cur, opening: Money(cents(whole), cur));

Goal goal(String id, num whole, String cur) => Goal(
    id: id,
    name: id,
    target: Money(cents(whole * 2), cur),
    saved: Money(cents(whole), cur),
    createdAt: created);

Debt debt(String id, DebtType type, num whole, String cur, {DateTime? due}) =>
    Debt(
        id: id,
        party: 'p',
        type: type,
        original: Money(cents(whole), cur),
        paid: Money(0, cur),
        dueDate: due,
        createdAt: created);

ZakatOutcome run(String cur, ZakatSources sources, ZakatSettings s,
    {DateTime? date}) {
  final ZakatProfile p = ZakatMarkets.resolve(s, cur);
  return ZakatEngine.compute(ZakatAssembler.build(
          profile: p,
          rules: ZakatMarkets.rulesFor(p, s),
          settings: s,
          sources: sources,
          zakatDate: date ?? today)
      .zakatCase);
}

ZakatSettings eurPrices({DateTime? hawl}) => ZakatSettings(
      hawlStart: hawl ?? start,
      goldPerPureGramMinor: cents(132.5),
      priceCurrency: 'EUR',
    );

void main() {
  group('market resolution', () {
    test('Algeria keeps its own profile', () {
      expect(ZakatMarkets.resolve(ZakatSettings.empty, 'DZD'),
          same(algeriaZakatProfile));
      expect(ZakatMarkets.resolve(const ZakatSettings(country: 'DZ'), 'EUR'),
          same(algeriaZakatProfile));
    });

    test('every other currency gets the global profile in that currency', () {
      for (final String cur in <String>['EUR', 'USD', 'GBP', 'AED', 'KWD']) {
        final ZakatProfile p = ZakatMarkets.resolve(ZakatSettings.empty, cur);
        expect(GlobalZakatProfile.isGlobal(p), isTrue);
        expect(p.currency, cur);
        expect(p.officialNisab, isEmpty);
      }
      // A country without a profile falls back too, never to null.
      final ZakatProfile ae =
          ZakatMarkets.resolve(const ZakatSettings(country: 'AE'), 'AED');
      expect(GlobalZakatProfile.isGlobal(ae), isTrue);
    });

    test('the global rules are approved and need no school choice', () {
      final ZakatProfile p = ZakatMarkets.resolve(ZakatSettings.empty, 'EUR');
      // ZakatSettings.empty says Maliki (Algeria's default): ignored here.
      final ZakatRules r = ZakatMarkets.rulesFor(p, ZakatSettings.empty);
      expect(r, same(GlobalZakatProfile.rules));
      expect(r.approved, isTrue);
      expect(r.school, ZakatSchool.hanafi);
      expect(r.nisabBasis, NisabBasis.gold);
      expect(r.acquiredWealth, AcquiredWealthPolicy.joinToHawl);
      expect(r.nisabContinuity, NisabContinuity.startAndEnd);
      expect(r.receivables, ReceivablesPolicy.yearly);
      expect(r.debtDeduction, DebtDeductionPolicy.dueWithin12Months);
      expect(r.rateBasisPoints, 250);
    });

    test('the silver standard picked in the earlier screen is kept', () {
      final ZakatProfile p = ZakatMarkets.resolve(ZakatSettings.empty, 'EUR');
      final ZakatRules r = ZakatMarkets.rulesFor(
          p, const ZakatSettings(legacyStandard: 'silver'));
      expect(r.nisabBasis, NisabBasis.silver);
      expect(r.approved, isTrue);
    });
  });

  group('the spreadsheet case, done right (EUR)', () {
    // Wallets hold 263,200 (54,000 of it set aside for a goal), 48,000 lent
    // to a reliable friend, 205,000 owed and due within the year.
    final ZakatSources sources = ZakatSources(
      wallets: <Wallet>[general(263200, 'EUR')],
      goals: <Goal>[goal('car', 54000, 'EUR')],
      debts: <Debt>[
        debt('lent', DebtType.lent, 48000, 'EUR'),
        debt('loan', DebtType.borrowed, 205000, 'EUR',
            due: DateTime(2027, 3, 1)),
      ],
    );

    test('net 106,200, nisab 11,262.50, zakat 2,655 after a full hawl', () {
      final ZakatOutcome o = run('EUR', sources, eurPrices());
      expect(o.currency, 'EUR');
      expect(o.nisab?.amountMinor, cents(11262.5));
      expect(o.baseMinor, cents(106200)); // the goal is not counted twice
      expect(o.dueMinor, cents(2655));
      expect(o.obligatoryNow, isTrue);
      expect(o.status, ZakatStatus.final_);
    });

    test('before the hawl ends it is an estimate, not an obligation', () {
      final ZakatOutcome o =
          run('EUR', sources, eurPrices(hawl: DateTime(2026, 7, 8)));
      expect(o.obligatoryNow, isFalse);
      expect(o.has(ZakatIssueCode.beforeHawlEnd), isTrue);
    });

    test('a debt due beyond twelve months is not deducted', () {
      final ZakatOutcome o = run(
          'EUR',
          ZakatSources(
            wallets: <Wallet>[general(20000, 'EUR')],
            debts: <Debt>[
              debt('mortgage', DebtType.borrowed, 15000, 'EUR',
                  due: DateTime(2030, 1, 1)),
            ],
          ),
          eurPrices());
      expect(o.baseMinor, cents(20000));
    });

    test('a doubtful loan stays out of the base', () {
      final ZakatOutcome o = run(
          'EUR',
          ZakatSources(
            wallets: <Wallet>[general(20000, 'EUR')],
            debts: <Debt>[debt('lent', DebtType.lent, 10000, 'EUR')],
          ),
          ZakatSettings(
            hawlStart: start,
            goldPerPureGramMinor: cents(132.5),
            priceCurrency: 'EUR',
            doubtfulReceivables: const <String>{'lent'},
          ));
      expect(o.baseMinor, cents(20000));
    });

    test('a year of income is not "surplus": only what is held counts', () {
      // 50,000 earned and 45,000 spent during the hawl: 5,000 is held.
      final ZakatOutcome o = run(
          'EUR',
          ZakatSources(
            wallets: <Wallet>[general(0, 'EUR')],
            transactions: <Transaction>[
              Transaction(
                  id: 'in',
                  date: DateTime(2026, 1, 10),
                  type: TransactionType.income,
                  category: 'x',
                  amount: Money(cents(50000), 'EUR'),
                  createdAt: DateTime(2026, 1, 10)),
              Transaction(
                  id: 'out',
                  date: DateTime(2026, 5, 10),
                  type: TransactionType.expense,
                  category: 'x',
                  amount: Money(cents(45000), 'EUR'),
                  createdAt: DateTime(2026, 5, 10)),
            ],
          ),
          eurPrices());
      expect(o.baseMinor, cents(5000));
    });
  });

  group('the user picks the method', () {
    final ZakatProfile eur = ZakatMarkets.resolve(ZakatSettings.empty, 'EUR');

    test('a school: its approved preset, debts still as the profile says', () {
      final ZakatRules r = ZakatMarkets.rulesFor(
          eur, const ZakatSettings(school: ZakatSchool.maliki));
      expect(r.school, ZakatSchool.maliki);
      expect(r.approved, isTrue);
      expect(r.version, 'intl-2026.12-hanafi+maliki');
      expect(r.nisabContinuity, NisabContinuity.throughout);
      expect(r.wornJewelry, WornJewelryPolicy.exempt);
      expect(r.debtDeduction, DebtDeductionPolicy.dueWithin12Months);
    });

    test('the silver standard, and no official nisab outside Algeria', () {
      expect(
          ZakatMarkets.rulesFor(
                  eur, const ZakatSettings(nisabBasis: NisabBasis.silver))
              .nisabBasis,
          NisabBasis.silver);
      expect(ZakatMarkets.selectableBases(eur), <NisabBasis>[
        NisabBasis.gold,
        NisabBasis.silver,
        NisabBasis.lowerOfTwo
      ]);
      expect(
          ZakatMarkets.rulesFor(
                  eur, const ZakatSettings(nisabBasis: NisabBasis.official))
              .nisabBasis,
          NisabBasis.gold);
      expect(ZakatMarkets.selectableBases(algeriaZakatProfile).first,
          NisabBasis.official);
    });

    test('a jewellery choice against the school makes the method custom', () {
      final ZakatRules r = ZakatMarkets.rulesFor(eur,
          const ZakatSettings(wornJewelry: WornJewelryPolicy.exempt));
      expect(r.school, ZakatSchool.custom);
      expect(r.wornJewelry, WornJewelryPolicy.exempt);
      expect(r.approved, isTrue);
    });

    test('a school stored before the choice existed is ignored', () {
      final ZakatSettings old = ZakatSettings.fromJson(
          <String, dynamic>{'v': 2, 'school': 'maliki'});
      expect(old.school, isNull);
      expect(ZakatMarkets.rulesFor(eur, old), same(GlobalZakatProfile.rules));
      final ZakatSettings now = ZakatSettings.fromJson(
          <String, dynamic>{'v': 3, 'school': 'maliki'});
      expect(now.school, ZakatSchool.maliki);
    });

    test('the choice changes the result at once', () {
      final ZakatSources sources =
          ZakatSources(wallets: <Wallet>[general(20000, 'EUR')]);
      final ZakatOutcome gold = run('EUR', sources, eurPrices());
      final ZakatOutcome silver = run(
          'EUR',
          sources,
          eurPrices().copyWith(
              nisabBasis: NisabBasis.silver,
              silverPerPureGramMinor: cents(1.37)));
      expect(gold.nisab?.amountMinor, cents(11262.5));
      expect(silver.nisab?.amountMinor, cents(815.15));
      expect(silver.dueMinor, gold.dueMinor);
    });
  });

  group('saving to the history', () {
    final ZakatSources sources =
        ZakatSources(wallets: <Wallet>[general(20000, 'EUR')]);

    test('only once the hawl start is set and the hawl has ended', () {
      expect(
          ZakatRecord.canConfirm(run('EUR', sources,
              const ZakatSettings(goldPerPureGramMinor: 13250, priceCurrency: 'EUR'))),
          isFalse);
      expect(
          ZakatRecord.canConfirm(
              run('EUR', sources, eurPrices(hawl: DateTime(2026, 7, 8)))),
          isFalse);
      expect(ZakatRecord.canConfirm(run('EUR', sources, eurPrices())), isTrue);
    });

    test('the same result saved twice is listed once', () {
      final ZakatSettings s = eurPrices();
      final ZakatProfile p = ZakatMarkets.resolve(s, 'EUR');
      final ZakatAssembly a = ZakatAssembler.build(
          profile: p,
          rules: ZakatMarkets.rulesFor(p, s),
          settings: s,
          sources: sources,
          zakatDate: today);
      final ZakatOutcome o = ZakatEngine.compute(a.zakatCase);
      ZakatRecord rec(String id, int minute) => ZakatRecord.fromOutcome(
          o, a.zakatCase,
          id: id, savedAt: DateTime(2026, 12, 3, 10, minute))!;
      List<Object?> h = <Object?>[];
      for (final String id in <String>['a', 'b', 'c']) {
        h = ZakatHistory.append(h, rec(id, id.codeUnitAt(0)));
      }
      expect(h, hasLength(3)); // stored entries are never removed
      final List<ZakatRecord> shown = ZakatHistory.read(h);
      expect(shown, hasLength(1));
      expect(shown.single.id, 'a');
    });
  });

  group('Saudi Arabia (Ibn Baz and the Permanent Committee)', () {
    ZakatSettings sarPrices({double gold = 500, double silver = 5}) =>
        ZakatSettings(
          hawlStart: start,
          goldPerPureGramMinor: cents(gold),
          silverPerPureGramMinor: cents(silver),
          priceCurrency: 'SAR',
        );

    test('the approved defaults', () {
      final ZakatRules r = saudiZakatProfile.defaultRules;
      expect(r.approved, isTrue);
      expect(r.school, ZakatSchool.saudiFatwa);
      expect(r.nisabBasis, NisabBasis.lowerOfTwo);
      expect(r.wornJewelry, WornJewelryPolicy.zakatable);
      expect(r.debtDeduction, DebtDeductionPolicy.none);
      expect(r.acquiredWealth, AcquiredWealthPolicy.minimumBalance);
      expect(r.nisabContinuity, NisabContinuity.throughout);
      expect(r.receivables, ReceivablesPolicy.yearly);
      expect(ZakatMarkets.rulesFor(saudiZakatProfile, ZakatSettings.empty),
          same(r));
    });

    test('the nisab is the lower of gold and silver', () {
      final ZakatSources s =
          ZakatSources(wallets: <Wallet>[general(10000, 'SAR')]);
      // 595 x 5 = 2,975 < 85 x 500 = 42,500: silver sets it.
      final ZakatOutcome o = run('SAR', s, sarPrices());
      expect(o.nisab?.basis, NisabBasis.silver);
      expect(o.nisab?.amountMinor, cents(2975));
      expect(o.nisabMet, isTrue);
      expect(o.dueMinor, cents(250));
      // Were silver dearer, gold would set it.
      final ZakatOutcome g = run('SAR', s, sarPrices(gold: 20, silver: 100));
      expect(g.nisab?.basis, NisabBasis.gold);
      expect(g.nisab?.amountMinor, cents(1700));
    });

    test('both prices are needed', () {
      final ZakatOutcome o = run(
          'SAR',
          ZakatSources(wallets: <Wallet>[general(10000, 'SAR')]),
          ZakatSettings(
              hawlStart: start,
              goldPerPureGramMinor: cents(500),
              priceCurrency: 'SAR'));
      expect(o.status, ZakatStatus.incomplete);
      expect(o.has(ZakatIssueCode.missingSilverPrice), isTrue);
    });

    test('debts are not deducted', () {
      final ZakatOutcome o = run(
          'SAR',
          ZakatSources(
            wallets: <Wallet>[general(10000, 'SAR')],
            debts: <Debt>[
              debt('loan', DebtType.borrowed, 6000, 'SAR',
                  due: DateTime(2026, 12, 1)),
            ],
          ),
          sarPrices());
      expect(o.baseMinor, cents(10000));
    });

    test('another school or nisab can still be picked', () {
      final ZakatRules hanafi = ZakatMarkets.rulesFor(
          saudiZakatProfile, const ZakatSettings(school: ZakatSchool.hanafi));
      expect(hanafi.school, ZakatSchool.hanafi);
      expect(hanafi.approved, isTrue);
      final ZakatRules gold = ZakatMarkets.rulesFor(
          saudiZakatProfile, const ZakatSettings(nisabBasis: NisabBasis.gold));
      expect(gold.nisabBasis, NisabBasis.gold);
      expect(gold.school, ZakatSchool.custom);
    });

    test('the same method can be picked elsewhere', () {
      final ZakatProfile eur = ZakatMarkets.resolve(ZakatSettings.empty, 'EUR');
      final ZakatRules r = ZakatMarkets.rulesFor(
          eur, const ZakatSettings(school: ZakatSchool.saudiFatwa));
      expect(r.school, ZakatSchool.saudiFatwa);
      expect(r.nisabBasis, NisabBasis.lowerOfTwo);
      expect(r.debtDeduction, DebtDeductionPolicy.none);
    });
  });

  group('no price, no answer', () {
    test('without a gold price the result is incomplete, never "due"', () {
      final ZakatOutcome o = run(
          'USD',
          ZakatSources(wallets: <Wallet>[general(500000, 'USD')]),
          ZakatSettings(hawlStart: start));
      expect(o.status, ZakatStatus.incomplete);
      expect(o.has(ZakatIssueCode.missingGoldPrice), isTrue);
      expect(o.obligatoryNow, isFalse);
    });
  });
}

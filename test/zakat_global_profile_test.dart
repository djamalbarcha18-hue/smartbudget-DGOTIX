import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/debts/domain/debt.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/wallets/domain/wallet.dart';
import 'package:smartbudget/features/zakat/domain/engine/profiles/algeria_profile.dart';
import 'package:smartbudget/features/zakat/domain/engine/profiles/global_profile.dart';
import 'package:smartbudget/features/zakat/domain/engine/zakat_engine.dart';
import 'package:smartbudget/features/zakat/domain/engine/zakat_market.dart';
import 'package:smartbudget/features/zakat/domain/engine/zakat_profile.dart';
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
      for (final String cur in <String>['EUR', 'SAR', 'USD', 'GBP', 'AED']) {
        final ZakatProfile p = ZakatMarkets.resolve(ZakatSettings.empty, cur);
        expect(GlobalZakatProfile.isGlobal(p), isTrue);
        expect(p.currency, cur);
        expect(p.officialNisab, isEmpty);
      }
      // A country without a profile falls back too, never to null.
      final ZakatProfile sa =
          ZakatMarkets.resolve(const ZakatSettings(country: 'SA'), 'SAR');
      expect(GlobalZakatProfile.isGlobal(sa), isTrue);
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

  group('no price, no answer', () {
    test('without a gold price the result is incomplete, never "due"', () {
      final ZakatOutcome o = run(
          'SAR',
          ZakatSources(wallets: <Wallet>[general(500000, 'SAR')]),
          ZakatSettings(hawlStart: start));
      expect(o.status, ZakatStatus.incomplete);
      expect(o.has(ZakatIssueCode.missingGoldPrice), isTrue);
      expect(o.obligatoryNow, isFalse);
    });
  });
}

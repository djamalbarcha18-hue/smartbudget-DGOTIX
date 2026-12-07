/// Next month's subscription charges, as the monthly report lists them.
library;

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/features/recurring/domain/recurring_rule.dart';
import 'package:smartbudget/features/reports/data/report_document.dart';
import 'package:smartbudget/features/reports/data/report_pdf.dart';
import 'package:smartbudget/features/reports/domain/report_figures.dart';
import 'package:smartbudget/features/reports/domain/report_period.dart';
import 'package:smartbudget/features/reports/domain/report_range.dart';
import 'package:smartbudget/features/reports/domain/report_renewals.dart';
import 'package:smartbudget/features/subscriptions/domain/subscription.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

typedef _Item = ({Subscription sub, RecurringRule? rule});

_Item _item(
  String name, {
  RecurrenceFrequency every = RecurrenceFrequency.monthly,
  DateTime? start,
  int minor = 1299,
  bool autoRenew = true,
  SubscriptionStatus status = SubscriptionStatus.active,
  bool active = true,
}) {
  final DateTime s = start ?? DateTime(2026, 11, 5);
  return (
    sub: Subscription(
      id: 'sub-$name',
      ruleId: 'sub-$name',
      kind: SubscriptionKind.digital,
      provider: name,
      autoRenew: autoRenew,
      status: status,
      createdAt: DateTime(2026, 11),
      updatedAt: DateTime(2026, 11),
    ),
    rule: RecurringRule(
      id: 'sub-$name',
      type: TransactionType.expense,
      category: 'الاشتراكات',
      amount: Money(minor, 'EUR'),
      frequency: every,
      startDate: s,
      lastPosted: s.subtract(const Duration(days: 1)),
      active: active,
      createdAt: DateTime(2026, 11),
    ),
  );
}

void main() {
  final DateTime now = DateTime(2026, 12, 7);

  test('lists next month\'s charges, soonest first', () {
    final List<UpcomingCharge> r = ReportRenewals.inMonth(<_Item>[
      _item('Spotify', start: DateTime(2026, 11, 20)),
      _item('Netflix', start: DateTime(2026, 11, 5)),
    ], year: 2027, month: 1, now: now);
    expect(r.map((UpcomingCharge c) => c.name), <String>['Netflix', 'Spotify']);
    expect(r.first.first, DateTime(2027, 1, 5));
    expect(r.first.count, 1);
    expect(r.first.total, const Money(1299, 'EUR'));
  });

  test('a weekly plan counts every charge in the month', () {
    final List<UpcomingCharge> r = ReportRenewals.inMonth(<_Item>[
      _item('Gym',
          every: RecurrenceFrequency.weekly,
          start: DateTime(2026, 12, 3),
          minor: 1000),
    ], year: 2027, month: 1, now: now);
    expect(r.single.count, greaterThanOrEqualTo(4));
    expect(r.single.total.minorUnits, 1000 * r.single.count);
  });

  test('a yearly plan not due that month is left out', () {
    expect(
        ReportRenewals.inMonth(<_Item>[
          _item('Cloud',
              every: RecurrenceFrequency.yearly, start: DateTime(2026, 6, 1)),
        ], year: 2027, month: 1, now: now),
        isEmpty);
  });

  test('ended, not renewing or paused subscriptions are left out', () {
    expect(
        ReportRenewals.inMonth(<_Item>[
          _item('A', status: SubscriptionStatus.ended),
          _item('B', autoRenew: false),
          _item('C', active: false),
        ], year: 2027, month: 1, now: now),
        isEmpty);
  });

  test('a month already over has nothing to warn about', () {
    expect(
        ReportRenewals.inMonth(<_Item>[_item('Netflix')],
            year: 2026, month: 11, now: now),
        isEmpty);
  });

  test('the monthly report prints them, in the reader\'s language', () {
    final ReportFigures f = ReportFigures.build(
      range: const ReportRange(
          period: ReportPeriod.monthly, year: 2026, sub: 12),
      currency: 'EUR',
      transactions: const <Transaction>[],
      budgets: const [],
      renewals: ReportRenewals.inMonth(<_Item>[_item('Netflix')],
          year: 2027, month: 1, now: now),
    );
    ReportPdfData doc(AppLang lang) => ReportDocument.build(
          figures: f,
          l: lookupAppLocalizations(Locale(lang.code)),
          lang: lang,
          now: now,
        );
    final ReportPdfData en = doc(AppLang.en);
    expect(en.hasRenewals, isTrue);
    expect(en.renewalsTitle, 'Subscriptions renewing in January');
    expect(en.renewals.single.label, 'Netflix');
    expect(en.renewals.single.value, startsWith('5 Jan'));
    expect(en.renewals.single.value, contains('12.99'));
    expect(doc(AppLang.ar).renewalsTitle, contains('يناير'));
  });
}

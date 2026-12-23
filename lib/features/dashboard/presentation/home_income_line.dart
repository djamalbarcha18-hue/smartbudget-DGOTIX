import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/money_privacy.dart';
import 'package:smartbudget/features/dashboard/application/dashboard_controller.dart';
import 'package:smartbudget/features/income/domain/income_route.dart';
import 'package:smartbudget/features/recurring/application/recurring_controller.dart';
import 'package:smartbudget/features/recurring/domain/recurring_rule.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The line under a home card's big figure: the month's extra income and,
/// with an active recurring salary, the days until it comes (never
/// guessed). Null when there is neither, or for the year view.
String? homeIncomeLine(
  WidgetRef ref,
  AppLocalizations l, {
  required DashboardScope scope,
  required String currency,
  required bool masked,
}) {
  if (scope != DashboardScope.month) return null;
  final DateTime now = AppClock.now();
  final int year = ref.watch(selectedYearProvider);
  final int month = ref.watch(selectedMonthProvider).clamp(1, 12);
  final bool current = year == now.year && month == now.month;
  final List<Transaction> all =
      ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[];
  final int extra = IncomeRouting.extraIncome(all, year, month, currency);
  final int? toSalary = current
      ? IncomeRouting.daysToSalary(
          ref.watch(recurringRulesProvider).valueOrNull ??
              const <RecurringRule>[],
          now)
      : null;
  if (extra <= 0 && toSalary == null) return null;
  return <String>[
    if (extra > 0)
      l.dashExtraIncome(masked
          ? MoneyPrivacy.mask
          : ltr(MoneyFormatter.format(Money(extra, currency)))),
    if (toSalary != null) l.dashDaysToSalary(toSalary),
  ].join(' · ');
}

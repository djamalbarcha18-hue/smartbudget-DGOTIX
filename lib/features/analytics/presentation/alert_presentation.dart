import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/features/analytics/domain/alerts.dart';
import 'package:smartbudget/features/metals/domain/metal_holding.dart';
import 'package:smartbudget/features/metals/presentation/metal_text.dart';
import 'package:smartbudget/features/seasons/presentation/season_text.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';

/// The display-ready form of an [AppAlert] (localized + formatted). Shared by
/// the dashboard alerts section and the top-bar notifications bell so the
/// mapping lives in one place.
class AlertView {
  const AlertView({
    required this.color,
    required this.icon,
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.route,
  });

  final Color color;
  final IconData icon;
  final String title;
  final String description;
  final String actionLabel;
  final String route;
}

/// Maps an [AppAlert] to localized text, a severity color and an icon.
AlertView describeAlert(BuildContext context, AppAlert a) {
  final DsColors c = context.dsColors;
  final AppLocalizations l = AppLocalizations.of(context);
  final AppLang lang = appLangOf(context);

  final (Color color, IconData icon) = switch (a.severity) {
    AlertSeverity.high => (c.expense, Icons.error_outline_rounded),
    AlertSeverity.medium => (c.warning, Icons.warning_amber_rounded),
    AlertSeverity.info => (c.brand, Icons.info_outline_rounded),
    AlertSeverity.success => (c.income, Icons.check_circle_outline_rounded),
  };

  final String subject = a.subject.isEmpty
      ? ''
      : a.subject.startsWith('season:')
          ? seasonName(l, seasonKindFromKey(a.subject), '')
          : a.subject.startsWith('metal:')
              ? MetalText.name(
                  l, MetalX.byName(a.subject.substring(6)) ?? Metal.gold)
              : Catalog.label(a.subject, lang: lang);
  final String amount = ltr(MoneyFormatter.format(a.amount));
  final DateTime now = AppClock.now();
  final DateTime? when = a.date;
  final bool tomorrow = when != null &&
      DateTime(when.year, when.month, when.day) ==
          DateTime(now.year, now.month, now.day + 1);
  final String date = when == null ? '' : isoDate(when);
  final String typical =
      a.compareAmount == null ? '' : ltr(MoneyFormatter.format(a.compareAmount!));
  final String top = subject.isEmpty ? '' : ' ${l.digestTopCategory(subject)}';

  final String title = switch (a.kind) {
    AlertKind.budgetOver => l.alertTitleBudgetOver,
    AlertKind.budgetNear => l.alertTitleBudgetNear,
    AlertKind.netNegative => l.alertTitleNetNegative,
    AlertKind.savingsLow => l.alertTitleSavingsLow,
    AlertKind.goalOverdue => l.alertTitleGoalOverdue,
    AlertKind.goalUrgent => l.alertTitleGoalUrgent,
    AlertKind.goalSaving => l.alertTitleGoalSaving,
    AlertKind.recurringUpcoming => l.alertTitleRecurringUpcoming,
    AlertKind.recurringConfirm => l.alertTitleRecurringConfirm,
    AlertKind.backupDue => l.alertTitleBackupDue,
    AlertKind.budgetForecast => l.alertTitleBudgetForecast,
    AlertKind.unusualExpense => l.alertTitleUnusualExpense,
    AlertKind.categorySpike => l.alertTitleCategorySpike,
    AlertKind.weeklyDigest => l.alertTitleWeeklyDigest,
    AlertKind.monthlyDigest => l.alertTitleMonthlyDigest,
    AlertKind.seasonApproaching => l.alertTitleSeason,
    AlertKind.daretPayment => l.alertTitleDaretPayment,
    AlertKind.daretPayout => l.alertTitleDaretPayout,
    AlertKind.metalPrice => l.alertTitleMetalPrice(subject),
    AlertKind.subscriptionRenewal => l.alertTitleSubRenewal,
    AlertKind.subscriptionTrialEnd => l.alertTitleSubTrial,
    AlertKind.subscriptionEnds => l.alertTitleSubEnds,
    AlertKind.tripStarted => l.alertTitleTripStarted,
    AlertKind.tripDayOver => l.alertTitleTripDayOver,
    AlertKind.tripEnded => l.alertTitleTripEnded,
    AlertKind.debtDue => l.alertTitleDebtDue,
    AlertKind.debtOverdue => l.alertTitleDebtOverdue,
    AlertKind.zakatHawl => l.alertTitleZakatHawl,
    AlertKind.goalMilestone => (a.ratio ?? 0) >= 1
        ? l.alertTitleGoalReached
        : l.alertTitleGoalHalf,
  };
  final bool today = when != null &&
      DateTime(when.year, when.month, when.day) ==
          DateTime(now.year, now.month, now.day);
  final bool past = when != null &&
      DateTime(when.year, when.month, when.day)
          .isBefore(DateTime(now.year, now.month, now.day));
  final String description = switch (a.kind) {
    AlertKind.budgetOver => l.alertBudgetOver(subject, amount),
    AlertKind.budgetNear => l.alertBudgetNear(subject, amount),
    AlertKind.netNegative => l.alertNetNegative(amount),
    AlertKind.savingsLow => l.alertSavingsLow,
    AlertKind.goalOverdue => l.alertGoalOverdue(subject, amount),
    AlertKind.goalUrgent => l.alertGoalUrgent(subject, amount),
    AlertKind.goalSaving => l.alertGoalSaving(a.subject, amount),
    AlertKind.recurringUpcoming => tomorrow
        ? l.alertRecurringTomorrow(subject, amount)
        : l.alertRecurringUpcoming(subject, amount, date),
    AlertKind.recurringConfirm => l.alertRecurringConfirm(subject, date),
    AlertKind.backupDue => l.alertBackupDue,
    AlertKind.budgetForecast => l.alertBudgetForecast(subject, amount),
    AlertKind.unusualExpense =>
      l.alertUnusualExpense(amount, subject, date, typical),
    AlertKind.categorySpike => l.alertCategorySpike(subject, amount, typical),
    AlertKind.weeklyDigest => (a.compareAmount == null
            ? l.alertWeeklyDigestFirst(amount)
            : l.alertWeeklyDigest(amount,
                _change(a.amount.minorUnits, a.compareAmount!.minorUnits))) +
        top,
    AlertKind.monthlyDigest => l.alertMonthlyDigest(
            when == null ? '' : DateFormat('yyyy-MM').format(when),
            typical,
            amount,
            a.ratio == null ? '—' : '${(a.ratio! * 100).round()}%') +
        top,
    AlertKind.seasonApproaching => l.alertSeason(
        subject, a.date == null ? 0 : _daysFrom(now, a.date!), amount),
    AlertKind.daretPayment => tomorrow
        ? l.alertDaretPaymentTomorrow(amount, subject)
        : l.alertDaretPayment(amount, subject, date),
    AlertKind.daretPayout => tomorrow
        ? l.alertDaretPayoutTomorrow(amount, subject)
        : l.alertDaretPayout(amount, subject, date),
    AlertKind.metalPrice => l.alertMetalPrice(subject, amount, typical),
    AlertKind.subscriptionRenewal => tomorrow
        ? l.alertSubRenewalTomorrow(subject, amount)
        : l.alertSubRenewal(subject, amount, date),
    AlertKind.subscriptionTrialEnd => tomorrow
        ? l.alertSubTrialTomorrow(subject, amount)
        : l.alertSubTrial(subject, amount, date),
    AlertKind.subscriptionEnds => tomorrow
        ? l.alertSubEndsTomorrow(subject)
        : l.alertSubEnds(subject, date),
    AlertKind.tripStarted => l.alertTripStarted(subject),
    AlertKind.tripDayOver => l.alertTripDayOver(subject, amount),
    AlertKind.tripEnded => l.alertTripEnded(subject),
    // A debt names the person as the user typed it.
    AlertKind.debtDue => today
        ? l.alertDebtDueToday(a.subject, amount)
        : l.alertDebtDue(a.subject, amount, date),
    AlertKind.debtOverdue => l.alertDebtOverdue(a.subject, amount, date),
    AlertKind.zakatHawl => !(past || today)
        ? l.alertZakatHawl(date)
        : a.amount.minorUnits > 0
            ? l.alertZakatHawlDue(amount)
            : l.alertZakatHawlDone,
    // The goal's name as the user typed it.
    AlertKind.goalMilestone => (a.ratio ?? 0) >= 1
        ? l.alertGoalReached(a.subject)
        : l.alertGoalHalf(a.subject),
  };
  final String action = switch (a.route) {
    '/budget' => l.actionViewBudget,
    '/goals' => l.actionViewGoals,
    '/health' => l.actionViewHealth,
    '/recurring' => l.actionViewRecurring,
    '/settings' => l.actionOpenSettings,
    '/transactions' => l.actionViewTransactions,
    '/seasons' => l.actionViewSeasons,
    '/daret' => l.actionViewDaret,
    '/metals' => l.actionViewMetals,
    '/debts' => l.navDebts,
    '/zakat' => l.navZakat,
    final String r when r.startsWith('/trips') => l.actionViewTrip,
    _ => l.actionViewReport,
  };

  return AlertView(
    color: color,
    icon: icon,
    title: title,
    description: description,
    actionLabel: action,
    route: a.route,
  );
}

int _daysFrom(DateTime now, DateTime d) => DateTime(d.year, d.month, d.day)
    .difference(DateTime(now.year, now.month, now.day))
    .inDays;

/// Week-over-week change as a signed percentage, e.g. "+12%" or "−8%".
String _change(int now, int before) {
  if (before <= 0) return '—';
  final int pct = ((now - before) * 100 / before).round();
  if (pct > 0) return '+$pct%';
  if (pct < 0) return '−${-pct}%';
  return '0%';
}

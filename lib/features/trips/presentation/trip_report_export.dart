import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';
import 'package:smartbudget/features/reports/data/report_fonts.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/trips/data/trip_report_pdf.dart';
import 'package:smartbudget/features/trips/domain/trip.dart';
import 'package:smartbudget/features/trips/domain/trip_item.dart';
import 'package:smartbudget/features/trips/domain/trip_report.dart';
import 'package:smartbudget/features/trips/presentation/trip_text.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Amounts with the currency code ("1,250.00 TRY"): every code prints in
/// any font, unlike some currency signs.
String _coded(Money m) =>
    '${MoneyFormatter.format(m, withSymbol: false)} ${m.currencyCode}';

/// The trip's expense report, worded in the app's language.
TripPdfData tripPdfData({
  required AppLocalizations l,
  required AppLang lang,
  required String locale,
  required String place,
  required String dates,
  required TripReport r,
  required List<Transaction> txns,
  required DateTime now,
  String? logoSvg,
}) {
  final Trip t = r.trip;
  final String cur = r.currency;
  final DateFormat day = DateFormat.yMMMd(locale);
  final List<Transaction> list = TripMath.expensesOf(t, txns)
    ..sort((Transaction a, Transaction b) => a.date.compareTo(b.date));
  final Money? left = r.difference;
  return TripPdfData(
    title: l.tripPdfTitle,
    tripName: t.name,
    details: <String>[
      // A dash reads from-to in both directions; the PDF has no isolates.
      t.origin == null ? place : '${t.origin} – $place',
      dates,
      if (t.travelers > 1) l.tripTravelersCount(t.travelers),
    ].join(' · '),
    generated: l.tripPdfGenerated(day.format(now)),
    summaryTitle: l.tripPdfSummary,
    summary: <TripPdfLine>[
      if (r.hasBudget) (l.tripBudget, _coded(r.budget!)),
      (l.tripSpent, _coded(r.spent)),
      if (left != null)
        (
          left.minorUnits >= 0 ? l.tripSavedLabel : l.tripOverBudget,
          _coded(Money(left.minorUnits.abs(), left.currencyCode)),
        ),
      (l.tripDailyAverage, _coded(r.dailyAverage)),
      if (r.perPerson != null)
        (l.tripTravelers, l.tripPerPerson(_coded(r.perPerson!))),
      (l.tripPdfCount, '${r.expenseCount}'),
    ],
    itemsTitle: l.tripPdfItems,
    items: <TripPdfLine>[
      for (final TripItemShare s in r.categories)
        (
          tripItemLabel(l, s.item),
          '${_coded(s.amount)}  ·  ${(s.share * 100).round()}%',
        ),
    ],
    expensesTitle: l.tripPdfExpenses,
    headDate: l.tripPdfDate,
    headItem: l.tripPdfItem,
    headPaid: l.tripPdfPaid,
    headValue: l.tripPdfValue(cur),
    expenses: <TripPdfExpense>[
      for (final Transaction x in list)
        () {
          final Money? v = x.inCurrency(cur)?.amount;
          String? rate;
          if (x.amount.currencyCode != cur && v != null && v.minorUnits > 0) {
            final double k = x.amount.asDouble / v.asDouble;
            rate = '1 $cur = ${k.toStringAsFixed(k >= 100 ? 2 : 4)} '
                '${x.amount.currencyCode}';
          }
          return TripPdfExpense(
            date: day.format(x.date),
            item: '${tripItemLabel(l, TripItems.of(x.category, t.kind))} · '
                '${Catalog.label(x.category, lang: lang)}',
            description: x.description,
            paid: _coded(x.amount),
            value: v == null ? '—' : _coded(v),
            rate: rate,
          );
        }(),
    ],
    qrNote: l.tripPdfQr,
    qrLink: AppConfig.appShareUrl,
    isRtl: lang.rtl,
    logoSvg: logoSvg,
  );
}

/// Makes the report on the device and hands it to the system (share sheet
/// on a phone, download on the web). The paid plan's report PDF.
Future<void> exportTripReport(
    BuildContext context, TripReport r, List<Transaction> txns,
    {required String place}) async {
  final AppLocalizations l = AppLocalizations.of(context);
  if (!PlanLimits.allow(context, Feature.reportPdf)) return;
  final AppLang lang = appLangOf(context);
  final String locale = Localizations.localeOf(context).toString();
  final String dates = tripDates(context, r.trip);
  try {
    final ReportFontSet faces = ReportFonts.forLanguage(lang);
    Future<pw.Font> face(String path) async =>
        pw.Font.ttf(await rootBundle.load(path));
    String? logo;
    try {
      logo = await rootBundle.loadString(BrandAssets.dgotixColored);
    } catch (_) {
      // The wordmark in type stands in.
    }
    final Uint8List bytes = await TripReportPdf.build(
      tripPdfData(
        l: l,
        lang: lang,
        locale: locale,
        place: place,
        dates: dates,
        r: r,
        txns: txns,
        now: AppClock.now(),
        logoSvg: logo,
      ),
      base: await face(faces.base),
      bold: await face(faces.bold),
      fallback: <pw.Font>[
        for (final String path in faces.fallback) await face(path),
      ],
    );
    final String safe = r.trip.name
        .replaceAll(RegExp(r'[^\p{L}\p{N} _.-]', unicode: true), '')
        .trim();
    await Printing.sharePdf(
        bytes: bytes,
        filename: 'SmartBudget-Trip-${safe.isEmpty ? 'report' : safe}.pdf');
  } catch (_) {
    AppNotify.error(l.tripShareFailed);
  }
}

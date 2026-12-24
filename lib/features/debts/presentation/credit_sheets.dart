import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/design_system/components/amount_dialog.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/debts/domain/credit_ledger.dart';
import 'package:smartbudget/features/debts/domain/debt.dart';
import 'package:smartbudget/features/debts/domain/debt_calculator.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/wallets/application/wallets_controller.dart';
import 'package:smartbudget/features/wallets/domain/wallet.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// Pays (part of) a shop tab: asks the amount (what is left, by default)
/// and takes it from the default wallet when it is in the tab's currency,
/// else from the first wallet that is. No expense is recorded: the
/// purchases already were.
Future<void> payCreditDebt(
    BuildContext context, WidgetRef ref, Debt debt) async {
  final AppLocalizations l = AppLocalizations.of(context);
  final Money left = DebtCalculator.remaining(debt);
  final String currency = debt.original.currencyCode;
  final double? v = await showAmountDialog(
    context,
    title: l.creditPayTitle(debt.party),
    initial: left.minorUnits > 0 ? left.asDouble : null,
    currency: currency,
  );
  if (v == null || v <= 0) return;
  int minor = Money.fromDouble(v, currency).minorUnits;
  if (left.minorUnits > 0 && minor > left.minorUnits) minor = left.minorUnits;
  final List<Wallet> wallets = ref.read(walletsProvider);
  final String preferred = ref.read(effectiveDefaultWalletProvider);
  String walletId = Wallet.generalId;
  if (ref.read(walletCurrencyProvider(preferred)) == currency) {
    walletId = preferred;
  } else {
    for (final Wallet w in wallets) {
      if (w.currency == currency) {
        walletId = w.id;
        break;
      }
    }
  }
  final Money paid = Money(minor, currency);
  await ref.read(walletActionsProvider).payCredit(
        walletId: walletId,
        debtId: debt.id,
        amount: paid,
        note: l.creditPayNote(debt.party),
      );
  AppNotify.success(l.creditPaidDone(MoneyFormatter.format(paid), debt.party));
}

/// A shop tab's purchases and payments, newest first.
class CreditHistorySheet extends ConsumerWidget {
  const CreditHistorySheet({super.key, required this.debt});
  final Debt debt;

  static Future<void> show(BuildContext context, Debt debt) =>
      showModalBottomSheet<void>(
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (BuildContext ctx) => CreditHistorySheet(debt: debt),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final Locale locale = Localizations.localeOf(context);
    final List<Transaction> bought = CreditLedger.purchases(debt,
        ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[]);
    final List<WalletMove> paid = CreditLedger.payments(debt,
        ref.watch(walletMovesProvider).valueOrNull ?? const <WalletMove>[]);

    Widget row(String title, DateTime date, String amount, Color color) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title,
                        style: t.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    Text(dayText(locale, date),
                        style: t.labelSmall?.copyWith(color: c.textMuted)),
                  ],
                ),
              ),
              Text(amount,
                  style: t.titleSmall
                      ?.copyWith(color: color, fontWeight: FontWeight.w700)),
            ],
          ),
        );

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.8),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(DsSpacing.lg),
          children: <Widget>[
            Text(debt.party, style: t.titleLarge),
            const SizedBox(height: DsSpacing.xs),
            Text(
                '${l.debtRemaining}: '
                '${MoneyFormatter.format(DebtCalculator.remaining(debt))}',
                style: t.bodyMedium?.copyWith(color: c.textMuted)),
            const SizedBox(height: DsSpacing.lg),
            Text(l.creditPurchases, style: t.titleSmall),
            if (bought.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: DsSpacing.sm),
                child: Text(l.creditNoPurchases,
                    style: t.bodySmall?.copyWith(color: c.textMuted)),
              ),
            for (final Transaction x in bought)
              row(
                  x.description.isNotEmpty
                      ? x.description
                      : Catalog.label(x.category, lang: appLangOf(context)),
                  x.date,
                  MoneyFormatter.format(x.amount),
                  c.expense),
            if (paid.isNotEmpty) ...<Widget>[
              const SizedBox(height: DsSpacing.lg),
              Text(l.creditPayments, style: t.titleSmall),
              for (final WalletMove m in paid)
                row(
                    l.creditPay,
                    m.date,
                    MoneyFormatter.format(
                        Money(-m.amount.minorUnits, m.amount.currencyCode)),
                    c.income),
            ],
          ],
        ),
      ),
    );
  }
}

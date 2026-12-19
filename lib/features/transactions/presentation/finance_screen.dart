import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/tokens/ds_breakpoints.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/receipts/application/receipt_scan_controller.dart';
import 'package:smartbudget/features/receipts/presentation/receipt_scan_button.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/transactions/presentation/transaction_editor_sheet.dart';
import 'package:smartbudget/features/transactions/presentation/transactions_list.dart';
import 'package:smartbudget/features/quick_entry/presentation/quick_entry_sheet.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/features/smart_guide/domain/smart_guide.dart';
import 'package:smartbudget/features/smart_guide/presentation/smart_guide_target.dart';

/// Shared screen for Transactions / Income / Expenses: a title, the add
/// action(s) and the searchable list below.
class FinanceScreen extends StatelessWidget {
  const FinanceScreen(
      {super.key, required this.title, this.type, this.range});

  final String title;
  final TransactionType? type;

  /// Only these days (both included); null for all.
  final DateTimeRange? range;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final bool isMobile = context.isMobile;

    // All transactions: a page to look through and search. Adding has one
    // door in the app, the floating + (quick entry, which also opens the
    // full income and expense forms and the receipt scan), here and on the
    // home page alike.
    if (type == null) {
      final DsColors c = context.dsColors;
      return Stack(
        children: <Widget>[
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(DsSpacing.pageGutter,
                  DsSpacing.pageGutter, DsSpacing.pageGutter, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(title,
                      style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(color: context.dsColors.onPage)),
                  const SizedBox(height: DsSpacing.md),
                  const Expanded(
                      child: TransactionsListView(bottomRoom: 96)),
                ],
              ),
            ),
          ),
          PositionedDirectional(
            end: DsSpacing.lg,
            bottom: DsSpacing.lg,
            child: SmartGuideTarget(
              anchor: GuideAnchor.addIncome,
              child: SmartGuideTarget(
                anchor: GuideAnchor.addExpense,
                child: FloatingActionButton(
                  heroTag: 'transactions-quick-entry',
                  elevation: 2,
                  shape: const CircleBorder(),
                  tooltip: l.quickTitle,
                  backgroundColor: c.brand,
                  foregroundColor: c.onBrand,
                  onPressed: () => QuickEntrySheet.show(context),
                  child: const Icon(Icons.add_rounded, size: 30),
                ),
              ),
            ),
          ),
        ],
      );
    }

    final List<Widget> addButtons = <Widget>[
      if (type == null)
        DsButton(
          label: l.quickTitle,
          icon: Icons.bolt_rounded,
          variant: DsButtonVariant.secondary,
          onPressed: () => QuickEntrySheet.show(context),
        ),
      if (type == null || type == TransactionType.income)
        SmartGuideTarget(
          anchor: GuideAnchor.addIncome,
          child: DsButton(
            label: l.addIncome,
            icon: Icons.south_west_rounded,
            variant: type == null
                ? DsButtonVariant.secondary
                : DsButtonVariant.primary,
            onPressed: () => TransactionEditorSheet.show(
              context,
              type: TransactionType.income,
            ),
          ),
        ),
      if (type == null || type == TransactionType.expense)
        SmartGuideTarget(
          anchor: GuideAnchor.addExpense,
          child: DsButton(
            label: l.addExpense,
            icon: Icons.north_east_rounded,
            variant: type == null
                ? DsButtonVariant.secondary
                : DsButtonVariant.primary,
            onPressed: () => TransactionEditorSheet.show(
              context,
              type: TransactionType.expense,
            ),
          ),
        ),
      if (type == null || type == TransactionType.expense)
        Consumer(
          builder: (BuildContext context, WidgetRef ref, _) =>
              ref.watch(receiptScanEnabledProvider)
                  ? const ReceiptScanButton()
                  : const SizedBox.shrink(),
        ),
    ];

    return Padding(
      padding: const EdgeInsets.all(DsSpacing.pageGutter),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (isMobile) ...<Widget>[
            Text(title, style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(color: context.dsColors.onPage)),
            const SizedBox(height: DsSpacing.md),
            Wrap(spacing: DsSpacing.sm, runSpacing: DsSpacing.sm, children: addButtons),
          ] else
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(title,
                      style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(color: context.dsColors.onPage)),
                ),
                for (final Widget b in addButtons) ...<Widget>[
                  b,
                  const SizedBox(width: DsSpacing.sm),
                ],
              ],
            ),
          const SizedBox(height: DsSpacing.lg),
          Expanded(child: TransactionsListView(type: type, range: range)),
        ],
      ),
    );
  }
}

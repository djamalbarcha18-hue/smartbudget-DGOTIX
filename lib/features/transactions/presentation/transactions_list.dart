import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/design_system/components/ds_states.dart';
import 'package:smartbudget/design_system/components/latin_digits_formatter.dart';
import 'package:smartbudget/design_system/theme/page_ink.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/recurring/domain/recurrence_engine.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/design_system/components/ds_skeleton.dart';
import 'package:smartbudget/features/sync/application/data_loading.dart';
import 'package:smartbudget/features/sync/presentation/page_skeleton.dart';
import 'package:smartbudget/features/transactions/presentation/category_badge.dart';
import 'package:smartbudget/features/transactions/presentation/transaction_editor_sheet.dart';
import 'package:smartbudget/features/wallets/application/wallets_controller.dart';
import 'package:smartbudget/features/wallets/domain/wallet.dart';
import 'package:smartbudget/features/wallets/presentation/wallet_text.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/features/transactions/presentation/first_entry_buttons.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/core/time/app_clock.dart';

/// A searchable, filterable list of transactions. When [type] is null it shows
/// income + expense with filter chips; otherwise it is locked to one kind.
class TransactionsListView extends ConsumerStatefulWidget {
  const TransactionsListView(
      {super.key, this.type, this.bottomRoom = 0, this.range});

  final TransactionType? type;

  /// Only the entries of these days (both included), shown as a chip that
  /// clears it; null for all of them.
  final DateTimeRange? range;

  /// Space under the last row (for a floating button over the list).
  final double bottomRoom;

  @override
  ConsumerState<TransactionsListView> createState() =>
      _TransactionsListViewState();
}

class _TransactionsListViewState extends ConsumerState<TransactionsListView> {
  final TextEditingController _search = TextEditingController();
  TransactionType? _filter; // used only when widget.type == null

  @override
  void initState() {
    super.initState();
    _filter = widget.type;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final AsyncValue<List<Transaction>> async = ref.watch(transactionsProvider);
    if (async.hasError && !async.hasValue) {
      return PageLoadError(
          onRetry: () => ref.invalidate(transactionsProvider));
    }
    // Rows on the device show at once; the skeleton only stands in while
    // they are still being read, or on a new device until the cloud copy
    // arrives.
    final bool waiting = awaitingData(async,
        cloudPending: ref.watch(firstCloudCopyPendingProvider));
    final List<Transaction> all = async.valueOrNull ?? const <Transaction>[];
    final TransactionType? effective = widget.type ?? _filter;
    final String q = _search.text.trim().toLowerCase();
    final DateTimeRange? range = widget.range;
    final List<Transaction> items = all.where((Transaction t) {
      if (effective != null && t.type != effective) return false;
      if (range != null) {
        final DateTime d = DateTime(t.date.year, t.date.month, t.date.day);
        if (d.isBefore(range.start) || d.isAfter(range.end)) return false;
      }
      if (q.isEmpty) return true;
      return t.description.toLowerCase().contains(q) ||
          t.category.toLowerCase().contains(q);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _SearchBar(controller: _search, onChanged: (_) => setState(() {})),
        if (range != null) ...<Widget>[
          const SizedBox(height: DsSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InputChip(
              label: Text(l.homeWeekRange(
                  shortDayText(Localizations.localeOf(context), range.start),
                  shortDayText(Localizations.localeOf(context), range.end))),
              onDeleted: () => GoRouter.of(context).go(
                  GoRouterState.of(context).uri.path),
            ),
          ),
        ],
        if (widget.type == null) ...<Widget>[
          const SizedBox(height: DsSpacing.md),
          _FilterChips(
            value: _filter,
            onChanged: (TransactionType? v) => setState(() => _filter = v),
          ),
        ],
        const SizedBox(height: DsSpacing.md),
        Expanded(
          child: waiting
              ? const SingleChildScrollView(
                  physics: NeverScrollableScrollPhysics(),
                  child: PageSkeleton(
                    child: DsSkeletonList(
                        count: 8, gap: DsSpacing.sm, framed: true),
                  ),
                )
              : items.isEmpty
              ? DsEmpty(
                  title: all.isEmpty
                      ? l.emptyTransactionsTitle
                      : l.noResults,
                  message: all.isEmpty ? l.emptyTransactionsMessage : null,
                  icon: Icons.receipt_long_outlined,
                  // Nothing yet: start right here.
                  action: all.isEmpty ? const FirstEntryButtons() : null,
                )
              : _DayGroupedList(
                  items: items, bottomRoom: widget.bottomRoom),
        ),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.controller, required this.onChanged});
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    return TextField(
      inputFormatters: LatinDigitsFormatter.only,
      controller: controller,
      onChanged: onChanged,
      style: Theme.of(context).textTheme.bodyMedium,
      decoration: InputDecoration(
        hintText: l.searchTransactions,
        prefixIcon: Icon(Icons.search_rounded, size: 18, color: c.textFaint),
        filled: true,
        fillColor: c.surfaceMuted,
        isDense: true,
        enabledBorder: OutlineInputBorder(
          borderRadius: DsRadius.brMd,
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: DsRadius.brMd,
          borderSide: BorderSide(color: c.brand),
        ),
      ),
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({required this.value, required this.onChanged});
  final TransactionType? value;
  final ValueChanged<TransactionType?> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;

    // One control the width of the page, in three equal parts.
    Widget part(String label, TransactionType? v, Color color) {
      final bool selected = value == v;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(v),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: selected
                    ? color.withValues(alpha: 0.16)
                    : Colors.transparent,
                borderRadius: DsRadius.brSm,
                border: Border.all(
                    color: selected ? color : Colors.transparent),
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: selected ? color : c.textMuted,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surfaceMuted,
        borderRadius: DsRadius.brMd,
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: <Widget>[
          part(l.filterAll, null, c.brand),
          part(l.filterIncome, TransactionType.income, c.income),
          part(l.filterExpense, TransactionType.expense, c.expense),
        ],
      ),
    );
  }
}

/// The records under a heading per day ("Today", "Yesterday", then the
/// date), newest first.
class _DayGroupedList extends StatelessWidget {
  const _DayGroupedList({required this.items, required this.bottomRoom});
  final List<Transaction> items;
  final double bottomRoom;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final Locale locale = Localizations.localeOf(context);
    final DateTime now = AppClock.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    final List<Transaction> sorted = List<Transaction>.of(items)
      ..sort((Transaction a, Transaction b) => b.date.compareTo(a.date));

    String heading(DateTime day) {
      final int diff = today.difference(day).inDays;
      if (diff == 0) return l.quickToday;
      if (diff == 1) return l.quickYesterday;
      return dayText(locale, day);
    }

    final List<Widget> rows = <Widget>[];
    DateTime? current;
    for (final Transaction t in sorted) {
      final DateTime day = DateTime(t.date.year, t.date.month, t.date.day);
      if (current == null || day != current) {
        current = day;
        rows.add(Padding(
          padding: EdgeInsetsDirectional.only(
              top: rows.isEmpty ? 0 : DsSpacing.md,
              bottom: DsSpacing.sm,
              start: DsSpacing.xs),
          child: Text(
            heading(day),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: context.inkMuted,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ));
      } else {
        rows.add(const SizedBox(height: DsSpacing.sm));
      }
      rows.add(TransactionTile(txn: t, showDate: false));
    }

    return ListView(
      padding: EdgeInsets.only(bottom: DsSpacing.md + bottomRoom),
      children: rows,
    );
  }
}

/// A single transaction row (tap to edit, menu to delete).
class TransactionTile extends ConsumerWidget {
  const TransactionTile({super.key, required this.txn, this.showDate = true});
  final Transaction txn;

  /// Off under a day heading, which already says the date.
  final bool showDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<Wallet> wallets = ref.watch(walletsProvider);
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    final Color accent = txn.isIncome ? c.income : c.expense;
    final String sign = txn.isIncome ? '+' : '−';
    final String category = Catalog.label(txn.category,
        lang: appLangOf(context));

    return Material(
      color: c.surface,
      borderRadius: DsRadius.brMd,
      child: InkWell(
        borderRadius: DsRadius.brMd,
        onTap: () =>
            TransactionEditorSheet.show(context, type: txn.type, existing: txn),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DsSpacing.md,
            vertical: DsSpacing.md,
          ),
          child: Row(
            children: <Widget>[
              CategoryBadge(category: txn.category, type: txn.type),
              const SizedBox(width: DsSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      txn.description.isEmpty ? category : txn.description,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: c.textPrimary, fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: <Widget>[
                        if (txn.splitId != null) ...<Widget>[
                          Tooltip(
                            message: l.splitBadge,
                            child: Icon(Icons.call_split_rounded,
                                size: 12, color: c.textFaint),
                          ),
                          const SizedBox(width: 4),
                        ],
                        if (RecurrenceEngine.isRecurring(txn)) ...<Widget>[
                          Tooltip(
                            message: l.recurringBadge,
                            child: Icon(Icons.event_repeat_outlined,
                                size: 12, color: c.textFaint),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Text(
                            <String>[
                              // The title is the category when there is no
                              // description: not twice.
                              if (txn.description.isNotEmpty &&
                                  txn.description.trim() != category.trim())
                                category,
                              if (showDate) isoDate(txn.date),
                              if (wallets.length > 1)
                                walletName(
                                    l,
                                    wallets.firstWhere(
                                        (Wallet w) =>
                                            w.id ==
                                            WalletMath.resolve(txn.walletId, <String>{
                                              for (final Wallet x in wallets) x.id,
                                            }),
                                        orElse: () => wallets.first)),
                            ].join(' · '),
                            style: Theme.of(context).textTheme.labelMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: DsSpacing.sm),
              Text(
                ltr('$sign ${MoneyFormatter.format(txn.amount)}'),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert_rounded, size: 18, color: c.textFaint),
                color: c.bgElevated,
                onSelected: (String v) async {
                  if (v == 'edit') {
                    await TransactionEditorSheet.show(context,
                        type: txn.type, existing: txn);
                  } else if (v == 'delete') {
                    await _confirmDelete(context, ref, l);
                  }
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(value: 'edit', child: Text(l.edit)),
                  PopupMenuItem<String>(value: 'delete', child: Text(l.delete)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
  ) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l.deleteTxnTitle),
        content: Text(l.deleteTxnBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(transactionActionsProvider).delete(txn.id);
    }
  }
}

/// The days asked for in a link (`?from=2026-12-08&to=2026-12-14`, both
/// included), or null when the link has none or they don't read as days.
DateTimeRange? daysFromQuery(Map<String, String> q) {
  final DateTime? from = DateTime.tryParse(q['from'] ?? '');
  final DateTime? to = DateTime.tryParse(q['to'] ?? '');
  if (from == null || to == null || to.isBefore(from)) return null;
  return DateTimeRange(
      start: DateTime(from.year, from.month, from.day),
      end: DateTime(to.year, to.month, to.day));
}

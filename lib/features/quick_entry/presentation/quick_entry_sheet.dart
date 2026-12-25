import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/above_keyboard.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/quick_entry/domain/bank_message.dart';
import 'package:smartbudget/features/quick_entry/domain/quick_entry_parser.dart';
import 'package:smartbudget/features/quick_entry/presentation/shared_text_listener.dart';
import 'package:smartbudget/features/quick_entry/presentation/voice_input_button.dart';
import 'package:smartbudget/features/receipts/application/receipt_scan_controller.dart';
import 'package:smartbudget/features/receipts/presentation/receipt_scan_button.dart';
import 'package:smartbudget/features/transactions/application/custom_categories_controller.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/transactions/presentation/transaction_editor_sheet.dart';
import 'package:smartbudget/features/wallets/application/base_value.dart';
import 'package:smartbudget/features/wallets/application/wallets_controller.dart';
import 'package:smartbudget/features/wallets/domain/wallet.dart';
import 'package:smartbudget/features/wallets/presentation/wallet_text.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/features/privacy/application/privacy_controller.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';

/// "Quick entry": type "قهوة 200" (or several, separated by «،») and save.
class QuickEntrySheet extends ConsumerStatefulWidget {
  const QuickEntrySheet({super.key, this.date});

  /// The day the full income / expense forms start on (the month the home
  /// page shows); null is today.
  final DateTime? date;

  static Future<void> show(BuildContext context, {DateTime? date}) {
    // Figures on the screen behind stay hidden while the entry is open.
    return PrivacyController.whileEntering(
      context,
      () => showModalBottomSheet<void>(
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => AboveKeyboard(
          child: QuickEntrySheet(date: date),
        ),
      ),
    );
  }

  @override
  ConsumerState<QuickEntrySheet> createState() => _QuickEntrySheetState();
}

class _QuickEntrySheetState extends ConsumerState<QuickEntrySheet> {
  final TextEditingController _text = TextEditingController();
  List<QuickEntry> _entries = const <QuickEntry>[];

  /// True while the microphone is open, so the sheet says it is listening.
  bool _listening = false;

  /// Words heard replace what the microphone put there before, never what was
  /// typed by hand, so a correction isn't wiped by the next partial result.
  String _typed = '';

  void _heard(String text, {required bool done}) {
    final String all = _typed.isEmpty ? text : '$_typed $text';
    _text.value = TextEditingValue(
      text: all,
      selection: TextSelection.collapsed(offset: all.length),
    );
    _parse(all);
    // What was heard becomes part of the text once the engine is sure, so
    // the next turn adds to it instead of replacing it.
    if (done) _typed = all;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _parse(String v) {
    // A pasted bank message: read as one payment or deposit.
    final QuickEntry? bank = _fromBankMessage(v);
    if (bank != null || _bank) {
      setState(() {
        _bank = bank != null;
        _entries = bank == null ? const <QuickEntry>[] : <QuickEntry>[bank];
      });
      if (bank != null) return;
    }
    final CustomCategories cc = ref.read(customCategoriesProvider);
    setState(() => _entries = QuickEntryParser.parseAll(v,
        today: AppClock.now(),
        customIncome: cc.income,
        customExpense: cc.expense,
        wallets: ref.read(walletsProvider),
        defaultWalletId: ref.read(effectiveDefaultWalletProvider)));
  }

  /// True while the text is read as a pasted bank message.
  bool _bank = false;

  QuickEntry? _fromBankMessage(String v) {
    if (!BankMessageParser.looksLikeMessage(v)) return null;
    final DateTime today = AppClock.now();
    final BankMessage? m = BankMessageParser.parse(v, today: today);
    if (m == null) return null;
    final d = draftFromMessage(
      m,
      wallets: ref.read(walletsProvider),
      baseCurrency: ref.read(baseCurrencyProvider),
      today: today,
    );
    return QuickEntry(
      type: d.type,
      amount: m.amount,
      category: d.draft.category ?? QuickEntryParser.other,
      description: m.merchant ?? '',
      date: m.date ?? today,
      recognized: d.draft.category != null,
      walletId: d.draft.walletId,
      currency: m.currency,
    );
  }

  /// A currency was named but the entry's wallet holds another one (no wallet
  /// in that currency): it can't be saved as typed.
  bool _noWallet(QuickEntry e) =>
      e.currency != null &&
      ref.read(walletCurrencyProvider(
              e.walletId ?? ref.read(effectiveDefaultWalletProvider))) !=
          e.currency;

  /// Set while saving: a second tap can't save the same thing twice.
  bool _saving = false;

  Future<void> _save(AppLocalizations l) async {
    if (_saving) return;
    _saving = true;
    try {
      if (_entries.isEmpty || _entries.any(_noWallet)) return;
      final TransactionActions actions = ref.read(transactionActionsProvider);
      final List<String> ids = <String>[];
      final String fallbackWallet = ref.read(effectiveDefaultWalletProvider);
      for (final QuickEntry e in _entries) {
        final String wallet = e.walletId ?? fallbackWallet;
        final String cur = ref.read(walletCurrencyProvider(wallet));
        final Money money = Money.fromDouble(e.amount, cur);
        final String id = '${TransactionActions.newId()}-${ids.length}';
        ids.add(id);
        await actions.add(Transaction(
          id: id,
          date: e.date,
          type: e.type,
          category: e.category,
          amount: money,
          baseAmount: ref.read(baseValueProvider)(money),
          description: e.description,
          walletId: wallet == Wallet.generalId ? null : wallet,
          createdAt: AppClock.now(),
        ));
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      AppNotify.success(
        l.quickAdded(ids.length),
        action: NotifyAction(
          label: l.quickUndo,
          onPressed: () {
            for (final String id in ids) {
              actions.delete(id);
            }
          },
        ),
      );
    } finally {
      _saving = false;
    }
  }

  /// Closes the quick entry and opens the full form of [type].
  void _openForm(TransactionType type) {
    final NavigatorState nav = Navigator.of(context);
    nav.pop();
    TransactionEditorSheet.show(nav.context,
        type: type, initialDate: widget.date);
  }

  void _details() {
    final QuickEntry e = _entries.single;
    final NavigatorState nav = Navigator.of(context);
    nav.pop();
    TransactionEditorSheet.show(
      nav.context,
      type: e.type,
      prefill: TransactionDraft(
        amount: e.amount,
        category: e.recognized ? e.category : null,
        date: e.date,
        description: e.description,
        walletId: _noWallet(e) ? null : e.walletId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLang lang = appLangOf(context);
    ref.watch(baseCurrencyProvider);
    final DateTime today = AppClock.now();
    final List<Wallet> wallets = ref.watch(walletsProvider);
    final bool hasWallets = wallets.length > 1;
    final String defaultWallet = ref.watch(effectiveDefaultWalletProvider);
    Wallet walletOf(String? id) =>
        wallets.firstWhere((Wallet w) => w.id == (id ?? defaultWallet),
            orElse: () => wallets.first);
    final bool blocked = _entries.any(_noWallet);
    final bool typing =
        _entries.isNotEmpty && MediaQuery.viewInsetsOf(context).bottom > 0;

    String dayLabel(DateTime d) {
      final int diff =
          DateTime(today.year, today.month, today.day).difference(d).inDays;
      return switch (diff) {
        0 => l.quickToday,
        1 => l.quickYesterday,
        _ =>
          '\u2066${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}\u2069',
      };
    }

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        border: Border.all(color: c.border),
      ),
      padding: const EdgeInsets.all(DsSpacing.xl),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Icon(Icons.bolt_rounded, color: c.brand),
                  const SizedBox(width: DsSpacing.sm),
                  Expanded(
                    child: Text(l.quickTitle,
                        style: t.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  IconButton(
                    tooltip:
                        MaterialLocalizations.of(context).closeButtonTooltip,
                    icon: Icon(Icons.close_rounded, color: c.textMuted),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              // The floating + is the one way to add: the full forms are
              // here too, for an entry with every detail.
              Row(
                children: <Widget>[
                  Expanded(
                    child: _FormButton(
                      label: l.addExpense,
                      icon: Icons.north_east_rounded,
                      tone: c.expense,
                      onTap: () => _openForm(TransactionType.expense),
                    ),
                  ),
                  const SizedBox(width: DsSpacing.sm),
                  Expanded(
                    child: _FormButton(
                      label: l.addIncome,
                      icon: Icons.south_west_rounded,
                      tone: c.income,
                      onTap: () => _openForm(TransactionType.income),
                    ),
                  ),
                ],
              ),
              // Once something is typed the tips give their room to what was
              // read and to Save: on a small phone the keyboard takes half
              // the screen. One child either way, so the field below keeps
              // its place, its focus and the keyboard.
              Visibility(
                visible: !typing,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const SizedBox(height: DsSpacing.md),
                    Text(l.quickHint,
                        style: t.bodySmall?.copyWith(color: c.textMuted)),
                    // Sharing a bank message is the Android app's share sheet.
                    if (!kIsWeb &&
                        defaultTargetPlatform ==
                            TargetPlatform.android) ...<Widget>[
                      const SizedBox(height: DsSpacing.xs),
                      Text(l.shareSmsTip,
                          style: t.bodySmall?.copyWith(color: c.textMuted)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: DsSpacing.md),
              TextField(
                controller: _text,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onChanged: (String v) {
                  _typed = v;
                  _parse(v);
                },
                onSubmitted: (_) => _save(l),
                decoration: InputDecoration(
                  hintText: l.quickExample,
                  prefixIcon: Icon(Icons.edit_note_rounded, color: c.textMuted),
                  suffixIcon: VoiceInputButton(
                    onText: _heard,
                    onListening: (bool v) => setState(() => _listening = v),
                  ),
                  border: const OutlineInputBorder(borderRadius: DsRadius.brMd),
                ),
              ),
              const SizedBox(height: DsSpacing.md),
              // The third quick way in, next to typing and the voice: a
              // receipt photo. Same scan as on the Transactions page (on a
              // free plan the receipt is read on the device and the review
              // offers Pro); the sheet closes once the expense sheet does.
              if (ref.watch(receiptScanEnabledProvider)) ...<Widget>[
                ReceiptScanButton(
                  expand: true,
                  onFinished: () {
                    if (mounted) Navigator.of(context).maybePop();
                  },
                ),
                const SizedBox(height: DsSpacing.md),
              ],
              if (_listening) const VoiceListeningLine(),
              if (_bank)
                Padding(
                  padding: const EdgeInsets.only(bottom: DsSpacing.sm),
                  child: Text(l.pasteSmsRead,
                      style: t.labelSmall?.copyWith(color: c.textMuted)),
                ),
              for (final QuickEntry e in _entries)
                Container(
                  margin: const EdgeInsets.only(bottom: DsSpacing.sm),
                  padding: const EdgeInsets.symmetric(
                      horizontal: DsSpacing.md, vertical: DsSpacing.sm),
                  decoration: BoxDecoration(
                    color: c.surfaceMuted,
                    borderRadius: DsRadius.brMd,
                    border: Border.all(color: c.border),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        e.type == TransactionType.income
                            ? Icons.south_west_rounded
                            : Icons.north_east_rounded,
                        size: 18,
                        color: e.type == TransactionType.income
                            ? c.income
                            : c.expense,
                      ),
                      const SizedBox(width: DsSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              Catalog.label(e.category, lang: lang),
                              style: t.titleSmall?.copyWith(
                                  color: e.recognized ? null : c.warning),
                            ),
                            Text(
                              <String>[
                                if (e.description.isNotEmpty) e.description,
                                dayLabel(e.date),
                                if (hasWallets)
                                  walletName(l, walletOf(e.walletId)),
                              ].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.bodySmall?.copyWith(color: c.textMuted),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        MoneyFormatter.format(Money.fromDouble(e.amount,
                            e.currency ?? walletOf(e.walletId).currency)),
                        style: t.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: e.type == TransactionType.income
                                ? c.income
                                : c.expense),
                      ),
                    ],
                  ),
                ),
              for (final String code in <String>{
                for (final QuickEntry e in _entries)
                  if (_noWallet(e)) e.currency!,
              })
                Padding(
                  padding: const EdgeInsets.only(bottom: DsSpacing.sm),
                  child: Text(l.quickNoWalletFor(code),
                      style: t.labelSmall?.copyWith(color: c.expense)),
                ),
              if (_entries.any((QuickEntry e) => !e.recognized))
                Padding(
                  padding: const EdgeInsets.only(bottom: DsSpacing.sm),
                  child: Text(l.quickUnrecognized,
                      style: t.labelSmall?.copyWith(color: c.warning)),
                ),
              const SizedBox(height: DsSpacing.sm),
              Row(
                children: <Widget>[
                  Expanded(
                    child: DsButton(
                      label: _entries.length > 1
                          ? l.quickSaveN(_entries.length)
                          : l.save,
                      icon: Icons.check_rounded,
                      onPressed:
                          _entries.isEmpty || blocked ? null : () => _save(l),
                    ),
                  ),
                  if (_entries.length == 1) ...<Widget>[
                    const SizedBox(width: DsSpacing.sm),
                    Expanded(
                      child: DsButton(
                        label: l.quickDetails,
                        icon: Icons.tune_rounded,
                        variant: DsButtonVariant.secondary,
                        onPressed: _details,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of the two full-form buttons at the top of the quick entry.
///
/// At rest it is neutral and only the arrow carries the colour (red for an
/// expense, green for income). Pressed, the whole button fills with that
/// colour at once, then opens its form.
class _FormButton extends StatefulWidget {
  const _FormButton({
    required this.label,
    required this.icon,
    required this.tone,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color tone;
  final VoidCallback onTap;

  @override
  State<_FormButton> createState() => _FormButtonState();
}

class _FormButtonState extends State<_FormButton> {
  bool _down = false;
  bool _fired = false;

  static const Duration _fill = Duration(milliseconds: 140);

  Future<void> _fire() async {
    if (_fired) return;
    setState(() {
      _down = true;
      _fired = true;
    });
    // Let the colour land before the sheet closes and the form opens.
    await Future<void>.delayed(const Duration(milliseconds: 170));
    if (!mounted) return;
    widget.onTap();
    if (mounted) {
      setState(() {
        _down = false;
        _fired = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final Color tone = widget.tone;
    final bool on = _down;
    final Color fg = on ? Colors.white : c.textPrimary;

    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () {
          if (!_fired) setState(() => _down = false);
        },
        onTap: _fire,
        child: AnimatedScale(
          scale: on ? 0.97 : 1,
          duration: _fill,
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: _fill,
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(
                horizontal: DsSpacing.sm, vertical: 12),
            decoration: BoxDecoration(
              color: on ? tone : c.surface,
              borderRadius: DsRadius.brMd,
              border: Border.all(color: on ? tone : c.border),
              boxShadow: on
                  ? <BoxShadow>[
                      BoxShadow(
                        color: tone.withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : const <BoxShadow>[],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                AnimatedSwitcher(
                  duration: _fill,
                  child: Icon(widget.icon,
                      key: ValueKey<bool>(on),
                      size: 20,
                      color: on ? Colors.white : tone),
                ),
                const SizedBox(width: DsSpacing.xs + 2),
                Flexible(
                  child: AnimatedDefaultTextStyle(
                    duration: _fill,
                    style: (Theme.of(context).textTheme.labelLarge ??
                            const TextStyle())
                        .copyWith(color: fg, fontWeight: FontWeight.w700),
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

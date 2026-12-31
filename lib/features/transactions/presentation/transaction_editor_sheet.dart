import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/core/money/amount_input.dart';
import 'package:smartbudget/features/calculator/presentation/amount_calculator_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/features/goals/application/goals_controller.dart';
import 'package:smartbudget/features/goals/domain/goal.dart';
import 'package:smartbudget/features/goals/presentation/goal_editor_sheet.dart';
import 'package:smartbudget/features/income/domain/income_route.dart';
import 'package:smartbudget/features/debts/application/debts_controller.dart';
import 'package:smartbudget/features/debts/domain/credit_ledger.dart';
import 'package:smartbudget/features/debts/domain/debt.dart';
import 'package:smartbudget/core/money/centimes.dart';
import 'package:smartbudget/core/money/currency.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/time/app_clock.dart';
import 'package:smartbudget/design_system/components/centimes_hint.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/ds_date_picker.dart';
import 'package:smartbudget/design_system/components/ds_text_field.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/exchange_rates/application/rates_controller.dart';
import 'package:smartbudget/features/recurring/application/recurring_controller.dart';
import 'package:smartbudget/features/recurring/domain/recurring_rule.dart';
import 'package:smartbudget/features/transactions/application/custom_categories_controller.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/presentation/category_badge.dart';
import 'package:smartbudget/features/transactions/presentation/category_picker.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/trips/application/trips_controller.dart';
import 'package:smartbudget/features/trips/domain/trip.dart';
import 'package:smartbudget/features/trips/domain/trip_rate.dart';
import 'package:smartbudget/features/trips/domain/trip_item.dart';
import 'package:smartbudget/features/trips/presentation/trip_text.dart';
import 'package:smartbudget/features/wallets/application/base_value.dart';
import 'package:smartbudget/features/wallets/application/wallets_controller.dart';
import 'package:smartbudget/features/wallets/domain/wallet.dart';
import 'package:smartbudget/features/wallets/presentation/wallet_text.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/features/privacy/application/privacy_controller.dart';

/// Initial values for a NEW transaction, e.g. extracted from a scanned receipt.
class TransactionDraft {
  const TransactionDraft({
    this.amount,
    this.category,
    this.date,
    this.description,
    this.notes,
    this.walletId,
    this.tripId,
  });

  final double? amount;
  final String? category;
  final DateTime? date;
  final String? description;
  final String? notes;

  /// The wallet to start on; null = the default wallet.
  final String? walletId;

  /// The trip to tag it with (SmartTrip's "Add expense").
  final String? tripId;
}

/// Quick-add / edit sheet for a single transaction (income or expense).
class TransactionEditorSheet extends ConsumerStatefulWidget {
  const TransactionEditorSheet({
    super.key,
    required this.type,
    this.existing,
    this.prefill,
    this.initialRepeat,
    this.initialDate,
  });

  final TransactionType type;
  final Transaction? existing;

  /// Pre-selected repeat for a NEW transaction (e.g. from the Recurring page).
  final RecurrenceFrequency? initialRepeat;

  /// Initial values for a NEW transaction (e.g. from a scanned receipt).
  /// Ignored when [existing] is set. All fields stay editable.
  final TransactionDraft? prefill;

  /// Date for a NEW transaction when [prefill] has none, e.g. a day in the
  /// month the dashboard is showing. Null = now.
  final DateTime? initialDate;

  /// Opens the editor as a modal bottom sheet.
  static Future<void> show(
    BuildContext context, {
    required TransactionType type,
    Transaction? existing,
    TransactionDraft? prefill,
    RecurrenceFrequency? initialRepeat,
    DateTime? initialDate,
  }) {
    // Figures on the screen behind stay hidden while the entry is open.
    return PrivacyController.whileEntering(
      context,
      () => showModalBottomSheet<void>(
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (BuildContext ctx) => TransactionEditorSheet(
          type: type,
          existing: existing,
          prefill: prefill,
          initialRepeat: initialRepeat,
          initialDate: initialDate,
        ),
      ),
    );
  }

  @override
  ConsumerState<TransactionEditorSheet> createState() =>
      _TransactionEditorSheetState();
}

class _TransactionEditorSheetState
    extends ConsumerState<TransactionEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;

  /// The amount is typed in centimes (Algerian dinar only, [Centimes]); it
  /// is still saved in dinars.
  bool _inCentimes = false;

  /// True while the centimes / dinar choice is offered for this amount.
  bool _centimesOffered() => Centimes.appliesTo(_currency());

  /// The amount in the transaction's own units (dinars when typed in
  /// centimes).
  double? _amountValue() {
    final double? v = AmountInput.parse(_amount.text);
    if (v == null) return null;
    return _inCentimes && _centimesOffered() ? v / 100 : v;
  }

  /// Switches the amount field between dinars and centimes, keeping the
  /// amount: 3000 DA reads 300000 centimes.
  void _setCentimes(bool on) {
    if (on == _inCentimes) return;
    final double? v = AmountInput.parse(_amount.text);
    setState(() => _inCentimes = on);
    if (v != null) {
      final double next = on ? v * 100 : v / 100;
      _amount.text = AmountInput.text(double.parse(next.toStringAsFixed(2)));
    }
    Centimes.setTyping(on);
  }
  late final TextEditingController _description;
  late final TextEditingController _notes;
  late DateTime _date;
  String? _category;
  String? _paymentMethod;
  RecurrenceFrequency? _repeat;

  /// A repeating item whose amount changes each time (a bonus…).
  bool _variable = false;
  String? _walletId;
  String? _initialWallet;
  bool _saving = false;

  /// Notes and payment method shown (asked for, or already filled).
  bool _more = false;
  bool get _moreShown =>
      _more || _notes.text.trim().isNotEmpty || _paymentMethod != null;

  /// The trip picked by hand; until then a new expense follows the trip
  /// under way on its date.
  String? _tripChoice;
  bool _tripTouched = false;

  /// A receipt split across categories: the other categories and their
  /// amounts. The first category ([_category]) takes what's left of the
  /// total. Null when not split.
  List<_SplitLine>? _split;

  /// Bought on credit (a shop tab): the shop's name, whose credit debt the
  /// expense is added to ([CreditLedger]).
  bool _onCredit = false;
  late final TextEditingController _creditShop;

  /// True when this entry can be bought on credit: a one-off expense that
  /// is not part of a split receipt, nor of a trip (no shop tab while
  /// travelling; one already on credit keeps the choice).
  bool _creditOffered() =>
      !_isIncome &&
      (widget.existing?.debtId != null ||
          _tripId(ref.read(tripsProvider).valueOrNull ?? const <Trip>[]) ==
              null) &&
      _repeat == null &&
      _split == null &&
      widget.existing?.splitId == null;

  /// The credit debt for [shop] in [currency], made when it is the first
  /// purchase there. Returns its id.
  Future<String> _creditDebtFor(String shop, String currency) async {
    final List<Debt> debts =
        ref.read(debtsProvider).valueOrNull ?? const <Debt>[];
    final Debt? found = CreditLedger.find(debts, shop, currency);
    if (found != null) return found.id;
    final Debt d = Debt(
      id: DebtActions.newId(),
      party: shop,
      type: DebtType.borrowed,
      original: Money.zero(currency),
      paid: Money.zero(currency),
      date: _date,
      createdAt: AppClock.now(),
      credit: true,
    );
    await ref.read(debtActionsProvider).add(d);
    return d.id;
  }

  /// Where a new extra income goes ([IncomeRoute]); remembered between
  /// entries, like the goal and the share.
  IncomeRoute _route = IncomeRoute.keep;
  String? _routeGoalId;
  int _routeShare = IncomeRouting.defaultShare;

  static const String _routeKey = 'sb_income_route';
  static const String _routeGoalKey = 'sb_income_route_goal';
  static const String _routeShareKey = 'sb_income_route_share';

  Future<void> _loadRoute() async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      final IncomeRoute r = IncomeRoute.values.firstWhere(
          (IncomeRoute x) => x.name == p.getString(_routeKey),
          orElse: () => IncomeRoute.keep);
      final int share = p.getInt(_routeShareKey) ?? IncomeRouting.defaultShare;
      if (!mounted) return;
      setState(() {
        _route = r;
        _routeGoalId = p.getString(_routeGoalKey);
        _routeShare = IncomeRouting.shares.contains(share)
            ? share
            : IncomeRouting.defaultShare;
      });
    } catch (_) {
      // Keep the defaults.
    }
  }

  Future<void> _saveRouteChoice() async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setString(_routeKey, _route.name);
      await p.setInt(_routeShareKey, _routeShare);
      if (_routeGoalId != null) await p.setString(_routeGoalKey, _routeGoalId!);
    } catch (_) {
      // Non-fatal.
    }
  }

  /// True when this entry gets the "where does it go?" choice: a new,
  /// one-off, extra income (not salary or pension).
  bool _routeOffered() =>
      _isIncome &&
      widget.existing == null &&
      _repeat == null &&
      _split == null &&
      IncomeRouting.isExtra(
          _category ?? Catalog.categoriesFor(widget.type).last);

  /// The goals the money can go to: those in the entry's currency.
  List<Goal> _routeGoals(String currency) => <Goal>[
        for (final Goal g
            in ref.read(goalsProvider).valueOrNull ?? const <Goal>[])
          if (g.target.currencyCode == currency) g,
      ];

  /// The chosen goal (the remembered one, else the first), or null.
  Goal? _routeGoal(String currency) {
    final List<Goal> goals = _routeGoals(currency);
    if (goals.isEmpty) return null;
    for (final Goal g in goals) {
      if (g.id == _routeGoalId) return g;
    }
    return goals.first;
  }

  /// A new expense, once only, can be split.
  bool get _canSplit =>
      widget.existing == null && !_isIncome && _repeat == null;

  bool get _isIncome => widget.type == TransactionType.income;

  /// Paid in the trip's local currency (null: yes, by default, while it is
  /// offered); the rate the user got against the base currency.
  bool? _payLocal;
  final TextEditingController _rate = TextEditingController();
  /// The "base>local" pair the field was filled for.
  String? _rateFilledFor;

  /// The field reads "1 local = … base" (see [TripRate]).
  bool _rateInverted = false;
  bool _rateEdited = false;

  Trip? _tripOf(List<Trip> trips) {
    final String? id = _tripId(trips);
    return id == null
        ? null
        : trips.where((Trip t) => t.id == id).firstOrNull;
  }

  /// The trip's local currency, when a new expense on it can be entered in
  /// it: the wallet is in the base currency (its balance stays right).
  String? _localOffer(List<Trip> trips) {
    if (widget.existing != null || _isIncome || !AppEnv.smartTrip) {
      return null;
    }
    final String? local = _tripOf(trips)?.localCurrency;
    final String base = ref.read(baseCurrencyProvider);
    if (local == null || local == base) return null;
    if (ref.read(walletCurrencyProvider(_walletId)) != base) return null;
    return local;
  }

  bool _paysLocal(List<Trip> trips) =>
      _localOffer(trips) != null && (_payLocal ?? true);

  /// The rate typed or filled in: local units for 1 base unit.
  double? get _rateValue {
    return TripRate.fromShown(AmountInput.parse(_rate.text),
        inverted: _rateInverted);
  }

  /// Fills the rate once per currency pair: the one this trip used last,
  /// else the day's market rate (never a made-up figure; empty when none is
  /// known).
  void _fillRate(Trip trip, String local, String base) {
    final String pair = '$base>$local';
    if (_rateFilledFor == pair) return;
    _rateFilledFor = pair;
    _rateEdited = false;
    final double? mine = trip.rateFor(base);
    final FxStatus fx = ref.read(fxStatusProvider);
    // Also picks the direction of the field while no rate is trusted yet.
    final double? known =
        TripRate.market(base, local, ref.read(ratesProvider));
    final double? r =
        mine ?? (fx.trusts(base) && fx.trusts(local) ? known : null);
    _rateInverted = TripRate.inverted(known ?? mine);
    _rate.text = r == null || r <= 0
        ? ''
        : AmountInput.text(TripRate.shown(r, inverted: _rateInverted));
    setState(() {});
  }

  /// What [money] is worth in [base]: at the rate the user got for the
  /// trip's currency, else the day's market rate (null while only a rough
  /// built-in rate is known: it is filled in once a real one is).
  Money? _baseOf(Money money, String base) {
    final List<Trip> trips =
        ref.read(tripsProvider).valueOrNull ?? const <Trip>[];
    final double? r = _rateValue;
    if (_paysLocal(trips) && money.currencyCode == _localOffer(trips) &&
        r != null) {
      return Money.fromDouble(money.asDouble / r, base);
    }
    return trustedBaseValue(
        money, base, ref.read(ratesProvider), ref.read(fxStatusProvider));
  }

  /// Keeps the rate the user typed on the trip, for its next expenses.
  Future<void> _keepRate() async {
    final List<Trip> trips =
        ref.read(tripsProvider).valueOrNull ?? const <Trip>[];
    final Trip? t = _tripOf(trips);
    final double? r = _rateValue;
    if (t == null || r == null || !_rateEdited || !_paysLocal(trips)) return;
    final String base = ref.read(baseCurrencyProvider);
    if (t.rateFor(base) == r) return;
    await ref
        .read(tripActionsProvider)
        .save(t.copyWith(localRate: r, rateBase: base));
  }

  /// The linked trip's kind (its items: flights and stay, or a package).
  TripKind _tripKind() {
    final List<Trip> trips =
        ref.read(tripsProvider).valueOrNull ?? const <Trip>[];
    final String? id = _tripId(trips);
    return trips.where((Trip t) => t.id == id).firstOrNull?.kind ??
        TripKind.independent;
  }

  String? _tripId(List<Trip> trips) {
    if (_isIncome) return null;
    if (_tripTouched) return _tripChoice;
    final Transaction? e = widget.existing;
    if (e != null || !AppEnv.smartTrip) return e?.tripId;
    return TripMath.activeOn(trips, _date)?.id;
  }

  @override
  void initState() {
    super.initState();
    final Transaction? e = widget.existing;
    final TransactionDraft? p = e == null ? widget.prefill : null;
    _amount = TextEditingController(
      text: e != null
          ? AmountInput.text(e.amount.asDouble)
          : (p?.amount != null ? p!.amount.toString() : ''),
    );
    _description =
        TextEditingController(text: e?.description ?? p?.description ?? '');
    _onCredit = e?.debtId != null;
    _creditShop = TextEditingController(
        text: e?.debtId == null
            ? ''
            : (ref.read(debtsProvider).valueOrNull ?? const <Debt>[])
                    .where((Debt d) => d.id == e!.debtId)
                    .firstOrNull
                    ?.party ??
                '');
    _notes = TextEditingController(text: e?.notes ?? p?.notes ?? '');
    _date = e?.date ?? p?.date ?? widget.initialDate ?? AppClock.now();
    _category = e?.category ?? p?.category;
    _paymentMethod = e?.paymentMethod;
    _repeat = e == null ? widget.initialRepeat : null;
    _walletId = e != null
        ? e.walletId ?? Wallet.generalId
        : p?.walletId ?? ref.read(effectiveDefaultWalletProvider);
    if (p?.tripId != null) {
      _tripTouched = true;
      _tripChoice = p!.tripId;
    }
    _initialWallet = _walletId;
    // The rest of a split follows the total.
    _amount.addListener(_splitChanged);
    if (_isIncome && e == null) _loadRoute();
    // A dinar amount starts in centimes when the user typed it that way
    // last time.
    if (Centimes.typing && _centimesOffered()) {
      _inCentimes = true;
      final double? v = AmountInput.parse(_amount.text);
      if (v != null) {
        _amount.text = AmountInput.text(double.parse((v * 100).toStringAsFixed(2)));
      }
    }
  }

  void _splitChanged() {
    if (_split != null && mounted) setState(() {});
  }

  void _addSplitLine() {
    final _SplitLine line = _SplitLine()..amount.addListener(_splitChanged);
    setState(() => (_split ??= <_SplitLine>[]).add(line));
  }

  void _removeSplitLine(_SplitLine line) {
    setState(() {
      _split!.remove(line);
      if (_split!.isEmpty) _split = null;
    });
    line.amount.dispose();
  }

  /// What the first category keeps: the total less the other lines.
  Money _splitRest(String currency) {
    final Money total = Money.fromDouble(_amountValue() ?? 0, currency);
    return (_split ?? const <_SplitLine>[]).fold<Money>(
        total,
        (Money m, _SplitLine line) => m -
            Money.fromDouble(AmountInput.parse(line.amount.text) ?? 0,
                currency));
  }

  /// The wallet's currency; an edited transaction keeps its own currency
  /// unless it is moved to another wallet.
  String _currency() {
    final Transaction? e = widget.existing;
    if (e != null && _walletId == _initialWallet) return e.amount.currencyCode;
    final List<Trip> trips =
        ref.read(tripsProvider).valueOrNull ?? const <Trip>[];
    if (_paysLocal(trips)) return _localOffer(trips)!;
    return ref.read(walletCurrencyProvider(_walletId));
  }

  @override
  void dispose() {
    _creditShop.dispose();
    _amount.dispose();
    _description.dispose();
    _notes.dispose();
    _rate.dispose();
    for (final _SplitLine line in _split ?? const <_SplitLine>[]) {
      line.amount.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDsDatePicker(
      context,
      initialDate: _date,
      firstDate: DateTime(2015),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (_saving) return; // a second tap while saving
    if (!_formKey.currentState!.validate()) return;
    final double amount = _amountValue() ?? 0;
    final List<_SplitLine>? split = _split;
    if (split != null && _splitRest(_currency()).minorUnits <= 0) return;

    setState(() => _saving = true);
    if (split != null) {
      await _saveSplit(split);
      return;
    }
    final String currency = _currency();
    final String base = ref.read(baseCurrencyProvider);
    final Money money = Money.fromDouble(amount, currency);
    final Transaction? old = widget.existing;
    final String? creditDebt = _creditOffered() && _onCredit
        ? await _creditDebtFor(_creditShop.text.trim(), currency)
        : null;
    // Keep the rate it was recorded at unless the amount itself changed.
    final Money? baseValue = currency == base
        ? null
        : old != null &&
                old.amount == money &&
                old.baseAmount?.currencyCode == base
            ? old.baseAmount
            : _baseOf(money, base);
    final Transaction txn = Transaction(
      id: widget.existing?.id ?? TransactionActions.newId(),
      date: _date,
      type: widget.type,
      category: _category ?? Catalog.categoriesFor(widget.type).last,
      amount: money,
      baseAmount: baseValue,
      // Values in earlier base currencies stay while the amount is the same.
      pastBase: old != null && old.amount == money
          ? old.pastBase
          : const <String, int>{},
      description: _description.text.trim(),
      paymentMethod: _paymentMethod,
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      walletId:
          _walletId == null || _walletId == Wallet.generalId ? null : _walletId,
      tripId: _tripId(ref.read(tripsProvider).valueOrNull ?? const <Trip>[]),
      debtId: creditDebt,
      createdAt: widget.existing?.createdAt ?? AppClock.now(),
    );
    final TransactionActions actions = ref.read(transactionActionsProvider);
    if (widget.existing == null && _repeat != null) {
      await ref
          .read(recurringActionsProvider)
          .startFrom(txn, _repeat!, variableAmount: _variable);
    } else if (widget.existing == null) {
      await actions.add(txn);
      if (_routeOffered()) await _routeToGoal(txn);
    } else {
      await actions.update(txn);
    }
    await _keepRate();
    if (mounted) Navigator.of(context).pop();
  }

  /// Puts the chosen part of a new extra income aside for a goal: added to
  /// the goal and recorded as a "Savings & investment" expense, so the
  /// month's balance no longer counts it. A notification offers to undo.
  Future<void> _routeToGoal(Transaction income) async {
    if (_route == IncomeRoute.keep) {
      await _saveRouteChoice();
      return;
    }
    final String currency = income.amount.currencyCode;
    final Goal? goal = _routeGoal(currency);
    if (goal == null) return;
    _routeGoalId = goal.id;
    await _saveRouteChoice();
    final int minor =
        IncomeRouting.toGoal(income.amount.minorUnits, _route, _routeShare);
    if (minor <= 0) return;
    final Money put = Money(minor, currency);
    final String base = ref.read(baseCurrencyProvider);
    if (!mounted) return;
    final AppLocalizations l = AppLocalizations.of(context);
    final ProviderContainer container = ProviderScope.containerOf(context);
    final Transaction saving = Transaction(
      id: '${income.id}-goal',
      date: income.date,
      type: TransactionType.expense,
      category: IncomeRouting.savingsCategory,
      amount: put,
      baseAmount: currency == base ? null : _baseOf(put, base),
      description: l.incomeRouteSavingDesc(goal.name),
      walletId: income.walletId,
      createdAt: AppClock.now(),
    );
    final TransactionActions actions = ref.read(transactionActionsProvider);
    final GoalActions goals = ref.read(goalActionsProvider);
    await actions.add(saving);
    await goals.contribute(goal, put);
    AppNotify.success(
      l.incomeRouteDone(MoneyFormatter.format(put), goal.name),
      action: NotifyAction(
        label: l.quickUndo,
        onPressed: () async {
          await actions.delete(saving.id);
          final Goal? now = (container.read(goalsProvider).valueOrNull ??
                  const <Goal>[])
              .where((Goal g) => g.id == goal.id)
              .firstOrNull;
          if (now != null) {
            await goals.contribute(now, Money(-minor, currency));
          }
        },
      ),
    );
  }

  /// Saves a split receipt as one expense per category, sharing a
  /// [Transaction.splitId], the day, wallet, description and notes.
  Future<void> _saveSplit(List<_SplitLine> split) async {
    final String currency = _currency();
    final String base = ref.read(baseCurrencyProvider);
    final String group = TransactionActions.newId();
    final String? tripId =
        _tripId(ref.read(tripsProvider).valueOrNull ?? const <Trip>[]);
    final List<(String, Money)> parts = <(String, Money)>[
      (
        _category ?? Catalog.categoriesFor(widget.type).last,
        _splitRest(currency)
      ),
      for (final _SplitLine line in split)
        (
          line.category!,
          Money.fromDouble(AmountInput.parse(line.amount.text) ?? 0, currency)
        ),
    ];
    final TransactionActions actions = ref.read(transactionActionsProvider);
    final DateTime now = AppClock.now();
    for (int i = 0; i < parts.length; i++) {
      final (String category, Money money) = parts[i];
      await actions.add(Transaction(
        id: '$group-$i',
        date: _date,
        type: widget.type,
        category: category,
        amount: money,
        baseAmount: _baseOf(money, base),
        description: _description.text.trim(),
        paymentMethod: _paymentMethod,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        walletId: _walletId == null || _walletId == Wallet.generalId
            ? null
            : _walletId,
        tripId: tripId,
        splitId: group,
        createdAt: now,
      ));
    }
    await _keepRate();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final AppLocalizations l = AppLocalizations.of(context);
    ref.watch(walletsProvider);
    final String base = ref.watch(baseCurrencyProvider);
    final Currency cur = Currencies.byCode(_currency());
    final bool centimesOffered = _centimesOffered();
    final bool centimes = _inCentimes && centimesOffered;
    // Moved to a wallet in another currency while typing in centimes: back
    // to the currency's own units, keeping the amount.
    if (_inCentimes && !centimesOffered) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_inCentimes || _centimesOffered()) return;
        final double? v = AmountInput.parse(_amount.text);
        setState(() => _inCentimes = false);
        if (v != null) {
          _amount.text =
              AmountInput.text(double.parse((v / 100).toStringAsFixed(2)));
        }
      });
    }
    final Color accent = _isIncome ? c.income : c.expense;
    final String title = widget.existing != null
        ? (_isIncome ? l.editIncome : l.editExpense)
        : (_isIncome ? l.addIncome : l.addExpense);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: c.bgElevated,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          border: Border.all(color: c.border),
        ),
        padding: const EdgeInsets.all(DsSpacing.xl),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          _isIncome
                              ? Icons.south_west_rounded
                              : Icons.north_east_rounded,
                          color: accent,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: DsSpacing.md),
                      Expanded(
                        child: Text(title,
                            style: Theme.of(context).textTheme.titleLarge),
                      ),
                      IconButton(
                        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.close_rounded, color: c.textMuted),
                      ),
                    ],
                  ),
                  if (widget.existing?.splitId != null) ...<Widget>[
                    const SizedBox(height: DsSpacing.sm),
                    Row(
                      children: <Widget>[
                        Icon(Icons.call_split_rounded,
                            size: 16, color: c.textMuted),
                        const SizedBox(width: DsSpacing.xs),
                        Expanded(
                          child: Text(
                            l.splitPartOf((ref
                                        .watch(transactionsProvider)
                                        .valueOrNull ??
                                    const <Transaction>[])
                                .where((Transaction t) =>
                                    t.splitId == widget.existing!.splitId)
                                .length),
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: c.textMuted),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: DsSpacing.lg),
                  // On a trip abroad: paid in the place's money, at the
                  // rate the user got.
                  Builder(builder: (BuildContext context) {
                    final List<Trip> trips =
                        ref.watch(tripsProvider).valueOrNull ?? const <Trip>[];
                    final String? local = _localOffer(trips);
                    if (local == null) return const SizedBox.shrink();
                    final Trip trip = _tripOf(trips)!;
                    final bool paysLocal = _paysLocal(trips);
                    if (paysLocal && _rateFilledFor != '$base>$local') {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _fillRate(trip, local, base);
                      });
                    }
                    final TextTheme tt = Theme.of(context).textTheme;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: DsSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(l.tripPaidIn,
                              style: tt.labelLarge
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                          const SizedBox(height: DsSpacing.xs),
                          SegmentedButton<bool>(
                            showSelectedIcon: false,
                            segments: <ButtonSegment<bool>>[
                              ButtonSegment<bool>(
                                  value: true, label: Text(local)),
                              ButtonSegment<bool>(
                                  value: false, label: Text(base)),
                            ],
                            selected: <bool>{paysLocal},
                            onSelectionChanged: (Set<bool> v) =>
                                setState(() => _payLocal = v.first),
                          ),
                          if (paysLocal) ...<Widget>[
                            const SizedBox(height: DsSpacing.sm),
                            TextField(
                              controller: _rate,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: InputDecoration(
                                // Isolated left-to-right, so Arabic text doesn't
                                // reorder "1 EUR = … DZD".
                                labelText: '\u2066'
                                    '${_rateInverted ? l.tripRateLabel(local, base) : l.tripRateLabel(base, local)}'
                                    '\u2069',
                                helperText: l.tripRateHint,
                                helperMaxLines: 2,
                                prefixIcon: const Icon(
                                    Icons.currency_exchange_rounded,
                                    size: 18),
                              ),
                              onChanged: (_) => setState(() {
                                _rateEdited = true;
                              }),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                  // Algerian dinar: type in dinars or in centimes.
                  if (centimesOffered) ...<Widget>[
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: SegmentedButton<bool>(
                        key: const Key('amount-centimes'),
                        showSelectedIcon: false,
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        segments: <ButtonSegment<bool>>[
                          ButtonSegment<bool>(
                              value: false, label: Text(cur.symbol)),
                          ButtonSegment<bool>(
                              value: true, label: Text(l.centimesUnit)),
                        ],
                        selected: <bool>{centimes},
                        onSelectionChanged: (Set<bool> v) =>
                            _setCentimes(v.first),
                      ),
                    ),
                    const SizedBox(height: DsSpacing.xs),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: DsTextField(
                          label: l.fieldAmount,
                          suffixText: centimes ? l.centimesUnit : cur.code,
                          controller: _amount,
                          // A new entry starts with the amount.
                          autofocus: widget.existing == null &&
                              widget.prefill == null,
                          prefixIcon: Icons.payments_outlined,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          validator: (String? v) {
                            final double n =
                                AmountInput.parse((v ?? '')) ?? 0;
                            return n > 0 ? null : l.valAmountInvalid;
                          },
                        ),
                      ),
                      const SizedBox(width: DsSpacing.sm),
                      // Work the amount out (prices added, a bill split, a
                      // discount) and drop the result in the field.
                      Padding(
                        padding: const EdgeInsets.only(top: 22),
                        child: _CalcFieldButton(
                          tooltip: l.navCalculator,
                          onTap: () async {
                            FocusScope.of(context).unfocus();
                            final double? v = await AmountCalculatorSheet.show(
                                context,
                                start: AmountInput.parse(_amount.text));
                            if (v != null && mounted) {
                              _amount.text = AmountInput.text(
                                  double.parse(v.toStringAsFixed(2)));
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  // The amount read the other way: dinars when typed in
                  // centimes, millions / thousands of centimes otherwise.
                  if (centimesOffered)
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _amount,
                      builder: (BuildContext context, TextEditingValue v, _) {
                        final double n = _amountValue() ?? 0;
                        final Money m = Money.fromDouble(n, cur.code);
                        final String? text = n <= 0
                            ? null
                            : centimes
                                ? '= ${MoneyFormatter.format(m)}'
                                : centimesText(l, m);
                        if (text == null) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: DsSpacing.xs),
                          child: Text(text,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(color: c.textMuted)),
                        );
                      },
                    ),
                  if (cur.code != base) ...<Widget>[
                    const SizedBox(height: DsSpacing.xs),
                    ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _amount,
                      builder: (BuildContext context, TextEditingValue v, _) {
                        final double n = _amountValue() ?? 0;
                        ref.watch(ratesProvider);
                        ref.watch(fxStatusProvider);
                        final Money? eq = _baseOf(
                            Money.fromDouble(n, cur.code), base);
                        return Text(
                          eq == null
                              ? l.walletForeignNoRate(cur.code)
                              : l.walletForeignNote(MoneyFormatter.format(eq)),
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(
                                  color: eq == null ? c.warning : c.textMuted),
                        );
                      },
                    ),
                  ],
                  // An expense: paid now, or on credit (a shop tab).
                  if (_creditOffered()) ...<Widget>[
                    const SizedBox(height: DsSpacing.md),
                    _CreditSection(
                      onCredit: _onCredit,
                      shop: _creditShop,
                      shops: <String>[
                        for (final Debt d in ref.watch(debtsProvider).valueOrNull ??
                            const <Debt>[])
                          if (d.credit && d.original.currencyCode == cur.code)
                            d.party,
                      ],
                      onChanged: (bool v) => setState(() => _onCredit = v),
                      onPick: (String name) =>
                          setState(() => _creditShop.text = name),
                    ),
                  ],
                  // A new extra income: where it goes (balance or a goal).
                  if (_routeOffered()) ...<Widget>[
                    const SizedBox(height: DsSpacing.md),
                    _IncomeRouteSection(
                      route: _route,
                      share: _routeShare,
                      goals: (ref.watch(goalsProvider).valueOrNull ??
                              const <Goal>[])
                          .where((Goal g) => g.target.currencyCode == cur.code)
                          .toList(),
                      goal: _routeGoal(cur.code),
                      amount: Money.fromDouble(_amountValue() ?? 0, cur.code),
                      onRoute: (IncomeRoute r) => setState(() => _route = r),
                      onShare: (int v) => setState(() => _routeShare = v),
                      onGoal: (Goal g) => setState(() => _routeGoalId = g.id),
                      onNewGoal: () => GoalEditorSheet.show(context),
                    ),
                  ],
                  const SizedBox(height: DsSpacing.lg),
                  // For a trip: its items first (flights, stay…), each saved
                  // under a category so the month's budget still counts it.
                  if (AppEnv.smartTrip &&
                      !_isIncome &&
                      _tripId(ref.watch(tripsProvider).valueOrNull ??
                              const <Trip>[]) !=
                          null) ...<Widget>[
                    _TripItemChips(
                      kind: _tripKind(),
                      selected: _category == null
                          ? null
                          : TripItems.of(_category!, _tripKind()),
                      onPick: (TripItem i) =>
                          setState(() => _category = TripItems.categoryOf(i)),
                    ),
                    const SizedBox(height: DsSpacing.md),
                  ],
                  // A grid to pick from (most used first), with "New
                  // category" to add one on the spot.
                  CategoryPickerField(
                    // Follows a value set from outside (a trip item).
                    key: ValueKey<String?>(_category),
                    label: l.fieldCategory,
                    hint: l.selectCategory,
                    type: widget.type,
                    value: _category,
                    onChanged: (String v) => setState(() => _category = v),
                    validator: (String? v) =>
                        v == null ? l.selectCategory : null,
                  ),
                  if (_split != null)
                    _SplitSection(
                      lines: _split!,
                      rest: _splitRest(cur.code),
                      categories: ref.watch(categoriesForProvider(widget.type)),
                      onAdd: _addSplitLine,
                      onRemove: _removeSplitLine,
                      onCategory: (_SplitLine line, String? v) =>
                          setState(() => line.category = v),
                      onCancel: () {
                        for (final _SplitLine line in _split!) {
                          line.amount.dispose();
                        }
                        setState(() => _split = null);
                      },
                    )
                  else if (_canSplit)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: _addSplitLine,
                        icon: const Icon(Icons.call_split_rounded, size: 18),
                        label: Text(l.splitAction),
                      ),
                    ),
                  const SizedBox(height: DsSpacing.lg),
                  _DateField(label: l.fieldDate, date: _date, onTap: _pickDate),
                  _DateShortcuts(
                      date: _date,
                      onPick: (DateTime d) => setState(() => _date = d)),
                  if (widget.existing == null && _split == null) ...<Widget>[
                    const SizedBox(height: DsSpacing.lg),
                    _RepeatDropdown(
                      value: _repeat,
                      showHint: !_variable,
                      onChanged: (RecurrenceFrequency? v) {
                        if (v != null &&
                            _repeat == null &&
                            !_canAddRecurring(context)) {
                          return;
                        }
                        setState(() => _repeat = v);
                      },
                    ),
                    if (_repeat != null)
                      _VariableAmountSwitch(
                        value: _variable,
                        onChanged: (bool v) => setState(() => _variable = v),
                      ),
                  ],
                  const SizedBox(height: DsSpacing.lg),
                  DsTextField(
                    label: '${l.fieldDescription} (${l.optional})',
                    controller: _description,
                    prefixIcon: Icons.notes_rounded,
                  ),
                  const SizedBox(height: DsSpacing.lg),
                  if (AppEnv.smartTrip && !_isIncome) ...<Widget>[
                    _TripDropdown(
                      value: _tripId(ref.watch(tripsProvider).valueOrNull ??
                          const <Trip>[]),
                      onChanged: (String? v) => setState(() {
                        _tripTouched = true;
                        _tripChoice = v;
                      }),
                    ),
                  ],
                  if (ref.watch(hasWalletsProvider)) ...<Widget>[
                    _WalletDropdown(
                      value: _walletId,
                      onChanged: (String? v) => setState(() => _walletId = v),
                    ),
                    const SizedBox(height: DsSpacing.lg),
                  ],
                  // Notes and the payment method wait behind one line,
                  // unless they already hold something.
                  if (_moreShown) ...<Widget>[
                    // Free notes; a scanned invoice puts its products here.
                    DsTextField(
                      label: '${l.fieldNotes} (${l.optional})',
                      controller: _notes,
                      prefixIcon: Icons.receipt_long_outlined,
                      keyboardType: TextInputType.multiline,
                      minLines: 1,
                      maxLines: 6,
                    ),
                    const SizedBox(height: DsSpacing.lg),
                    _CategoryDropdown(
                      label: '${l.fieldPaymentMethod} (${l.optional})',
                      hint: l.fieldPaymentMethod,
                      value: _paymentMethod,
                      items: <String>[
                        for (final String m in Catalog.paymentMethods)
                          if (AppEnv.crypto ||
                              m != Catalog.cryptoWallet ||
                              m == _paymentMethod)
                            m,
                      ],
                      onChanged: (String? v) =>
                          setState(() => _paymentMethod = v),
                    ),
                  ] else
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: () => setState(() => _more = true),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: Text(l.txnMoreDetails),
                      ),
                    ),
                  const SizedBox(height: DsSpacing.xl),
                  DsButton(
                    label: l.save,
                    expand: true,
                    variant: DsButtonVariant.primary,
                    onPressed: _saving ? null : _save,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Today and Yesterday, the two days most entries are for.
class _DateShortcuts extends StatelessWidget {
  const _DateShortcuts({required this.date, required this.onPick});
  final DateTime date;
  final ValueChanged<DateTime> onPick;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DateTime now = AppClock.now();
    final DateTime today = DateUtils.dateOnly(now);
    final DateTime yesterday = DateTime(now.year, now.month, now.day - 1);
    final DateTime day = DateUtils.dateOnly(date);
    return Padding(
      padding: const EdgeInsets.only(top: DsSpacing.sm),
      child: Wrap(
        spacing: DsSpacing.sm,
        children: <Widget>[
          ChoiceChip(
            label: Text(l.quickToday),
            selected: day == today,
            onSelected: (_) => onPick(now),
          ),
          ChoiceChip(
            label: Text(l.quickYesterday),
            selected: day == yesterday,
            onSelected: (_) => onPick(yesterday),
          ),
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField(
      {required this.label, required this.date, required this.onTap});
  final String label;
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: t.labelMedium?.copyWith(color: c.textMuted)),
        const SizedBox(height: 6),
        InkWell(
          onTap: onTap,
          borderRadius: DsRadius.brMd,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: c.surfaceMuted,
              borderRadius: DsRadius.brMd,
              border: Border.all(color: c.border),
            ),
            child: Row(
              children: <Widget>[
                Icon(Icons.calendar_today_outlined,
                    size: 18, color: c.textMuted),
                const SizedBox(width: DsSpacing.md),
                Text(
                  dayText(Localizations.localeOf(context), date),
                  style: t.bodyMedium?.copyWith(color: c.textPrimary),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Label for a repeat choice (null = doesn't repeat).
/// Whether one more recurring rule may be made; shows the upgrade sheet when
/// the plan's limit is reached.
bool _canAddRecurring(BuildContext context) => PlanLimits.allowAdd(
    context,
    Feature.recurringRules,
    (ProviderContainer c) =>
        (c.read(recurringRulesProvider).valueOrNull ?? const <RecurringRule>[])
            .where((RecurringRule r) => !r.isSubscription)
            .length);

String repeatLabel(AppLocalizations l, RecurrenceFrequency? f) => switch (f) {
      null => l.repeatNone,
      RecurrenceFrequency.weekly => l.repeatWeekly,
      RecurrenceFrequency.monthly => l.repeatMonthly,
      RecurrenceFrequency.quarterly => l.repeatQuarterly,
      RecurrenceFrequency.halfYearly => l.repeatHalfYearly,
      RecurrenceFrequency.yearly => l.repeatYearly,
    };

/// "The amount changes each time": later occurrences wait for the real
/// amount instead of being added on their own.
class _VariableAmountSwitch extends StatelessWidget {
  const _VariableAmountSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: DsSpacing.sm),
      child: SwitchListTile.adaptive(
        value: value,
        onChanged: onChanged,
        contentPadding: EdgeInsets.zero,
        title: Text(l.repeatVariable, style: t.bodyMedium),
        subtitle: Text(l.repeatVariableHint,
            style: t.labelSmall?.copyWith(color: c.textFaint)),
      ),
    );
  }
}

class _RepeatDropdown extends StatelessWidget {
  const _RepeatDropdown({
    required this.value,
    required this.onChanged,
    this.showHint = true,
  });

  final RecurrenceFrequency? value;
  final ValueChanged<RecurrenceFrequency?> onChanged;

  /// The "added automatically" note (off for a variable amount).
  final bool showHint;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLocalizations l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l.fieldRepeat, style: t.labelMedium?.copyWith(color: c.textMuted)),
        const SizedBox(height: 6),
        DropdownButtonFormField<RecurrenceFrequency?>(
          initialValue: value,
          isExpanded: true,
          dropdownColor: c.bgElevated,
          style: t.bodyMedium?.copyWith(color: c.textPrimary),
          decoration: InputDecoration(
            filled: true,
            fillColor: c.surfaceMuted,
            prefixIcon:
                Icon(Icons.event_repeat_outlined, size: 18, color: c.textMuted),
            enabledBorder: OutlineInputBorder(
              borderRadius: DsRadius.brMd,
              borderSide: BorderSide(color: c.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: DsRadius.brMd,
              borderSide: BorderSide(color: c.brand),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          ),
          items: <RecurrenceFrequency?>[null, ...RecurrenceFrequency.values]
              .map((RecurrenceFrequency? f) =>
                  DropdownMenuItem<RecurrenceFrequency?>(
                      value: f, child: Text(repeatLabel(l, f))))
              .toList(),
          onChanged: onChanged,
        ),
        if (value != null && showHint) ...<Widget>[
          const SizedBox(height: 6),
          Text(l.repeatHint, style: t.labelSmall?.copyWith(color: c.textFaint)),
        ],
      ],
    );
  }
}

class _CategoryDropdown extends StatelessWidget {
  const _CategoryDropdown({
    this.label,
    required this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
    this.validator,
    this.badgeType,
  });

  /// When set, each entry shows its category badge (not for payment methods).
  final TransactionType? badgeType;

  /// Shown above; none inside a split line.
  final String? label;
  final String hint;
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLang lang = appLangOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (label != null) ...<Widget>[
          Text(label!, style: t.labelMedium?.copyWith(color: c.textMuted)),
          const SizedBox(height: 6),
        ],
        DropdownButtonFormField<String>(
          // Follows a value set from outside (a trip item).
          key: ValueKey<String?>(value),
          initialValue: value,
          isExpanded: true,
          dropdownColor: c.bgElevated,
          hint: Text(hint, style: t.bodyMedium?.copyWith(color: c.textFaint)),
          validator: validator,
          style: t.bodyMedium?.copyWith(color: c.textPrimary),
          decoration: InputDecoration(
            filled: true,
            fillColor: c.surfaceMuted,
            enabledBorder: OutlineInputBorder(
              borderRadius: DsRadius.brMd,
              borderSide: BorderSide(color: c.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: DsRadius.brMd,
              borderSide: BorderSide(color: c.brand),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          ),
          items: items
              .map((String e) => DropdownMenuItem<String>(
                  value: e,
                  child: badgeType == null
                      ? Text(Catalog.label(e, lang: lang))
                      : Row(children: <Widget>[
                          CategoryBadge(
                              category: e, type: badgeType!, size: 28),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(Catalog.label(e, lang: lang),
                                overflow: TextOverflow.ellipsis),
                          ),
                        ])))
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _WalletDropdown extends ConsumerWidget {
  const _WalletDropdown({required this.value, required this.onChanged});
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLocalizations l = AppLocalizations.of(context);
    final List<Wallet> wallets = ref.watch(walletsProvider);
    final Set<String> known = <String>{for (final Wallet w in wallets) w.id};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l.fieldWallet, style: t.labelMedium?.copyWith(color: c.textMuted)),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: WalletMath.resolve(value, known),
          isExpanded: true,
          dropdownColor: c.bgElevated,
          style: t.bodyMedium?.copyWith(color: c.textPrimary),
          decoration: InputDecoration(
            filled: true,
            fillColor: c.surfaceMuted,
            prefixIcon: Icon(Icons.wallet_outlined, color: c.textMuted),
            enabledBorder: OutlineInputBorder(
              borderRadius: DsRadius.brMd,
              borderSide: BorderSide(color: c.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: DsRadius.brMd,
              borderSide: BorderSide(color: c.brand),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          ),
          items: <DropdownMenuItem<String>>[
            for (final Wallet w in wallets)
              DropdownMenuItem<String>(
                value: w.id,
                child: Row(
                  children: <Widget>[
                    Icon(walletIcon(w), size: 18, color: walletColor(w)),
                    const SizedBox(width: DsSpacing.sm),
                    Flexible(
                        child: Text(walletName(l, w),
                            overflow: TextOverflow.ellipsis)),
                  ],
                ),
              ),
          ],
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// "Part of a trip" (SmartTrip): none, or one of the user's trips, those
/// under way and coming first. Shown only once there is a trip.
class _TripDropdown extends ConsumerWidget {
  const _TripDropdown({required this.value, required this.onChanged});
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLocalizations l = AppLocalizations.of(context);
    final List<Trip> trips =
        ref.watch(tripsProvider).valueOrNull ?? const <Trip>[];
    if (trips.isEmpty) return const SizedBox.shrink();
    final DateTime now = AppClock.now();
    final List<Trip> ordered = <Trip>[
      ...TripMath.current(trips, now),
      ...TripMath.past(trips, now),
    ];
    final String? selected =
        ordered.any((Trip x) => x.id == value) ? value : null;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: DsSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('${l.fieldTrip} (${l.optional})',
              style: t.labelMedium?.copyWith(color: c.textMuted)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String?>(
            // Follows the date until the user picks one.
            key: ValueKey<String?>(selected),
            initialValue: selected,
            isExpanded: true,
            dropdownColor: c.bgElevated,
            style: t.bodyMedium?.copyWith(color: c.textPrimary),
            decoration: InputDecoration(
              filled: true,
              fillColor: c.surfaceMuted,
              prefixIcon: Icon(Icons.flight_takeoff_outlined,
                  size: 18, color: c.textMuted),
              enabledBorder: OutlineInputBorder(
                borderRadius: DsRadius.brMd,
                borderSide: BorderSide(color: c.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: DsRadius.brMd,
                borderSide: BorderSide(color: c.brand),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            ),
            items: <DropdownMenuItem<String?>>[
              DropdownMenuItem<String?>(value: null, child: Text(l.tripNone)),
              for (final Trip x in ordered)
                DropdownMenuItem<String?>(
                  value: x.id,
                  child: Text(x.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

/// The trip's items as chips (flights, stay…), above the category.
class _TripItemChips extends StatelessWidget {
  const _TripItemChips(
      {required this.kind, required this.selected, required this.onPick});
  final TripKind kind;
  final TripItem? selected;
  final ValueChanged<TripItem> onPick;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l.tripItemPick, style: t.labelMedium?.copyWith(color: c.textMuted)),
        const SizedBox(height: 6),
        Wrap(
          spacing: DsSpacing.xs,
          runSpacing: DsSpacing.xs,
          children: <Widget>[
            for (final TripItem i in TripItems.plannedFor(kind))
              ChoiceChip(
                avatar: Icon(tripItemIcon(i),
                    size: 16,
                    color: selected == i ? c.onBrand : tripItemColor(i)),
                label: Text(tripItemLabel(l, i)),
                selected: selected == i,
                showCheckmark: false,
                selectedColor: c.brand,
                labelStyle: t.bodySmall?.copyWith(
                    color: selected == i ? c.onBrand : c.textPrimary),
                onSelected: (_) => onPick(i),
              ),
          ],
        ),
      ],
    );
  }
}

/// One more category of a split receipt and its amount.
class _SplitLine {
  String? category;
  final TextEditingController amount = TextEditingController();
}

/// The other categories of a split receipt, what's left for the first
/// one, and adding or removing a category.
class _SplitSection extends StatelessWidget {
  const _SplitSection({
    required this.lines,
    required this.rest,
    required this.categories,
    required this.onAdd,
    required this.onRemove,
    required this.onCategory,
    required this.onCancel,
  });

  final List<_SplitLine> lines;
  final Money rest;
  final List<String> categories;
  final VoidCallback onAdd;
  final ValueChanged<_SplitLine> onRemove;
  final void Function(_SplitLine line, String? category) onCategory;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLocalizations l = AppLocalizations.of(context);
    final bool over = rest.minorUnits <= 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: DsSpacing.xs),
        // What the first category keeps.
        Row(
          children: <Widget>[
            Icon(Icons.subdirectory_arrow_right_rounded,
                size: 16, color: over ? c.expense : c.textMuted),
            const SizedBox(width: DsSpacing.xs),
            Expanded(
              child: Text(l.splitRest,
                  style: t.labelMedium?.copyWith(color: c.textMuted)),
            ),
            Text(MoneyFormatter.format(rest),
                style: t.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: over ? c.expense : c.textPrimary)),
          ],
        ),
        if (over)
          Padding(
            padding: const EdgeInsets.only(top: DsSpacing.xs),
            child: Text(l.splitTooMuch,
                style: t.labelSmall?.copyWith(color: c.expense)),
          ),
        const SizedBox(height: DsSpacing.md),
        for (final _SplitLine line in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: DsSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: _CategoryDropdown(
                    // A split is always an expense: its lines show their badges.
                    badgeType: TransactionType.expense,
                    hint: l.selectCategory,
                    value: line.category,
                    items: categories,
                    onChanged: (String? v) => onCategory(line, v),
                    validator: (String? v) =>
                        v == null ? l.selectCategory : null,
                  ),
                ),
                const SizedBox(width: DsSpacing.sm),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: line.amount,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: t.bodyMedium?.copyWith(color: c.textPrimary),
                    decoration: InputDecoration(
                      hintText: l.fieldAmount,
                      filled: true,
                      fillColor: c.surfaceMuted,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: DsRadius.brMd,
                        borderSide: BorderSide(color: c.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: DsRadius.brMd,
                        borderSide: BorderSide(color: c.brand),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 14),
                    ),
                    validator: (String? v) =>
                        (AmountInput.parse(v ?? '') ?? 0) > 0
                            ? null
                            : l.valAmountInvalid,
                  ),
                ),
                IconButton(
                  tooltip: l.delete,
                  onPressed: () => onRemove(line),
                  icon: Icon(Icons.close_rounded, color: c.textMuted),
                ),
              ],
            ),
          ),
        Wrap(
          spacing: DsSpacing.sm,
          children: <Widget>[
            TextButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(l.splitAddLine),
            ),
            TextButton(onPressed: onCancel, child: Text(l.splitCancel)),
          ],
        ),
      ],
    );
  }
}

/// The calculator button beside the amount: the field's height, a light
/// brand tint and a brand icon, clear in light and dark alike.
class _CalcFieldButton extends StatelessWidget {
  const _CalcFieldButton({required this.tooltip, required this.onTap});

  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Tooltip(
      message: tooltip,
      child: Material(
        key: const Key('amount-calculator'),
        color: c.brand.withValues(alpha: 0.14),
        shape: RoundedRectangleBorder(
          borderRadius: DsRadius.brMd,
          side: BorderSide(color: c.brand.withValues(alpha: 0.45)),
        ),
        child: InkWell(
          customBorder:
              const RoundedRectangleBorder(borderRadius: DsRadius.brMd),
          onTap: onTap,
          child: SizedBox(
            width: 52,
            height: 52,
            child: Icon(Icons.calculate_rounded, size: 26, color: c.brand),
          ),
        ),
      ),
    );
  }
}

/// "Where does it go?" for a new extra income: stays in the balance, all to
/// a goal, or a share of it to a goal, with what goes where in one line.
class _IncomeRouteSection extends StatelessWidget {
  const _IncomeRouteSection({
    required this.route,
    required this.share,
    required this.goals,
    required this.goal,
    required this.amount,
    required this.onRoute,
    required this.onShare,
    required this.onGoal,
    required this.onNewGoal,
  });

  final IncomeRoute route;
  final int share;
  final List<Goal> goals;
  final Goal? goal;
  final Money amount;
  final ValueChanged<IncomeRoute> onRoute;
  final ValueChanged<int> onShare;
  final ValueChanged<Goal> onGoal;
  final VoidCallback onNewGoal;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final bool toGoal = route != IncomeRoute.keep;
    final int minor = goal == null
        ? 0
        : IncomeRouting.toGoal(amount.minorUnits, route, share);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l.incomeRouteTitle, style: t.titleSmall),
        const SizedBox(height: DsSpacing.sm),
        Wrap(
          spacing: DsSpacing.sm,
          runSpacing: DsSpacing.sm,
          children: <Widget>[
            for (final (IncomeRoute r, String label) in <(IncomeRoute, String)>[
              (IncomeRoute.keep, l.incomeRouteKeep),
              (IncomeRoute.all, l.incomeRouteAll),
              (IncomeRoute.part, l.incomeRoutePart),
            ])
              ChoiceChip(
                key: Key('income-route-${r.name}'),
                label: Text(label),
                selected: route == r,
                onSelected: (_) => onRoute(r),
              ),
          ],
        ),
        if (toGoal && goals.isEmpty) ...<Widget>[
          const SizedBox(height: DsSpacing.sm),
          TextButton.icon(
            onPressed: onNewGoal,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(l.incomeRouteNewGoal),
          ),
        ],
        if (toGoal && goals.length > 1) ...<Widget>[
          const SizedBox(height: DsSpacing.sm),
          Wrap(
            spacing: DsSpacing.sm,
            runSpacing: DsSpacing.sm,
            children: <Widget>[
              for (final Goal g in goals)
                ChoiceChip(
                  label: Text(g.name),
                  selected: g.id == goal?.id,
                  onSelected: (_) => onGoal(g),
                ),
            ],
          ),
        ],
        if (route == IncomeRoute.part && goals.isNotEmpty) ...<Widget>[
          const SizedBox(height: DsSpacing.sm),
          Wrap(
            spacing: DsSpacing.sm,
            children: <Widget>[
              for (final int v in IncomeRouting.shares)
                ChoiceChip(
                  label: Text(ltr('$v%')),
                  selected: v == share,
                  onSelected: (_) => onShare(v),
                ),
            ],
          ),
        ],
        if (toGoal && goal != null && minor > 0) ...<Widget>[
          const SizedBox(height: DsSpacing.xs),
          Text(
            l.incomeRoutePreview(
                MoneyFormatter.format(Money(minor, amount.currencyCode)),
                MoneyFormatter.format(
                    Money(amount.minorUnits - minor, amount.currencyCode))),
            style: t.labelSmall?.copyWith(color: c.textMuted),
          ),
        ],
      ],
    );
  }
}

/// "Paid now / on credit" for an expense, and the shop's name when on
/// credit, with the shops already on credit offered as chips.
class _CreditSection extends StatelessWidget {
  const _CreditSection({
    required this.onCredit,
    required this.shop,
    required this.shops,
    required this.onChanged,
    required this.onPick,
  });

  final bool onCredit;
  final TextEditingController shop;
  final List<String> shops;
  final ValueChanged<bool> onChanged;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: DsSpacing.sm,
          children: <Widget>[
            ChoiceChip(
              key: const Key('credit-off'),
              label: Text(l.creditPaidNow),
              selected: !onCredit,
              onSelected: (_) => onChanged(false),
            ),
            ChoiceChip(
              key: const Key('credit-on'),
              label: Text(l.creditOnCredit),
              selected: onCredit,
              onSelected: (_) => onChanged(true),
            ),
          ],
        ),
        if (onCredit) ...<Widget>[
          const SizedBox(height: DsSpacing.sm),
          DsTextField(
            label: l.creditShop,
            controller: shop,
            prefixIcon: Icons.storefront_outlined,
            validator: (String? v) =>
                onCredit && (v ?? '').trim().isEmpty ? l.creditShopRequired : null,
          ),
          if (shops.isNotEmpty) ...<Widget>[
            const SizedBox(height: DsSpacing.xs),
            Wrap(
              spacing: DsSpacing.xs,
              runSpacing: DsSpacing.xs,
              children: <Widget>[
                for (final String name in shops.take(8))
                  ActionChip(
                    label: Text(name),
                    onPressed: () => onPick(name),
                  ),
              ],
            ),
          ],
          const SizedBox(height: DsSpacing.xs),
          Text(l.creditHint,
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: c.textMuted)),
        ],
      ],
    );
  }
}

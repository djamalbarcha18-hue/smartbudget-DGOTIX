import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/core/l10n/date_text.dart';
import 'package:smartbudget/core/money/amount_input.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/settings/base_currency_controller.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/design_system/components/amount_dialog.dart';
import 'package:smartbudget/design_system/components/centimes_hint.dart';
import 'package:smartbudget/design_system/components/currency_suffix.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/components/latin_digits_formatter.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/ramadan/application/ramadan_controller.dart';
import 'package:smartbudget/features/ramadan/domain/ramadan_plan.dart';
import 'package:smartbudget/features/ramadan/domain/season_slot.dart';
import 'package:smartbudget/features/ramadan/presentation/ramadan_text.dart';
import 'package:smartbudget/features/seasons/domain/season.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// One screen: the total, how it is shared between the stages, what counts
/// and the first day. Everything has a ready answer but the total.
class RamadanSetup extends ConsumerStatefulWidget {
  const RamadanSetup({super.key, required this.moment, this.onDone});
  final RamadanMoment moment;

  /// After saving, or leaving an edit.
  final VoidCallback? onDone;

  @override
  ConsumerState<RamadanSetup> createState() => _RamadanSetupState();
}

class _RamadanSetupState extends ConsumerState<RamadanSetup> {
  late final SeasonPlan? _plan = widget.moment.plan;
  late final RamadanDetails? _old = _plan?.ramadan;
  late final TextEditingController _total = TextEditingController(
      // The weeks' total: Eid money is set on its own line below.
      text: _stagesTotal == 0
          ? ''
          : AmountInput.text(
              Money(_stagesTotal, _plan!.budget.currencyCode).asDouble));
  late int _eid = _old?.eid ?? 0;
  int get _stagesTotal =>
      (_plan?.budget.minorUnits ?? 0) - (_old?.eid ?? 0);
  late final Set<String> _cats =
      (_old?.categories ?? RamadanDetails.defaultCategories).toSet();
  late DateTime _start = widget.moment.start;
  late int _days =
      RamadanMath.daysOf(widget.moment.start, widget.moment.end).clamp(29, 30);
  late List<int> _shares = _old?.shares ?? List<int>.filled(5, 0);
  bool _allCats = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_old == null) _spread();
  }

  @override
  void dispose() {
    _total.dispose();
    super.dispose();
  }

  String get _currency =>
      _plan?.budget.currencyCode ?? ref.read(baseCurrencyProvider);

  int get _totalMinor {
    final double? v = parseAmount(_total.text);
    return v == null ? 0 : Money.fromDouble(v, _currency).minorUnits;
  }

  /// Stages already over keep what they had.
  int get _firstOpen {
    final int day =
        RamadanMath.dayNumber(_start, ref.read(seasonTodayProvider));
    return RamadanMath.stageOfDay(day);
  }

  void _spread() {
    final int total = _totalMinor;
    final RamadanDetails? old = _old;
    if (old == null) {
      _shares = RamadanMath.split(total, from: _firstOpen);
      _error = null;
      return;
    }
    final List<int>? next =
        RamadanMath.rescale(old.shares, total, from: _firstOpen);
    _error = next == null && total > 0
        ? RamadanText(appLangOf(context)).sharesTooHigh
        : null;
    if (next != null) _shares = next;
  }

  void _moveStart(int by) => setState(() {
        _start = addDays(_start, by);
        if (_old == null) _spread();
      });

  Future<void> _editShare(RamadanText r, int i) async {
    final double unit = Money.fromDouble(1, _currency).minorUnits.toDouble();
    final double? v = await showAmountDialog(context,
        title: r.stage(i), initial: _shares[i] / unit, currency: _currency);
    if (v == null || !mounted) return;
    final List<int>? next = RamadanMath.withShare(
        _shares, i, Money.fromDouble(v, _currency).minorUnits,
        from: _firstOpen);
    setState(() {
      _error = next == null ? r.sharesTooHigh : null;
      if (next != null) _shares = next;
    });
  }

  Future<void> _editEid(RamadanText r) async {
    final double unit = Money.fromDouble(1, _currency).minorUnits.toDouble();
    final double? v = await showAmountDialog(context,
        title: r.eidShare,
        initial: _eid == 0 ? null : _eid / unit,
        currency: _currency);
    if (v == null || !mounted) return;
    setState(() => _eid = Money.fromDouble(v, _currency).minorUnits.clamp(0, 1 << 52));
  }

  Future<void> _save(AppLocalizations l, RamadanText r) async {
    if (_saving) return;
    final int total = _totalMinor;
    final String? problem = total <= 0
        ? l.valAmountInvalid
        : _cats.isEmpty
            ? r.chooseCats
            : _shares.fold(0, (int a, int b) => a + b) != total
                ? r.sharesTooHigh
                : null;
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() => _saving = true);
    await ref.read(ramadanActionsProvider).savePlan(
          existing: _plan,
          start: _start,
          days: _days,
          shares: _shares,
          categories: _cats.toList(),
          currency: _currency,
          today: ref.read(seasonTodayProvider),
          eid: _eid,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final AppLang lang = appLangOf(context);
    final RamadanText r = RamadanText(lang);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final Locale locale = Localizations.localeOf(context);
    final TextStyle? head = t.titleSmall?.copyWith(fontWeight: FontWeight.w700);
    final TextStyle? hint = t.bodySmall?.copyWith(color: c.textMuted);
    final List<String> cats = <String>[
      ...RamadanDetails.defaultCategories,
      for (final String x in _cats)
        if (!RamadanDetails.defaultCategories.contains(x)) x,
      if (_allCats)
        for (final String x in Catalog.expenseCategories)
          if (!RamadanDetails.defaultCategories.contains(x) &&
              !_cats.contains(x))
            x,
    ];
    final int open = _firstOpen;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                key: const ValueKey<String>('ramadan-total'),
                controller: _total,
                inputFormatters: LatinDigitsFormatter.only,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: r.total,
                  suffixIcon: CurrencySuffix(_currency),
                ),
                onChanged: (_) => setState(_spread),
              ),
              if (_totalMinor > 0) ...<Widget>[
                // In Algeria the total is said in millions: a zero too many
                // shows here at once.
                CentimesHint(Money(_totalMinor, _currency),
                    style: head?.copyWith(color: c.brand),
                    padding: const EdgeInsets.only(top: DsSpacing.xs)),
                const SizedBox(height: DsSpacing.lg),
                Text(r.suggested, style: hint),
                const SizedBox(height: DsSpacing.xs),
                for (int i = open; i < RamadanMath.stages; i++)
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _editShare(r, i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text('${r.stage(i)} · ${r.topicWith(i, eid: _eid > 0)}',
                                style: t.bodyMedium),
                          ),
                          const SizedBox(width: DsSpacing.sm),
                          Text(
                              ltr(MoneyFormatter.format(
                                  Money(_shares[i], _currency),
                                  trimWholeDecimals: true)),
                              style: head),
                          const SizedBox(width: DsSpacing.xs),
                          Icon(Icons.edit_outlined,
                              size: 16, color: c.textFaint),
                        ],
                      ),
                    ),
                  ),
                Divider(height: DsSpacing.lg, color: c.border),
                InkWell(
                  key: const ValueKey<String>('ramadan-eid'),
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _editEid(r),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(r.eidShare, style: t.bodyMedium),
                              Text(r.eidShareHint, style: hint),
                            ],
                          ),
                        ),
                        const SizedBox(width: DsSpacing.sm),
                        Text(
                            _eid == 0
                                ? r.eidAdd
                                : ltr(MoneyFormatter.format(
                                    Money(_eid, _currency),
                                    trimWholeDecimals: true)),
                            style: _eid == 0
                                ? head?.copyWith(color: c.brand)
                                : head),
                        const SizedBox(width: DsSpacing.xs),
                        Icon(
                            _eid == 0
                                ? Icons.add_rounded
                                : Icons.edit_outlined,
                            size: 16,
                            color: _eid == 0 ? c.brand : c.textFaint),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: DsSpacing.gridGap),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(r.countedCats, style: head),
              const SizedBox(height: DsSpacing.xxs),
              Text(r.countedHint, style: hint),
              const SizedBox(height: DsSpacing.md),
              Wrap(
                spacing: DsSpacing.sm,
                runSpacing: DsSpacing.xs,
                children: <Widget>[
                  for (final String x in cats)
                    FilterChip(
                      label: Text(Catalog.label(x, lang: lang)),
                      selected: _cats.contains(x),
                      onSelected: (bool on) => setState(
                          () => on ? _cats.add(x) : _cats.remove(x)),
                    ),
                  if (!_allCats)
                    ActionChip(
                      avatar: const Icon(Icons.add_rounded, size: 16),
                      label: Text(r.more),
                      onPressed: () => setState(() => _allCats = true),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: DsSpacing.gridGap),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(r.firstDay, style: head),
                        const SizedBox(height: DsSpacing.xxs),
                        Text(dayText(locale, _start), style: t.bodyMedium),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: '-1',
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: daysBetween(_expected, _start) <= -2
                        ? null
                        : () => _moveStart(-1),
                  ),
                  IconButton(
                    tooltip: '+1',
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: daysBetween(_expected, _start) >= 2
                        ? null
                        : () => _moveStart(1),
                  ),
                ],
              ),
              Text(r.moon, style: hint),
              const SizedBox(height: DsSpacing.md),
              Row(
                children: <Widget>[
                  Expanded(child: Text(r.length, style: t.bodyMedium)),
                  for (final int n in const <int>[29, 30])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                          start: DsSpacing.sm),
                      child: ChoiceChip(
                        label: Text('$n'),
                        selected: _days == n,
                        onSelected: (_) => setState(() => _days = n),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: DsSpacing.lg),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: DsSpacing.md),
            child: Text(_error!,
                textAlign: TextAlign.center,
                style: t.bodySmall?.copyWith(color: c.expense)),
          ),
        DsButton(
          label: l.save,
          expand: true,
          onPressed: _saving ? null : () => _save(l, r),
        ),
        if (_old != null) ...<Widget>[
          const SizedBox(height: DsSpacing.sm),
          DsButton(
            label: l.cancel,
            variant: DsButtonVariant.ghost,
            expand: true,
            onPressed: widget.onDone,
          ),
        ],
      ],
    );
  }

  /// The calendar's own date: a sighting moves it by a day, two at most.
  DateTime get _expected => SeasonCalendar.window(
          SeasonKind.ramadan, SeasonCalendar.hijriYear(addDays(widget.moment.start, 10)))
      .start;
}

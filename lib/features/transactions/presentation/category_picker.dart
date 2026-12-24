import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/core/l10n/app_lang.dart';
import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_radius.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/transactions/application/category_styles_controller.dart';
import 'package:smartbudget/features/transactions/application/custom_categories_controller.dart';
import 'package:smartbudget/features/transactions/application/transactions_controller.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/transactions/presentation/category_badge.dart';
import 'package:smartbudget/features/transactions/presentation/category_look_picker.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The user's most used categories of [type], most used first (from the
/// entries on the device; nothing is stored for it).
List<String> mostUsedCategories(
    List<Transaction> txns, TransactionType type, List<String> known,
    {int max = 8}) {
  final Map<String, int> count = <String, int>{};
  for (final Transaction t in txns) {
    if (t.type != type || !known.contains(t.category)) continue;
    count.update(t.category, (int v) => v + 1, ifAbsent: () => 1);
  }
  final List<String> out = count.keys.toList()
    ..sort((String a, String b) => count[b]!.compareTo(count[a]!));
  return out.take(max).toList();
}

/// The category field of the entry form: shows the chosen category; a tap
/// opens [CategoryPickerSheet]. Validates like a form field.
class CategoryPickerField extends FormField<String> {
  CategoryPickerField({
    super.key,
    required String label,
    required String hint,
    required TransactionType type,
    required String? value,
    required ValueChanged<String> onChanged,
    super.validator,
  }) : super(
          initialValue: value,
          builder: (FormFieldState<String> state) {
            final BuildContext context = state.context;
            final DsColors c = context.dsColors;
            final TextTheme t = Theme.of(context).textTheme;
            final AppLang lang = appLangOf(context);
            final String? v = value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(label, style: t.labelMedium?.copyWith(color: c.textMuted)),
                const SizedBox(height: 6),
                Material(
                  color: c.surfaceMuted,
                  shape: RoundedRectangleBorder(
                    borderRadius: DsRadius.brMd,
                    side: BorderSide(
                        color: state.hasError ? c.expense : c.border),
                  ),
                  child: InkWell(
                    borderRadius: DsRadius.brMd,
                    onTap: () async {
                      final String? picked =
                          await CategoryPickerSheet.show(context, type: type, selected: v);
                      if (picked != null) {
                        state.didChange(picked);
                        onChanged(picked);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      child: Row(
                        children: <Widget>[
                          if (v != null) ...<Widget>[
                            CategoryBadge(category: v, type: type, size: 28),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: Text(
                              v == null ? hint : Catalog.label(v, lang: lang),
                              overflow: TextOverflow.ellipsis,
                              style: t.bodyMedium?.copyWith(
                                  color: v == null ? c.textFaint : c.textPrimary),
                            ),
                          ),
                          Icon(Icons.grid_view_rounded,
                              size: 18, color: c.textMuted),
                        ],
                      ),
                    ),
                  ),
                ),
                if (state.hasError) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(state.errorText!,
                      style: t.bodySmall?.copyWith(color: c.expense)),
                ],
              ],
            );
          },
        );
}

/// Picking a category: a search line, the user's most used ones, then every
/// category in a grid (four across), and "New category" to add one on the
/// spot. Returns the chosen category, or null when closed.
class CategoryPickerSheet extends ConsumerStatefulWidget {
  const CategoryPickerSheet({super.key, required this.type, this.selected});
  final TransactionType type;
  final String? selected;

  static Future<String?> show(BuildContext context,
          {required TransactionType type, String? selected}) =>
      showModalBottomSheet<String>(
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => CategoryPickerSheet(type: type, selected: selected),
      );

  @override
  ConsumerState<CategoryPickerSheet> createState() =>
      _CategoryPickerSheetState();
}

class _CategoryPickerSheetState extends ConsumerState<CategoryPickerSheet> {
  String _query = '';

  Future<void> _addNew(AppLocalizations l) async {
    final (String, CustomCategoryLook?)? r =
        await showDialog<(String, CustomCategoryLook?)>(
      context: context,
      builder: (BuildContext ctx) => _NewCategoryDialog(type: widget.type),
    );
    final String v = (r?.$1 ?? '').trim();
    if (v.isEmpty || !mounted) return;
    await ref.read(customCategoriesProvider.notifier).add(widget.type, v);
    saveCategoryLook(ref, widget.type, v, r!.$2);
    if (mounted) Navigator.of(context).pop(v);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLang lang = appLangOf(context);
    final List<String> all = ref.watch(categoriesForProvider(widget.type));
    final List<String> used = mostUsedCategories(
        ref.watch(transactionsProvider).valueOrNull ?? const <Transaction>[],
        widget.type,
        all);
    final String q = _query.trim().toLowerCase();
    bool matches(String cat) =>
        q.isEmpty || Catalog.label(cat, lang: lang).toLowerCase().contains(q);
    final List<String> shown = all.where(matches).toList();

    Widget tile(String cat) {
      final bool sel = cat == widget.selected;
      return InkWell(
        borderRadius: DsRadius.brMd,
        onTap: () => Navigator.of(context).pop(cat),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          decoration: BoxDecoration(
            borderRadius: DsRadius.brMd,
            border: Border.all(
                color: sel ? c.brand : Colors.transparent, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CategoryBadge(category: cat, type: widget.type, size: 44),
              const SizedBox(height: 6),
              Text(Catalog.label(cat, lang: lang),
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: t.labelSmall?.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );
    }

    Widget grid(List<Widget> children) => GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: DsSpacing.sm,
          crossAxisSpacing: DsSpacing.xs,
          childAspectRatio: 0.82,
          children: children,
        );

    final Widget addTile = InkWell(
      borderRadius: DsRadius.brMd,
      onTap: () => _addNew(l),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.brand, width: 1.5),
            ),
            child: Icon(Icons.add_rounded, color: c.brand),
          ),
          const SizedBox(height: 6),
          Text(l.catNew,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: t.labelSmall
                  ?.copyWith(color: c.brand, fontWeight: FontWeight.w700)),
        ],
      ),
    );

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.75,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              TextField(
                onChanged: (String v) => setState(() => _query = v),
                decoration: InputDecoration(
                  isDense: true,
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: l.catSearch,
                  filled: true,
                  fillColor: c.surfaceMuted,
                  border: OutlineInputBorder(
                    borderRadius: DsRadius.brMd,
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: DsSpacing.md),
              Expanded(
                child: ListView(
                  children: <Widget>[
                    if (q.isEmpty && used.isNotEmpty) ...<Widget>[
                      Text(l.catMostUsed,
                          style: t.labelMedium?.copyWith(color: c.textMuted)),
                      const SizedBox(height: DsSpacing.sm),
                      grid(<Widget>[for (final String cat in used) tile(cat)]),
                      Divider(height: DsSpacing.xl, color: c.border),
                    ],
                    grid(<Widget>[
                      for (final String cat in shown) tile(cat),
                      addTile,
                    ]),
                    const SizedBox(height: DsSpacing.lg),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Name of a new category; once a name is typed, the icon that fits it is
/// already picked (and can be changed with one tap, PRO).
class _NewCategoryDialog extends StatefulWidget {
  const _NewCategoryDialog({required this.type});
  final TransactionType type;

  @override
  State<_NewCategoryDialog> createState() => _NewCategoryDialogState();
}

class _NewCategoryDialogState extends State<_NewCategoryDialog> {
  final TextEditingController _name = TextEditingController();
  CustomCategoryLook? _look;
  bool _picked = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() => Navigator.of(context).pop((_name.text, _look));

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final bool typed = _name.text.trim().isNotEmpty;
    return AlertDialog(
      title: Text(l.catNew),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            controller: _name,
            autofocus: true,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(hintText: l.addCategoryHint),
            onChanged: (String v) => setState(() {
              if (!_picked) _look = autoCategoryLook(v, widget.type);
            }),
            onSubmitted: (_) => _done(),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: AlignmentDirectional.topStart,
            child: AppEnv.categoryIconPicker && typed
                ? Padding(
                    padding: const EdgeInsets.only(top: DsSpacing.md),
                    child: CategoryLookRow(
                      type: widget.type,
                      name: _name.text,
                      look: _look,
                      onPicked: (CustomCategoryLook v) => setState(() {
                        _look = v;
                        _picked = true;
                      }),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l.cancel)),
        FilledButton(onPressed: _done, child: Text(l.addCategory)),
      ],
    );
  }
}

/// The categories page in Settings: every category of both kinds as a grid
/// of badges (the same as the picker), "+ New category" with the smart
/// dialog, and a tap on one's own category to change its icon (and, PRO, its
/// colour) or delete it. Built-in categories keep their fixed look, so the
/// charts keep telling neighbours apart.
class CategoryHub extends ConsumerStatefulWidget {
  const CategoryHub({super.key});

  @override
  ConsumerState<CategoryHub> createState() => _CategoryHubState();
}

class _CategoryHubState extends ConsumerState<CategoryHub> {
  TransactionType _type = TransactionType.expense;

  Future<void> _addNew() async {
    final (String, CustomCategoryLook?)? r =
        await showDialog<(String, CustomCategoryLook?)>(
      context: context,
      builder: (BuildContext ctx) => _NewCategoryDialog(type: _type),
    );
    final String v = (r?.$1 ?? '').trim();
    if (v.isEmpty || !mounted) return;
    await ref.read(customCategoriesProvider.notifier).add(_type, v);
    saveCategoryLook(ref, _type, v, r!.$2);
  }

  Future<void> _open(String cat, bool custom) async {
    final AppLocalizations l = AppLocalizations.of(context);
    final AppLang lang = appLangOf(context);
    if (!custom) {
      AppNotify.info(l.catBuiltIn);
      return;
    }
    final TransactionType type = _type;
    final String? action = await showModalBottomSheet<String>(
      useRootNavigator: true,
      context: context,
      showDragHandle: true,
      builder: (BuildContext ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CategoryBadge(category: cat, type: type, size: 52),
            const SizedBox(height: DsSpacing.sm),
            Text(Catalog.label(cat, lang: lang),
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: DsSpacing.sm),
            ListTile(
              leading: const Icon(Icons.palette_outlined),
              title: Text(l.catChangeIcon),
              onTap: () => Navigator.of(ctx).pop('look'),
            ),
            ListTile(
              leading: Icon(Icons.delete_outline_rounded,
                  color: ctx.dsColors.expense),
              title: Text(l.catDelete,
                  style: TextStyle(color: ctx.dsColors.expense)),
              onTap: () => Navigator.of(ctx).pop('delete'),
            ),
            const SizedBox(height: DsSpacing.sm),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'delete') {
      await ref.read(customCategoriesProvider.notifier).remove(type, cat);
      await ref.read(categoryStylesProvider.notifier).remove(type, cat);
      return;
    }
    final CustomCategoryLook? look = await CategoryLookSheet.show(context,
        type: type,
        look: ref.read(categoryStylesProvider)[categoryLookKey(type, cat)] ??
            autoCategoryLook(cat, type));
    if (look == null || !mounted) return;
    saveCategoryLook(ref, type, cat, look);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final AppLang lang = appLangOf(context);
    final List<String> all = ref.watch(categoriesForProvider(_type));
    final Set<String> custom =
        ref.watch(customCategoriesProvider).forType(_type).toSet();

    Widget tile(String cat) {
      final bool mine = custom.contains(cat);
      return InkWell(
        borderRadius: DsRadius.brMd,
        onTap: () => _open(cat, mine),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  CategoryBadge(category: cat, type: _type, size: 44),
                  // One's own categories carry a small pencil: they can be
                  // changed.
                  if (mine)
                    PositionedDirectional(
                      end: -4,
                      bottom: -2,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                            color: c.surface, shape: BoxShape.circle),
                        child: Icon(Icons.edit_rounded,
                            size: 12, color: c.brand),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(Catalog.label(cat, lang: lang),
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: t.labelSmall?.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );
    }

    final Widget addTile = InkWell(
      borderRadius: DsRadius.brMd,
      onTap: _addNew,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.brand, width: 1.5),
            ),
            child: Icon(Icons.add_rounded, color: c.brand),
          ),
          const SizedBox(height: 6),
          Text(l.catNew,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: t.labelSmall
                  ?.copyWith(color: c.brand, fontWeight: FontWeight.w700)),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SegmentedButton<TransactionType>(
          segments: <ButtonSegment<TransactionType>>[
            ButtonSegment<TransactionType>(
                value: TransactionType.expense,
                label: Text(l.txnTypeExpense),
                icon: const Icon(Icons.north_east_rounded, size: 16)),
            ButtonSegment<TransactionType>(
                value: TransactionType.income,
                label: Text(l.txnTypeIncome),
                icon: const Icon(Icons.south_west_rounded, size: 16)),
          ],
          selected: <TransactionType>{_type},
          onSelectionChanged: (Set<TransactionType> s) =>
              setState(() => _type = s.first),
        ),
        const SizedBox(height: DsSpacing.sm),
        Text(l.catHubHint, style: t.bodySmall?.copyWith(color: c.textMuted)),
        const SizedBox(height: DsSpacing.md),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: DsSpacing.sm,
          crossAxisSpacing: DsSpacing.xs,
          childAspectRatio: 0.7,
          children: <Widget>[
            addTile,
            // One's own first, then the built-in ones.
            for (final String cat in all) if (custom.contains(cat)) tile(cat),
            for (final String cat in all) if (!custom.contains(cat)) tile(cat),
          ],
        ),
      ],
    );
  }
}

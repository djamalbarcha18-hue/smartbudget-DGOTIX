import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/billing/application/feature_gate_provider.dart';
import 'package:smartbudget/features/billing/domain/feature_catalog.dart';
import 'package:smartbudget/features/billing/presentation/upgrade_prompt.dart';
import 'package:smartbudget/features/transactions/application/category_styles_controller.dart';
import 'package:smartbudget/features/transactions/domain/category_icon_suggest.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/transactions/presentation/category_badge.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The look a new category gets from its name alone, or null when the name
/// says nothing (it then keeps the neutral tag).
CustomCategoryLook? autoCategoryLook(String name, TransactionType type) {
  final List<String> s = suggestCategoryIcons(name, max: 1);
  if (s.isEmpty) return null;
  return CustomCategoryLook(s.first, familyForIcon(s.first, type));
}

/// Saves [look] for a category just made. The icon is free for everyone;
/// the colour is a PRO extra, so a free category takes the colour that goes
/// with its icon.
void saveCategoryLook(WidgetRef ref, TransactionType type, String name,
    CustomCategoryLook? look) {
  if (look == null || !AppEnv.categoryIconPicker) return;
  final bool pro =
      ref.read(featureGateProvider(Feature.categoryIcons)).allowed;
  ref.read(categoryStylesProvider.notifier).set(
      type,
      name,
      pro
          ? look
          : CustomCategoryLook(look.iconKey, familyForIcon(look.iconKey, type)));
}

CategoryFamily _familyOf(CustomCategoryLook? look, TransactionType type) {
  for (final CategoryFamily f in CategoryFamily.values) {
    if (f.name == look?.familyName) return f;
  }
  return type == TransactionType.income
      ? CategoryFamily.income
      : CategoryFamily.commitments;
}

/// One row under the name field: the badge as it will look, a few icons
/// that fit the name (picked while typing), and a button for all icons.
/// [look] is what the category will get; [picked] says the user chose it
/// (then typing no longer changes it).
class CategoryLookRow extends StatelessWidget {
  const CategoryLookRow({
    super.key,
    required this.type,
    required this.name,
    required this.look,
    required this.onPicked,
  });

  final TransactionType type;
  final String name;
  final CustomCategoryLook? look;
  final ValueChanged<CustomCategoryLook> onPicked;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    final Brightness b = Theme.of(context).brightness;
    final CategoryFamily fam = _familyOf(look, type);
    final Color color = familyColor(fam, c, b);
    final List<String> quick = <String>{
      if (look != null) look!.iconKey,
      ...suggestCategoryIcons(name),
      ...defaultCategoryIcons(type),
    }.take(5).toList();

    void pick(String key) {
      onPicked(CustomCategoryLook(key, familyForIcon(key, type)));
    }

    Future<void> more() async {
      final CustomCategoryLook? l =
          await CategoryLookSheet.show(context, type: type, look: look);
      if (l != null) onPicked(l);
    }

    return Row(
      children: <Widget>[
        // The badge as it will look.
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 44,
          height: 44,
          decoration: BoxDecoration(
              shape: BoxShape.circle, color: color.withValues(alpha: 0.14)),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Icon(
              pickableCategoryIcons[look?.iconKey] ??
                  (type == TransactionType.income
                      ? Icons.more_horiz_rounded
                      : Icons.label_outline_rounded),
              key: ValueKey<String?>(look?.iconKey),
              color: color,
              size: 22,
            ),
          ),
        ),
        Container(
          width: 1,
          height: 28,
          margin: const EdgeInsets.symmetric(horizontal: DsSpacing.sm),
          color: c.border,
        ),
        // As many quick icons as fit, then the button for all icons, which
        // stays in view.
        Expanded(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) {
              final int fit =
                  ((box.maxWidth - _IconDot.extent) / _IconDot.extent)
                      .floor()
                      .clamp(1, quick.length);
              return Row(
                children: <Widget>[
                  for (final String k in quick.take(fit))
                    _IconDot(
                      icon: pickableCategoryIcons[k]!,
                      selected: k == look?.iconKey,
                      color: color,
                      onTap: () => pick(k),
                    ),
                  _IconDot(
                    key: const ValueKey<String>('allCategoryIcons'),
                    icon: Icons.grid_view_rounded,
                    selected: false,
                    color: c.brand,
                    tint: true,
                    onTap: more,
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _IconDot extends StatelessWidget {
  const _IconDot({
    super.key,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
    this.tint = false,
  });

  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  final bool tint;

  /// Width of one dot with its gap.
  static const double extent = 42;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 6),
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected || tint
                ? color.withValues(alpha: 0.16)
                : Colors.transparent,
            border: Border.all(
                color: selected ? color : c.border, width: selected ? 1.5 : 1),
          ),
          child: Icon(icon,
              size: 18, color: selected || tint ? color : c.textMuted),
        ),
      ),
    );
  }
}

/// All icons in groups, with the colours on top and the badge as it will
/// look. Returns the new look, or null when closed without saving.
class CategoryLookSheet extends ConsumerStatefulWidget {
  const CategoryLookSheet({super.key, required this.type, this.look});

  final TransactionType type;
  final CustomCategoryLook? look;

  static Future<CustomCategoryLook?> show(BuildContext context,
          {required TransactionType type, CustomCategoryLook? look}) =>
      showModalBottomSheet<CustomCategoryLook>(
        useRootNavigator: true,
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) => CategoryLookSheet(type: type, look: look),
      );

  @override
  ConsumerState<CategoryLookSheet> createState() => _CategoryLookSheetState();
}

class _CategoryLookSheetState extends ConsumerState<CategoryLookSheet> {
  late String? _key = widget.look?.iconKey;
  late CategoryFamily _family = _familyOf(widget.look, widget.type);

  // Picking an icon brings its colour, until a colour is picked by hand.
  late bool _colourByHand = widget.look != null &&
      widget.look!.familyName !=
          familyForIcon(widget.look!.iconKey, widget.type);

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final Brightness b = Theme.of(context).brightness;
    final bool income = widget.type == TransactionType.income;
    final Color color = familyColor(_family, c, b);
    final List<List<String>> groups = categoryIconGroupsFor(widget.type);
    // Icons are free; picking the colour by hand is a PRO extra.
    final bool pro =
        ref.watch(featureGateProvider(Feature.categoryIcons)).allowed;

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.72,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: DsSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color.withValues(alpha: 0.14)),
                    child: Icon(
                        pickableCategoryIcons[_key] ??
                            Icons.label_outline_rounded,
                        color: color,
                        size: 26),
                  ),
                  const SizedBox(width: DsSpacing.md),
                  Expanded(
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        if (!pro)
                          Icon(Icons.lock_rounded,
                              size: 16, color: c.textMuted),
                        for (final CategoryFamily f in income
                            ? pickableIncomeFamilies
                            : pickableFamilies)
                          InkResponse(
                            onTap: () {
                              if (!PlanLimits.allow(
                                  context, Feature.categoryIcons)) {
                                return;
                              }
                              setState(() {
                                _family = f;
                                _colourByHand = true;
                              });
                            },
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: familyColor(f, c, b),
                                border: Border.all(
                                    color: f == _family
                                        ? c.textPrimary
                                        : Colors.transparent,
                                    width: 2),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: DsSpacing.md),
              Expanded(
                child: ListView(
                  children: <Widget>[
                    for (int i = 0; i < groups.length; i++) ...<Widget>[
                      if (i > 0)
                        Divider(height: DsSpacing.lg, color: c.border),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          for (final String k in groups[i])
                            _IconDot(
                              icon: pickableCategoryIcons[k]!,
                              selected: k == _key,
                              color: color,
                              onTap: () => setState(() {
                                _key = k;
                                if (!_colourByHand) {
                                  _family = _familyOf(
                                      CustomCategoryLook(
                                          k, familyForIcon(k, widget.type)),
                                      widget.type);
                                }
                              }),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: DsSpacing.md),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: DsSpacing.md),
                child: FilledButton(
                  onPressed: _key == null
                      ? null
                      : () => Navigator.of(context)
                          .pop(CustomCategoryLook(_key!, _family.name)),
                  child: Text(l.save),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

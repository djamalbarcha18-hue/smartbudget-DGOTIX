import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:smartbudget/core/l10n/app_lang_context.dart';
import 'package:smartbudget/design_system/components/ds_back_button.dart';
import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/glass_card.dart';
import 'package:smartbudget/design_system/icons/sb_icons.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/digital_store/savings_jars/application/jar_cards_controller.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_card.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_texts.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_themes.dart';
import 'package:smartbudget/features/digital_store/savings_jars/presentation/jar_studio_page.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The user's savings cards: open one to design, print or tick it off.
class JarCardsPage extends ConsumerWidget {
  const JarCardsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final List<JarCard> cards =
        ref.watch(jarCardsProvider).valueOrNull ?? const <JarCard>[];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(DsSpacing.pageGutter),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const DsBackButton(fallbackRoute: '/store'),
                  const SizedBox(width: DsSpacing.sm),
                  Expanded(
                    child: Text(l.jarMyCards,
                        style: t.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800)),
                  ),
                  DsButton(
                    label: l.jarNew,
                    icon: Icons.add_rounded,
                    onPressed: () => context.push('/store/savings-jars/new'),
                  ),
                ],
              ),
              const SizedBox(height: DsSpacing.xl),
              if (cards.isEmpty)
                GlassCard(
                  padding: const EdgeInsets.all(DsSpacing.x3l),
                  child: Column(
                    children: <Widget>[
                      Icon(SbIcons.moneyBox, size: 44, color: c.brand),
                      const SizedBox(height: DsSpacing.md),
                      Text(l.jarEmpty,
                          textAlign: TextAlign.center,
                          style: t.bodyMedium?.copyWith(color: c.textMuted)),
                      const SizedBox(height: DsSpacing.lg),
                      DsButton(
                        label: l.jarNew,
                        icon: Icons.add_rounded,
                        onPressed: () =>
                            context.push('/store/savings-jars/new'),
                      ),
                    ],
                  ),
                )
              else
                for (final JarCard card in cards)
                  Padding(
                    padding: const EdgeInsets.only(bottom: DsSpacing.md),
                    child: _CardTile(card: card),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardTile extends ConsumerWidget {
  const _CardTile({required this.card});
  final JarCard card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final JarTheme theme = JarThemes.resolve(card.themeId, card.accent);
    final double p = card.progress.clamp(0.0, 1.0);

    Future<void> delete() async {
      final bool? yes = await showDialog<bool>(
        context: context,
        builder: (BuildContext ctx) => AlertDialog(
          title: Text(l.jarDelete),
          content: Text(l.jarDeleteConfirm),
          actions: <Widget>[
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(l.cancel)),
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text(l.delete, style: TextStyle(color: c.expense))),
          ],
        ),
      );
      if (yes == true) await ref.read(jarCardActionsProvider).delete(card.id);
    }

    return GlassCard(
      onTap: () => context.push('/store/savings-jars/${card.id}'),
      child: Row(
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Color(theme.header),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Color(theme.jarBorder)),
            ),
            child: Icon(
                card.complete
                    ? Icons.emoji_events_rounded
                    : SbIcons.moneyBoxFilled,
                color: Color(theme.onHeader)),
          ),
          const SizedBox(width: DsSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(jarTitleOf(l, card, appLangOf(context)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                    '${JarMoney.withSymbol(card.saved)} / '
                    '${JarMoney.withSymbol(card.target)} · '
                    '${l.jarJars(card.count)}',
                    style: t.bodySmall?.copyWith(color: c.textMuted)),
                const SizedBox(height: DsSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: p,
                    minHeight: 6,
                    backgroundColor: c.surfaceMuted,
                    color: c.saving,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: DsSpacing.md),
          Text(JarMoney.percent(p),
              style: t.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800, color: c.saving)),
          IconButton(
            tooltip: l.jarDelete,
            onPressed: delete,
            icon: Icon(Icons.delete_outline_rounded, color: c.textMuted),
          ),
        ],
      ),
    );
  }
}

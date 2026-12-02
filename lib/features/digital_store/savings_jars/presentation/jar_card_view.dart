import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_card.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_layout.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_texts.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_themes.dart';

/// The printable savings card, drawn on screen exactly as the PDF lays it
/// out: the page is built at its size in points (A4: 595 × 842) and scaled
/// to fit, so what the user sees is what prints. Tapping a jar ticks it.
class JarCardView extends StatelessWidget {
  const JarCardView({
    super.key,
    required this.card,
    required this.texts,
    this.onJarTap,
  });

  final JarCard card;
  final JarCardTexts texts;
  final ValueChanged<int>? onJarTap;

  /// A4 in points; A3 has the same proportions, so one design serves both.
  static const double shortSide = 595;
  static const double longSide = 842;

  @override
  Widget build(BuildContext context) {
    final double w = card.landscape ? longSide : shortSide;
    final double h = card.landscape ? shortSide : longSide;
    final JarTheme t = JarThemes.byId(card.themeId);
    return AspectRatio(
      aspectRatio: w / h,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          boxShadow: const <BoxShadow>[
            BoxShadow(
                color: Color(0x22000000), blurRadius: 18, offset: Offset(0, 6)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: FittedBox(
            child: SizedBox(
              width: w,
              height: h,
              child: Directionality(
                textDirection:
                    texts.rtl ? TextDirection.rtl : TextDirection.ltr,
                child: _Page(card: card, theme: t, texts: texts, onJarTap: onJarTap),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({
    required this.card,
    required this.theme,
    required this.texts,
    required this.onJarTap,
  });

  final JarCard card;
  final JarTheme theme;
  final JarCardTexts texts;
  final ValueChanged<int>? onJarTap;

  @override
  Widget build(BuildContext context) {
    final JarTheme t = theme;
    final Color ink = Color(t.ink);
    final Color muted = Color(t.muted);
    final Color accent = Color(t.accent);
    return Container(
      color: Color(t.page),
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Brand row: DGOTIX and SmartBudget, side by side.
          Row(
            children: <Widget>[
              SvgPicture.asset(
                t.dark ? BrandAssets.dgotixMono : BrandAssets.dgotixColored,
                height: 18,
              ),
              const Spacer(),
              Text('SmartBudget',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                      color: t.dark ? ink : accent,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      letterSpacing: 0.2)),
            ],
          ),
          const SizedBox(height: 12),
          _Header(card: card, theme: t, texts: texts),
          const SizedBox(height: 14),
          Expanded(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints box) {
                final JarGrid g = JarLayout.grid(
                    card.count, box.maxWidth, box.maxHeight,
                    gap: _gap);
                return _Grid(
                    card: card, theme: t, grid: g, onJarTap: onJarTap);
              },
            ),
          ),
          const SizedBox(height: 12),
          _Progress(card: card, theme: t, texts: texts),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                  child: _Line(
                      label: texts.nameLine,
                      value: card.owner,
                      ink: ink,
                      muted: muted)),
              const SizedBox(width: 16),
              Expanded(
                  flex: 2,
                  child: _Line(
                      label: texts.notesLine,
                      value: card.note,
                      ink: ink,
                      muted: muted)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Text(texts.tagline,
                  style: TextStyle(
                      color: accent, fontSize: 9, fontWeight: FontWeight.w700)),
              const Spacer(),
              Text('dgotix.com',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(color: muted, fontSize: 9)),
            ],
          ),
        ],
      ),
    );
  }

  static const double _gap = 5;
}

class _Header extends StatelessWidget {
  const _Header({required this.card, required this.theme, required this.texts});
  final JarCard card;
  final JarTheme theme;
  final JarCardTexts texts;

  @override
  Widget build(BuildContext context) {
    final JarTheme t = theme;
    final Color on = Color(t.onHeader);
    final bool outlined = t.header == t.page;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: BoxDecoration(
        color: Color(t.header),
        borderRadius: BorderRadius.circular(14),
        border: outlined ? Border.all(color: Color(t.jarBorder)) : null,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(texts.heading,
                    style: TextStyle(
                        color: on.withValues(alpha: 0.8),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4)),
                const SizedBox(height: 2),
                Text(card.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: on,
                        fontSize: 20,
                        height: 1.2,
                        fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(JarMoney.withSymbol(card.target),
                  style: TextStyle(
                      color: outlined ? Color(t.accent) : on,
                      fontSize: 20,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: on.withValues(alpha: outlined ? 0.06 : 0.16),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(texts.jarsLabel,
                    style: TextStyle(
                        color: on, fontSize: 9, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({
    required this.card,
    required this.theme,
    required this.grid,
    required this.onJarTap,
  });

  final JarCard card;
  final JarTheme theme;
  final JarGrid grid;
  final ValueChanged<int>? onJarTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: _Page._gap,
      runSpacing: _Page._gap,
      children: <Widget>[
        for (int i = 0; i < card.count; i++)
          SizedBox(
            width: grid.cellWidth - 0.05,
            height: grid.cellHeight,
            child: JarTile(
              number: i + 1,
              amount: JarMoney.jar(card, i),
              done: card.done.contains(i),
              theme: theme,
              onTap: onJarTap == null ? null : () => onJarTap!(i),
            ),
          ),
      ],
    );
  }
}

/// One jar: a lid and a rounded body, its number and amount inside; a saved
/// jar is filled and ticked. Sizes follow the cell, so the same tile serves
/// a 25-jar card and a 200-jar one.
class JarTile extends StatelessWidget {
  const JarTile({
    super.key,
    required this.number,
    required this.amount,
    required this.done,
    required this.theme,
    this.onTap,
  });

  final int number;
  final String amount;
  final bool done;
  final JarTheme theme;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final JarTheme t = theme;
    return LayoutBuilder(builder: (BuildContext context, BoxConstraints box) {
      // The jar at its own proportions, centred in the cell.
      final double w = box.maxWidth.clamp(0.0, box.maxHeight / JarLayout.jarAspect);
      final double h = w * JarLayout.jarAspect;
      final Color fg = Color(done ? t.onDone : t.ink);
      final Widget jar = SizedBox(
        width: w,
        height: h,
        child: Column(
          children: <Widget>[
            // The lid.
            Container(
              width: w * 0.62,
              height: h * 0.12,
              decoration: BoxDecoration(
                color: Color(t.jarLid),
                borderRadius: BorderRadius.vertical(
                    top: Radius.circular(w * 0.06)),
              ),
            ),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: w,
                decoration: BoxDecoration(
                  color: Color(done ? t.doneFill : t.jarFill),
                  borderRadius: BorderRadius.circular(w * 0.2),
                  border: Border.all(
                      color: Color(done ? t.doneFill : t.jarBorder),
                      width: (w * 0.03).clamp(0.6, 2.0)),
                ),
                padding: EdgeInsets.symmetric(horizontal: w * 0.06),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    if (done)
                      Icon(Icons.check_rounded,
                          size: h * 0.22, color: fg)
                    else
                      Text('$number',
                          style: TextStyle(
                              color: Color(t.accent),
                              fontSize: h * 0.2,
                              height: 1.05,
                              fontWeight: FontWeight.w900)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(amount,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                              color: fg,
                              fontSize: h * 0.14,
                              fontWeight: FontWeight.w700)),
                    ),
                    if (done)
                      Text('$number',
                          style: TextStyle(
                              color: fg.withValues(alpha: 0.8),
                              fontSize: h * 0.1)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
      final Widget centred = Center(child: jar);
      if (onTap == null) return centred;
      return Semantics(
        button: true,
        checked: done,
        label: '$number · $amount',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: MouseRegion(cursor: SystemMouseCursors.click, child: centred),
        ),
      );
    });
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.card, required this.theme, required this.texts});
  final JarCard card;
  final JarTheme theme;
  final JarCardTexts texts;

  @override
  Widget build(BuildContext context) {
    final JarTheme t = theme;
    final double p = card.progress.clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Text('${texts.saved}: ${JarMoney.withSymbol(card.saved)}',
                style: TextStyle(
                    color: Color(t.ink),
                    fontSize: 10,
                    fontWeight: FontWeight.w700)),
            const Spacer(),
            Text(JarMoney.percent(p),
                textDirection: TextDirection.ltr,
                style: TextStyle(
                    color: Color(t.accent),
                    fontSize: 11,
                    fontWeight: FontWeight.w900)),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: Container(
            height: 9,
            color: Color(t.jarBorder).withValues(alpha: 0.45),
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: p,
              child: Container(color: Color(t.accent)),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text('${texts.remaining}: ${JarMoney.withSymbol(card.remaining)}',
            style: TextStyle(color: Color(t.muted), fontSize: 9)),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.label,
    required this.value,
    required this.ink,
    required this.muted,
  });
  final String label;
  final String value;
  final Color ink;
  final Color muted;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.only(bottom: 3),
        decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: muted.withValues(alpha: 0.5)))),
        child: Text.rich(
          TextSpan(children: <InlineSpan>[
            TextSpan(
                text: '$label: ',
                style: TextStyle(color: muted, fontSize: 9)),
            TextSpan(
                text: value,
                style: TextStyle(
                    color: ink, fontSize: 10, fontWeight: FontWeight.w600)),
          ]),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
}

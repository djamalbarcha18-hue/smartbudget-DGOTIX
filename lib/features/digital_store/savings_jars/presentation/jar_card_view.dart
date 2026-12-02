import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/design_system/brand/brand_assets.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_card.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_layout.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_texts.dart';
import 'package:smartbudget/features/digital_store/savings_jars/domain/jar_themes.dart';
import 'package:smartbudget/features/share/domain/share_qr.dart';

Color _c(int argb) => Color(argb);

/// The printable savings card, drawn on screen as the PDF lays it out: the
/// page is built at its size in points (A4: 595 × 842) with the same bands
/// ([JarPageMetrics]) and scaled to fit, so what the user sees is what
/// prints. Tapping a jar ticks it.
class JarCardView extends StatelessWidget {
  const JarCardView({
    super.key,
    required this.card,
    required this.texts,
    this.onJarTap,
    this.onJarLongPress,
  });

  final JarCard card;
  final JarCardTexts texts;
  final ValueChanged<int>? onJarTap;

  /// Change a jar's amount.
  final ValueChanged<int>? onJarLongPress;

  @override
  Widget build(BuildContext context) {
    final JarPageMetrics m = JarPageMetrics.forCard(
        count: card.count, jarMm: card.jarMm, landscape: card.landscape,
        pen: card.pen);
    final JarTheme t = JarThemes.resolve(card.themeId, card.accent);
    return AspectRatio(
      aspectRatio: m.width / m.height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          boxShadow: const <BoxShadow>[
            BoxShadow(
                color: Color(0x26000000), blurRadius: 22, offset: Offset(0, 8)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: FittedBox(
            child: SizedBox(
              width: m.width,
              height: m.height,
              child: Directionality(
                textDirection:
                    texts.rtl ? TextDirection.rtl : TextDirection.ltr,
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: _c(t.ink)),
                  child: _Page(
                      card: card,
                      theme: t,
                      texts: texts,
                      m: m,
                      onJarTap: onJarTap,
                      onJarLongPress: onJarLongPress),
                ),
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
    required this.m,
    required this.onJarTap,
    required this.onJarLongPress,
  });

  final JarCard card;
  final JarTheme theme;
  final JarCardTexts texts;
  final JarPageMetrics m;
  final ValueChanged<int>? onJarTap;
  final ValueChanged<int>? onJarLongPress;

  @override
  Widget build(BuildContext context) {
    final JarTheme t = theme;
    final double pad = m.pad;
    final double gap = m.gap;
    final JarGrid g = m.grid(card.count);
    final double inset = m.gridInset(g);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[_c(t.page), _c(t.pageAlt)],
        ),
      ),
      child: Stack(
        children: <Widget>[
          if (card.decor && t.decor != JarDecor.none)
            for (final DecorSpot s in DecorSpot.page)
              PositionedDirectional(
                start: s.x * m.width - s.size / 2,
                top: s.y * m.height - s.size / 2,
                child: DecorShape(
                  kind: t.decor,
                  size: s.size,
                  color: s.strong
                      ? _c(t.accent)
                      : _c(JarTheme.mix(t.accent, t.page, 0.45)),
                  coin: _c(t.highlight),
                ),
              ),
          Padding(
            padding: EdgeInsets.all(pad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SizedBox(
                    height: m.headerH,
                    child: _Header(card: card, theme: t, texts: texts, m: m)),
                SizedBox(height: gap),
                Container(
                  height: m.gridH,
                  padding: EdgeInsetsDirectional.only(start: inset),
                  child: Wrap(
                    spacing: m.jarGap,
                    runSpacing: m.jarGap,
                    children: <Widget>[
                      for (int i = 0; i < card.count; i++)
                        SizedBox(
                          width: g.cellWidth - 0.05,
                          height: g.cellHeight,
                          child: JarTile(
                            number: i + 1,
                            amount: JarMoney.jar(card, i),
                            symbol: card.currency.symbol,
                            done: card.done.contains(i),
                            theme: t,
                            decor: card.decor,
                            onTap: onJarTap == null ? null : () => onJarTap!(i),
                            onLongPress: onJarLongPress == null
                                ? null
                                : () => onJarLongPress!(i),
                          ),
                        ),
                    ],
                  ),
                ),
                if (m.trackH > 0) ...<Widget>[
                  SizedBox(height: gap),
                  SizedBox(
                      height: m.trackH,
                      child: _Track(
                          card: card, theme: t, texts: texts, f: m.realSize ? 0.75 : 1)),
                ],
                SizedBox(height: gap),
                SizedBox(
                    height: m.footerH,
                    child: _Footer(
                        card: card, theme: t, texts: texts, f: m.realSize ? 0.75 : 1)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.card,
    required this.theme,
    required this.texts,
    required this.m,
  });
  final JarCard card;
  final JarTheme theme;
  final JarCardTexts texts;
  final JarPageMetrics m;

  @override
  Widget build(BuildContext context) {
    final JarTheme t = theme;
    final double s = m.headerScale;
    final Widget block = Column(
      children: <Widget>[
        SizedBox(
          height: 20 * s,
          child: Row(
            children: <Widget>[
              SvgPicture.asset(
                  t.dark ? BrandAssets.dgotixMono : BrandAssets.dgotixColored,
                  height: 15 * s),
              const Spacer(),
              Text('SmartBudget',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                      color: t.dark ? _c(t.ink) : _c(t.accent),
                      fontWeight: FontWeight.w800,
                      fontSize: 13 * s)),
            ],
          ),
        ),
        SizedBox(height: 8 * s),
        // The title pill.
        Container(
          height: 70 * s,
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 22 * s),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _c(t.header),
            borderRadius: BorderRadius.circular(35 * s),
            boxShadow: <BoxShadow>[
              BoxShadow(
                  color: _c(t.header).withValues(alpha: 0.28),
                  blurRadius: 10,
                  offset: const Offset(0, 4)),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text.rich(
              TextSpan(children: <InlineSpan>[
                for (final TitleRun r in TitleRun.split(texts.title))
                  TextSpan(
                    text: r.text,
                    style: TextStyle(
                      color: r.number ? _c(t.highlight) : _c(t.onHeader),
                      fontSize: (r.number ? 36 : 30) * s,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                    ),
                  ),
              ]),
              maxLines: 1,
            ),
          ),
        ),
        SizedBox(height: 8 * s),
        // The "save …" ribbon.
        Container(
          height: 40 * s,
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 18 * s),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _c(t.ribbon),
            borderRadius: BorderRadius.circular(20 * s),
            border: Border.all(color: _c(t.jarBorder), width: 1.5),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(texts.toSave,
                maxLines: 1,
                style: TextStyle(
                    color: _c(t.onRibbon),
                    fontSize: 18 * s,
                    fontWeight: FontWeight.w900)),
          ),
        ),
        SizedBox(height: 6 * s),
        SizedBox(
          height: 16 * s,
          child: Center(
            child: Text(texts.jarsLabel,
                style: TextStyle(
                    color: _c(t.accent),
                    fontSize: 10.5 * s,
                    fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    );
    // The owl is on every card: the face of DGOTIX.
    return Row(
      children: <Widget>[
        SizedBox(
          width: m.mascotW,
          height: m.headerH,
          child: Image.asset(BrandAssets.owlSaver, fit: BoxFit.contain),
        ),
        const SizedBox(width: 10),
        Expanded(child: block),
      ],
    );
  }
}

class _Track extends StatelessWidget {
  const _Track(
      {required this.card, required this.theme, required this.texts, this.f = 1});
  final JarCard card;
  final JarTheme theme;
  final JarCardTexts texts;

  /// Smaller on a real-size card.
  final double f;

  @override
  Widget build(BuildContext context) {
    final JarTheme t = theme;
    final double p = card.progress.clamp(0.0, 1.0);
    final TextStyle small = TextStyle(color: _c(t.muted), fontSize: 9 * f);
    final TextStyle strong = TextStyle(
        color: _c(t.ink), fontSize: 10 * f, fontWeight: FontWeight.w800);
    return Column(
      children: <Widget>[
        SizedBox(
          height: 24,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(child: _Line(texts.nameLine, card.owner, t)),
              const SizedBox(width: 16),
              Expanded(flex: 2, child: _Line(texts.notesLine, card.note, t)),
            ],
          ),
        ),
        // A pen card has no progress bar: it is filled in on paper.
        if (!card.pen) const SizedBox(height: 6),
        if (!card.pen)
        SizedBox(
          height: 22,
          child: Row(
            children: <Widget>[
              Text('${texts.saved}: ', style: small),
              Text(JarMoney.inLine(card.saved, rtl: texts.rtl), style: strong),
              const SizedBox(width: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: Container(
                    height: 8,
                    color: _c(t.jarBorder).withValues(alpha: 0.5),
                    alignment: AlignmentDirectional.centerStart,
                    child: FractionallySizedBox(
                      widthFactor: p,
                      child: Container(color: _c(t.accent)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(JarMoney.percent(p),
                  textDirection: TextDirection.ltr,
                  style: strong.copyWith(color: _c(t.accent))),
              const SizedBox(width: 10),
              Text('${texts.remaining}: ', style: small),
              Text(JarMoney.inLine(card.remaining, rtl: texts.rtl),
                  style: strong),
            ],
          ),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value, this.t);
  final String label;
  final String value;
  final JarTheme t;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.only(bottom: 3),
        decoration: BoxDecoration(
            border: Border(
                bottom: BorderSide(color: _c(t.muted).withValues(alpha: 0.5)))),
        child: Text.rich(
          TextSpan(children: <InlineSpan>[
            TextSpan(
                text: '$label: ',
                style: TextStyle(color: _c(t.muted), fontSize: 9)),
            TextSpan(
                text: value,
                style: TextStyle(
                    color: _c(t.ink), fontSize: 10, fontWeight: FontWeight.w700)),
          ]),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
}

class _Footer extends StatelessWidget {
  const _Footer(
      {required this.card, required this.theme, required this.texts, this.f = 1});
  final JarCard card;
  final JarTheme theme;
  final JarCardTexts texts;

  /// Smaller on a real-size card.
  final double f;

  @override
  Widget build(BuildContext context) {
    final JarTheme t = theme;
    return Row(
      children: <Widget>[
        SvgPicture.asset(
            t.dark ? BrandAssets.dgotixMono : BrandAssets.dgotixColored,
            height: 20 * f),
        SizedBox(width: 12 * f),
        Expanded(
          child: Center(
            child: Container(
              height: 34,
              padding: EdgeInsets.symmetric(horizontal: 18 * f),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _c(t.header),
                borderRadius: BorderRadius.circular(17),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(texts.footer,
                    maxLines: 1,
                    style: TextStyle(
                        color: _c(t.onHeader),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ),
        SizedBox(width: 12 * f),
        if (card.promo) ...<Widget>[
          SvgPicture.string(ShareQr.svg(AppConfig.appShareUrl),
              width: 46, height: 46),
          SizedBox(width: 6 * f),
          SizedBox(
            width: 96 * f * f,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(texts.promo,
                    maxLines: 2,
                    style: TextStyle(
                        color: _c(t.ink),
                        fontSize: 8.5,
                        height: 1.2,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('dgotix.com',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                        color: _c(t.accent),
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ] else
          SizedBox(
            width: 120 * f,
            child: Text(texts.tagline,
                maxLines: 2,
                textAlign: TextAlign.end,
                style: TextStyle(
                    color: _c(t.accent),
                    fontSize: 10,
                    fontWeight: FontWeight.w800)),
          ),
      ],
    );
  }
}

/// One glass jar: a lid with its number, a glass body with a shine, the
/// amount and the currency, and a little heart (or a tick once saved).
/// Sized from its cell, so the same tile serves 25 jars and 200.
class JarTile extends StatelessWidget {
  const JarTile({
    super.key,
    required this.number,
    required this.amount,
    required this.symbol,
    required this.done,
    required this.theme,
    this.decor = true,
    this.onTap,
    this.onLongPress,
  });

  final int number;
  final String amount;
  final String symbol;
  final bool done;
  final JarTheme theme;
  final bool decor;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final JarTheme t = theme;
    return LayoutBuilder(builder: (BuildContext context, BoxConstraints box) {
      final double w =
          box.maxWidth.clamp(0.0, box.maxHeight / JarLayout.jarAspect);
      final double h = w * JarLayout.jarAspect;
      final Color fill = _c(done ? t.doneFill : t.jarFill);
      final Color fg = _c(done ? t.onDone : t.ink);
      final Color shine = done
          ? Colors.white.withValues(alpha: 0.35)
          : _c(JarTheme.mix(t.jarBorder, t.jarFill, 0.45));
      final Widget jar = SizedBox(
        width: w,
        height: h,
        child: Stack(
          children: <Widget>[
            // Body.
            Positioned(
              left: 0,
              right: 0,
              top: 0.17 * h,
              bottom: 0,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(0.2 * w),
                  border: Border.all(
                      color: _c(done ? t.doneFill : t.jarBorder),
                      width: (0.025 * w).clamp(0.6, 2.0)),
                ),
              ),
            ),
            // Shine on the glass.
            PositionedDirectional(
              start: 0.09 * w,
              top: 0.34 * h,
              width: 0.07 * w,
              height: 0.4 * h,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: shine,
                  borderRadius: BorderRadius.circular(w),
                ),
              ),
            ),
            // Lid and number.
            Positioned(
              left: 0.08 * w,
              right: 0.08 * w,
              top: 0,
              height: 0.22 * h,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _c(t.jarLid),
                  borderRadius: BorderRadius.circular(0.08 * w),
                ),
                child: Text('$number',
                    style: TextStyle(
                        color: _c(t.onLid),
                        fontSize: 0.16 * h,
                        height: 1,
                        fontWeight: FontWeight.w900)),
              ),
            ),
            // Amount.
            Positioned(
              left: 0.1 * w,
              right: 0.1 * w,
              top: 0.3 * h,
              height: 0.32 * h,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(amount,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                        color: fg,
                        fontSize: 0.21 * h,
                        fontWeight: FontWeight.w900)),
              ),
            ),
            // Currency.
            Positioned(
              left: 0.1 * w,
              right: 0.1 * w,
              top: 0.6 * h,
              height: 0.18 * h,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(symbol,
                    style: TextStyle(
                        color: done ? fg : _c(t.muted),
                        fontSize: 0.12 * h,
                        fontWeight: FontWeight.w700)),
              ),
            ),
            // A heart, or a tick once saved.
            Positioned(
              left: 0,
              right: 0,
              top: 0.79 * h,
              height: 0.15 * h,
              child: Center(
                child: done
                    ? Icon(Icons.check_rounded, size: 0.15 * h, color: fg)
                    : (decor && t.decor != JarDecor.none)
                        ? DecorShape(
                            kind: t.decor,
                            size: 0.1 * h,
                            color: _c(t.accent),
                            coin: _c(t.highlight))
                        : const SizedBox.shrink(),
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
        label: '$number · $amount $symbol',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          onLongPress: onLongPress,
          child: MouseRegion(cursor: SystemMouseCursors.click, child: centred),
        ),
      );
    });
  }
}

/// A heart, a sparkle or a coin ([JarShapes]).
class DecorShape extends StatelessWidget {
  const DecorShape({
    super.key,
    required this.kind,
    required this.size,
    required this.color,
    required this.coin,
  });

  final JarDecor kind;
  final double size;
  final Color color;
  final Color coin;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _DecorPainter(kind, color, coin)),
      );
}

class _DecorPainter extends CustomPainter {
  _DecorPainter(this.kind, this.color, this.coin);
  final JarDecor kind;
  final Color color;
  final Color coin;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width;
    final Paint fill = Paint()..color = color;
    switch (kind) {
      case JarDecor.hearts:
        final Path p = Path()
          ..moveTo(JarShapes.heartStart[0] * s, JarShapes.heartStart[1] * s);
        for (final List<double> c in JarShapes.heartCurves) {
          p.cubicTo(c[0] * s, c[1] * s, c[2] * s, c[3] * s, c[4] * s, c[5] * s);
        }
        canvas.drawPath(p..close(), fill);
      case JarDecor.sparkles:
        final Path p = Path();
        for (int i = 0; i < JarShapes.sparkle.length; i++) {
          final List<double> pt = JarShapes.sparkle[i];
          if (i == 0) {
            p.moveTo(pt[0] * s, pt[1] * s);
          } else {
            p.lineTo(pt[0] * s, pt[1] * s);
          }
        }
        canvas.drawPath(p..close(), fill);
      case JarDecor.coins:
        final Offset c = Offset(s / 2, s / 2);
        canvas.drawCircle(c, s / 2, Paint()..color = coin);
        canvas.drawCircle(
            c,
            s * 0.36,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.08);
      case JarDecor.none:
        break;
    }
  }

  @override
  bool shouldRepaint(_DecorPainter old) =>
      old.kind != kind || old.color != color || old.coin != coin;
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;

import 'package:smartbudget/design_system/components/money_privacy.dart';
import 'package:smartbudget/design_system/motion/ds_motion.dart';
import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/core/text/ltr.dart';
import 'package:smartbudget/features/transactions/domain/finance_calculator.dart';

/// One drawable bar: its rectangle, signed value, month index and series
/// (0 = income, 1 = expense).
class _BarHit {
  const _BarHit(this.rect, this.minor, this.month, this.series);
  final Rect rect;
  final int minor;
  final int month;
  final int series;
}

/// Full chart geometry, computed once and shared by the painter (to draw) and
/// the widget (to find the month under a finger) so both agree exactly.
class _BarsLayout {
  const _BarsLayout({
    required this.bars,
    required this.net,
    required this.zeroY,
    required this.chartH,
    required this.groupW,
    required this.count,
    required this.left,
    required this.gridValues,
    required this.valueToY,
  });
  final List<_BarHit> bars;

  /// The net (savings) point of each month drawn, in order.
  final List<Offset> net;
  final double zeroY;
  final double chartH;
  final double groupW;
  final int count;

  /// Start of the plot area (after the value-axis labels).
  final double left;

  /// Gridline values (minor units), from the lowest to the highest.
  final List<int> gridValues;
  final double Function(int minor) valueToY;

  /// The month whose column holds [x] (null outside the plot).
  int? monthAt(double x) {
    if (count == 0 || groupW <= 0 || x < left) return null;
    final int i = ((x - left) / groupW).floor();
    return i >= 0 && i < count ? i : null;
  }
}

/// A "nice" step (1, 2, 2.5 or 5 × 10^k) so gridlines land on round numbers.
int chartNiceStep(int roughMinor) {
  if (roughMinor <= 0) return 1;
  int mag = 1;
  while (mag * 10 <= roughMinor) {
    mag *= 10;
  }
  for (final double m in <double>[1, 2, 2.5, 5, 10]) {
    final int step = (mag * m).round();
    if (step >= roughMinor) return step;
  }
  return mag * 10;
}

/// A round value-axis label in Latin digits ("350K", "1.2M"), the user's
/// decimal mark; 0 spelled out (`-0` survives on the web).
String chartAxisLabel(int minor, String currency) => minor == 0
    ? '0'
    : MoneyFormatter.style
        .apply(NumberFormat.compact(locale: 'en')
            .format(Money(minor, currency).asDouble));

_BarsLayout _layout(Size size, List<MonthPoint> points, int lastIndex,
    {double axisW = 0}) {
  const double labelBand = 22;
  final double chartH = size.height - labelBand;
  final int count = points.length;
  final double plotW = size.width - axisW;
  final double groupW = count == 0 ? 0 : plotW / count;

  int maxPos = 0;
  int negAbs = 0;
  for (int i = 0; i <= lastIndex && i < count; i++) {
    final MonthPoint p = points[i];
    for (final int v in <int>[
      p.income.minorUnits,
      p.expense.minorUnits,
      p.net.minorUnits,
    ]) {
      if (v > maxPos) maxPos = v;
      if (v < 0 && -v > negAbs) negAbs = -v;
    }
  }
  if (maxPos + negAbs <= 0) {
    return _BarsLayout(
        bars: const <_BarHit>[],
        net: const <Offset>[],
        zeroY: chartH,
        chartH: chartH,
        groupW: groupW,
        count: count,
        left: axisW,
        gridValues: const <int>[],
        valueToY: (_) => chartH);
  }

  // Round the scale out to whole gridline steps (4 bands above zero).
  final int step = chartNiceStep(((maxPos > 0 ? maxPos : negAbs) / 4).ceil());
  final int top = maxPos <= 0 ? 0 : step * (maxPos / step).ceil();
  final int bottom = negAbs <= 0 ? 0 : step * (negAbs / step).ceil();
  final int range = top + bottom;
  const double topPad = 6;
  final double usableH = chartH - topPad;
  double y(int minor) => topPad + ((top - minor) / range) * usableH;
  final double zeroY = y(0);

  // Two bars a month (income, expenses), wide enough to read and to touch;
  // the net rides above them as a line of points.
  final double barW = (groupW * 0.3).clamp(4.0, 18.0);
  const double innerGap = 2;
  final double totalBarsW = 2 * barW + innerGap;

  final List<_BarHit> bars = <_BarHit>[];
  final List<Offset> net = <Offset>[];
  for (int i = 0; i < count; i++) {
    final MonthPoint p = points[i];
    final double groupStart = axisW + groupW * i + (groupW - totalBarsW) / 2;
    final List<int> vals = <int>[p.income.minorUnits, p.expense.minorUnits];
    for (int s = 0; s < 2; s++) {
      final int minor = vals[s];
      final double left = groupStart + s * (barW + innerGap);
      final double end = y(minor);
      final Rect rect = minor >= 0
          ? Rect.fromLTRB(left, end, left + barW, zeroY)
          : Rect.fromLTRB(left, zeroY, left + barW, end);
      bars.add(_BarHit(rect, minor, i, s));
    }
    if (i <= lastIndex) {
      net.add(Offset(axisW + groupW * i + groupW / 2, y(p.net.minorUnits)));
    }
  }
  return _BarsLayout(
      bars: bars,
      net: net,
      zeroY: zeroY,
      chartH: chartH,
      groupW: groupW,
      count: count,
      left: axisW,
      gridValues: <int>[
        for (int v = -bottom; v <= top; v += step) v,
      ],
      valueToY: y);
}

/// Income and expense bars per month for a 12-month [MonthPoint] series,
/// with the net (savings) as a line of points over them. Touching anywhere
/// in a month's column (or sliding along) shows that month's three figures;
/// touching it again hides them. A zero baseline takes loss months; the
/// month still running is drawn lighter and marked "to date", and the
/// months still to come carry no net point.
class MonthlyBarsChart extends StatefulWidget {
  const MonthlyBarsChart({
    super.key,
    required this.points,
    required this.income,
    required this.expense,
    required this.net,
    required this.axis,
    required this.grid,
    this.height = 240,
    this.monthLabels,
    this.monthNames,
    this.seriesLabels,
    this.partialIndex,
    this.lastIndex,
    this.toDateLabel,
    this.masked = false,
    this.loss,
  });

  final List<MonthPoint> points;
  final Color income;
  final Color expense;
  final Color net;
  final Color axis;
  final Color grid;
  final double height;

  /// Short axis labels for each point (e.g. month names); 1..12 by default.
  final List<String>? monthLabels;

  /// Full month names, for the figures shown on touch.
  final List<String>? monthNames;

  /// Names of income, expenses and net, in that order.
  final List<String>? seriesLabels;

  /// The month still running (drawn lighter, "to date").
  final int? partialIndex;

  /// The last month with figures that count (later ones are still to come);
  /// the whole series by default.
  final int? lastIndex;
  final String? toDateLabel;

  /// Amounts hidden (the privacy eye).
  final bool masked;

  /// The net's colour when it is below zero.
  final Color? loss;

  @override
  State<MonthlyBarsChart> createState() => _MonthlyBarsChartState();
}

class _MonthlyBarsChartState extends State<MonthlyBarsChart>
    with SingleTickerProviderStateMixin, DsFirstSight {
  /// The bars rise from the baseline, month after month, when the chart
  /// first shows and when its figures change; a touch doesn't replay it.
  late final AnimationController _rise = AnimationController(
      vsync: this, duration: DsMotion.chart);
  bool _started = false;

  static String _figures(List<MonthPoint> p) => p
      .map((MonthPoint m) =>
          '${m.income.minorUnits}/${m.expense.minorUnits}/${m.net.minorUnits}')
      .join(',');

  void _replay() {
    if (DsMotion.reduced(context)) {
      _rise.value = 1;
    } else {
      _rise.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      // Drawn when it comes into view (further down a page, on scroll).
      whenFirstSeen(_replay);
    }
  }

  @override
  void didUpdateWidget(MonthlyBarsChart old) {
    super.didUpdateWidget(old);
    if (firstSeen && _figures(old.points) != _figures(widget.points)) {
      _replay();
    }
  }

  @override
  void dispose() {
    _rise.dispose();
    super.dispose();
  }

  int? _tapped;
  int? _hover;
  int? get _active => _hover ?? _tapped;

  String get _currency =>
      widget.points.isEmpty ? 'USD' : widget.points.first.income.currencyCode;

  int get _last => (widget.lastIndex ?? widget.points.length - 1)
      .clamp(-1, widget.points.length - 1);

  /// Room for the value-axis labels.
  static const double _axisWidth = 44;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final Size size = Size(constraints.maxWidth, widget.height);
          final _BarsLayout layout =
              _layout(size, widget.points, _last, axisW: _axisWidth);
          final int? active = _active;

          void pick(double x, {bool toggle = false}) {
            final int? m = layout.monthAt(x);
            if (m == null || m > _last) return;
            setState(() => _tapped = toggle && _tapped == m ? null : m);
          }

          return MouseRegion(
            onHover: (PointerHoverEvent e) {
              int? m = layout.monthAt(e.localPosition.dx);
              if (m != null && m > _last) m = null;
              if (m != _hover) setState(() => _hover = m);
            },
            onExit: (_) {
              if (_hover != null) setState(() => _hover = null);
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (TapDownDetails d) =>
                  pick(d.localPosition.dx, toggle: true),
              // Sliding along the months moves the figures with the finger.
              onHorizontalDragStart: (DragStartDetails d) =>
                  pick(d.localPosition.dx),
              onHorizontalDragUpdate: (DragUpdateDetails d) =>
                  pick(d.localPosition.dx),
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  // Its own layer: while the bars rise only the chart
                  // repaints, not the card around it.
                  RepaintBoundary(
                    child: CustomPaint(
                      size: size,
                      painter: _BarsPainter(
                        risen: _rise,
                        layout: layout,
                        income: widget.income,
                        expense: widget.expense,
                        net: widget.net,
                        loss: widget.loss ?? widget.expense,
                        axis: widget.axis,
                        grid: widget.grid,
                        selected: active,
                        partial: widget.partialIndex,
                        points: widget.points,
                        currency: _currency,
                        monthLabels: widget.monthLabels,
                        // The app font, so axis text renders like all other
                        // text (a bare TextStyle falls back to a font the web
                        // build may not have loaded).
                        labelStyle: Theme.of(context).textTheme.labelSmall ??
                            const TextStyle(),
                      ),
                    ),
                  ),
                  if (active != null && active < widget.points.length)
                    _MonthTooltip(
                      point: widget.points[active],
                      title: _title(active),
                      labels: widget.seriesLabels,
                      income: widget.income,
                      expense: widget.expense,
                      net: widget.net,
                      loss: widget.loss ?? widget.expense,
                      masked: widget.masked,
                      centerX: layout.left +
                          layout.groupW * active +
                          layout.groupW / 2,
                      chartWidth: size.width,
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  String _title(int i) {
    final List<String>? names = widget.monthNames;
    final String name =
        names != null && i < names.length ? names[i] : '${i + 1}';
    return i == widget.partialIndex && widget.toDateLabel != null
        ? '$name · ${widget.toDateLabel}'
        : name;
  }
}

/// The month touched: its name and its three figures, kept inside the chart.
class _MonthTooltip extends StatelessWidget {
  const _MonthTooltip({
    required this.point,
    required this.title,
    required this.labels,
    required this.income,
    required this.expense,
    required this.net,
    required this.loss,
    required this.masked,
    required this.centerX,
    required this.chartWidth,
  });
  final MonthPoint point;
  final String title;
  final List<String>? labels;
  final Color income;
  final Color expense;
  final Color net;
  final Color loss;
  final bool masked;
  final double centerX;
  final double chartWidth;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle base = theme.textTheme.labelSmall ?? const TextStyle();
    const double w = 172;
    final double left =
        (centerX - w / 2).clamp(0.0, (chartWidth - w).clamp(0.0, chartWidth));
    String money(Money m) =>
        ltr(masked ? MoneyPrivacy.mask : MoneyFormatter.compact(m));
    Widget row(String? label, Money m, Color color, {bool strong = false}) =>
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Row(
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(label ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: base.copyWith(
                        color: theme.colorScheme.onSurfaceVariant)),
              ),
              Text(money(m),
                  style: base.copyWith(
                      color: strong ? color : theme.colorScheme.onSurface,
                      fontWeight: strong ? FontWeight.w800 : FontWeight.w700)),
            ],
          ),
        );
    final bool down = point.net.minorUnits < 0;
    return Positioned(
      left: left,
      top: 0,
      child: IgnorePointer(
        child: Container(
          width: w,
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: (down ? loss : net).withValues(alpha: 0.5)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14), blurRadius: 10),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: base.copyWith(fontWeight: FontWeight.w800)),
              row(labels?[0], point.income, income),
              row(labels?[1], point.expense, expense),
              row(labels?[2], point.net, down ? loss : net, strong: true),
            ],
          ),
        ),
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({
    required this.risen,
    required this.layout,
    required this.income,
    required this.expense,
    required this.net,
    required this.loss,
    required this.axis,
    required this.grid,
    required this.currency,
    required this.labelStyle,
    required this.points,
    this.monthLabels,
    this.selected,
    this.partial,
  }) : super(repaint: risen);

  /// How far the bars have risen (0..1); each month starts a little after
  /// the one before.
  final Animation<double> risen;

  final _BarsLayout layout;
  final Color income;
  final Color expense;
  final Color net;
  final Color loss;
  final Color axis;
  final Color grid;
  final String currency;
  final TextStyle labelStyle;
  final List<MonthPoint> points;
  final List<String>? monthLabels;
  final int? selected;
  final int? partial;

  Color _color(int s) => s == 0 ? income : expense;

  void _text(Canvas canvas, String text, Offset at, TextAlign align,
      {double size = 10.5, Color? color, FontWeight? weight}) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
          text: text,
          style: labelStyle.copyWith(
              color: color ?? axis,
              fontSize: size,
              fontWeight: weight ?? FontWeight.w600)),
      textDirection: TextDirection.ltr,
    )..layout();
    final double dx = switch (align) {
      TextAlign.right => at.dx - tp.width,
      TextAlign.center => at.dx - tp.width / 2,
      _ => at.dx,
    };
    tp.paint(canvas, Offset(dx, at.dy - tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (layout.count == 0) return;

    // Gridlines with round value labels (Latin digits, compact).
    final Paint gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (final int v in layout.gridValues) {
      final double y = layout.valueToY(v);
      canvas.drawLine(Offset(layout.left, y), Offset(size.width, y),
          v == 0 ? (Paint()..color = axis.withValues(alpha: 0.45)) : gridPaint);
      _text(canvas, chartAxisLabel(v, currency), Offset(layout.left - 8, y),
          TextAlign.right);
    }

    // The month still running: a quiet column behind it.
    final int? run = partial;
    if (run != null && run < layout.count) {
      final double x = layout.left + layout.groupW * run;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x + 2, 0, layout.groupW - 4, layout.chartH),
            const Radius.circular(8)),
        Paint()..color = axis.withValues(alpha: 0.05),
      );
    }

    // Soft column highlight behind the month touched.
    if (selected != null) {
      final double x = layout.left + layout.groupW * selected!;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x + 2, 0, layout.groupW - 4, layout.chartH),
            const Radius.circular(8)),
        Paint()..color = axis.withValues(alpha: 0.10),
      );
    }

    const Radius r = Radius.circular(4);
    // Month i starts at i * lag of the run and rises for [rise] of it.
    final double lag = layout.count <= 1 ? 0 : 0.45 / (layout.count - 1);
    const double rise = 0.55;
    double grown(int month) => Curves.easeOutCubic.transform(
        ((risen.value - month * lag) / rise).clamp(0.0, 1.0));
    for (final _BarHit b in layout.bars) {
      if (b.minor == 0) continue;
      final double t = grown(b.month);
      if (t <= 0) continue;
      final Rect rect = b.minor > 0
          ? Rect.fromLTRB(b.rect.left, b.rect.bottom - b.rect.height * t,
              b.rect.right, b.rect.bottom)
          : Rect.fromLTRB(b.rect.left, b.rect.top, b.rect.right,
              b.rect.top + b.rect.height * t);
      final bool dim = selected != null && selected != b.month;
      // The month still running is lighter: its figures are not final.
      final double a = (dim ? 0.45 : 1.0) * (b.month == partial ? 0.6 : 1.0);
      final Color col = _color(b.series).withValues(alpha: a);
      // Vertical gradient: full color at the value end, fading to the base.
      final Paint paint = Paint()
        ..shader = LinearGradient(
          begin: b.minor > 0 ? Alignment.topCenter : Alignment.bottomCenter,
          end: b.minor > 0 ? Alignment.bottomCenter : Alignment.topCenter,
          colors: <Color>[col, col.withValues(alpha: col.a * 0.35)],
        ).createShader(rect);
      final RRect rr = b.minor > 0
          ? RRect.fromRectAndCorners(rect, topLeft: r, topRight: r)
          : RRect.fromRectAndCorners(rect, bottomLeft: r, bottomRight: r);
      canvas.drawRRect(rr, paint);
    }

    // The net: a thin line through one point a month, red below zero. It
    // rises with the bars.
    if (layout.net.isNotEmpty) {
      Offset at(int i) {
        final Offset p = layout.net[i];
        final double t = grown(i);
        return Offset(p.dx, layout.zeroY + (p.dy - layout.zeroY) * t);
      }

      final Paint line = Paint()
        ..color = net.withValues(alpha: 0.85)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round;
      final Path path = Path()..moveTo(at(0).dx, at(0).dy);
      for (int i = 1; i < layout.net.length; i++) {
        path.lineTo(at(i).dx, at(i).dy);
      }
      canvas.drawPath(path, line);
      for (int i = 0; i < layout.net.length; i++) {
        final bool below = i < points.length && points[i].net.minorUnits < 0;
        final Color dot = below ? loss : net;
        final bool on = selected == i;
        final Offset p = at(i);
        canvas.drawCircle(p, on ? 6 : 4.5,
            Paint()..color = Colors.white.withValues(alpha: 0.9));
        canvas.drawCircle(p, on ? 4.5 : 3.2, Paint()..color = dot);
        if (i == partial) {
          // An open point: the month is not over.
          canvas.drawCircle(p, 2, Paint()..color = Colors.white);
        }
      }
    }

    // Month labels centred under each group: the names when they fit, every
    // other name when they don't, numbers on the narrowest screens.
    final List<String>? names = monthLabels;
    int every = 0; // 0 = numbers
    if (names != null) {
      double widest = 0;
      for (final String name in names) {
        final TextPainter probe = TextPainter(
          text: TextSpan(text: name, style: labelStyle.copyWith(fontSize: 10.5)),
          textDirection: TextDirection.ltr,
        )..layout();
        if (probe.width > widest) widest = probe.width;
      }
      if (widest <= layout.groupW - 4) {
        every = 1;
      } else if (widest <= 2 * layout.groupW - 6) {
        every = 2;
      }
    }
    for (int i = 0; i < layout.count; i++) {
      final String label;
      if (every == 0) {
        label = '${i + 1}';
      } else if (i % every == 0 && i < names!.length) {
        label = names[i];
      } else {
        continue;
      }
      _text(
        canvas,
        label,
        Offset(layout.left + layout.groupW * i + layout.groupW / 2,
            layout.chartH + 12),
        TextAlign.center,
        size: 10.5,
        weight: i == selected ? FontWeight.w800 : null,
        color: i == selected ? net : null,
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.layout != layout ||
      old.income != income ||
      old.expense != expense ||
      old.net != net ||
      old.loss != loss ||
      old.axis != axis ||
      old.grid != grid ||
      old.monthLabels != monthLabels ||
      old.labelStyle != labelStyle ||
      old.selected != selected ||
      old.partial != partial ||
      old.risen != risen;
}

import 'package:flutter/widgets.dart';

import 'package:smartbudget/core/money/money.dart';
import 'package:smartbudget/core/money/money_formatter.dart';
import 'package:smartbudget/design_system/motion/ds_motion.dart';

/// What a counting figure counts to, and how a figure on the way is
/// written. Display only: it never feeds a calculation.
@immutable
class DsCount {
  const DsCount({
    required this.target,
    required this.format,
    this.group,
  });

  /// A money amount: counts in minor units (cents) and writes each step with
  /// the same [MoneyFormatter] as the final figure, so the symbol, the
  /// separators and the decimals never change on the way.
  factory DsCount.money(Money m) => DsCount(
        target: m.minorUnits.toDouble(),
        format: (double v) =>
            MoneyFormatter.format(Money(v.round(), m.currencyCode)),
        group: m.currencyCode,
      );

  /// A ratio shown as a percentage (0.125 → 12.5%).
  factory DsCount.percent(double ratio) => DsCount(
        target: ratio,
        format: (double v) => MoneyFormatter.percent(v),
        group: 'percent',
      );

  final double target;
  final String Function(double value) format;

  /// Figures of different kinds (another currency): no counting between
  /// them; the new figure is simply shown.
  final Object? group;
}

/// A figure that counts from where it was to where it is now (from zero
/// the first time it is on screen), then settles on [text] exactly.
///
/// Financial accuracy: the last frame is always [text] — the very string
/// the screen would show without animation — never a value worked out on
/// the way. Screen readers get [text] all along. The underlying data is
/// never touched or delayed: a new value restarts the count at once from
/// the figure on screen.
///
/// It counts only when the value really changes (a rebuild with the same
/// value does nothing), only while on screen, and not at all with
/// "reduce motion" on.
class DsCountingText extends StatefulWidget {
  const DsCountingText({
    super.key,
    required this.text,
    required this.count,
    this.style,
    this.maxLines = 1,
    this.duration = DsMotion.count,
  });

  /// The final figure, as it should read.
  final String text;
  final DsCount count;
  final TextStyle? style;
  final int maxLines;
  final Duration duration;

  @override
  State<DsCountingText> createState() => _DsCountingTextState();
}

class _DsCountingTextState extends State<DsCountingText>
    with SingleTickerProviderStateMixin, DsFirstSight<DsCountingText> {
  late final AnimationController _run =
      AnimationController(vsync: this, duration: widget.duration);
  double _from = 0;
  late double _to = widget.count.target;

  @override
  void initState() {
    super.initState();
    // Nothing to count up to: the figure is simply there.
    if (_to == 0) {
      _run.value = 1;
    } else {
      whenFirstSeen(_start);
    }
  }

  void _start() {
    if (!mounted) return;
    if (DsMotion.reduced(context)) {
      _run.value = 1;
    } else {
      _run.forward(from: 0);
    }
  }

  double get _shown =>
      _from + (_to - _from) * DsMotion.ease.transform(_run.value);

  @override
  void didUpdateWidget(DsCountingText old) {
    super.didUpdateWidget(old);
    if (widget.duration != old.duration) _run.duration = widget.duration;
    final double target = widget.count.target;
    if (widget.count.group != old.count.group) {
      // Another currency: nothing in between makes sense.
      _from = target;
      _to = target;
      _run.value = 1;
      return;
    }
    if (target == _to) return; // same figure: no restart
    if (!firstSeen) {
      _to = target; // counts from zero once it is seen
      return;
    }
    _from = _shown;
    _to = target;
    _start();
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  Text _text(String s) => Text(
        s,
        maxLines: widget.maxLines,
        softWrap: false,
        semanticsLabel: widget.text,
        style: widget.style,
      );

  @override
  Widget build(BuildContext context) {
    if (DsMotion.reduced(context)) return _text(widget.text);
    // Only the figure repaints while it counts, not the card around it.
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _run,
        builder: (BuildContext context, _) => _text(
          _run.isCompleted ? widget.text : widget.count.format(_shown),
        ),
      ),
    );
  }
}

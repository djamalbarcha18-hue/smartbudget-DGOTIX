import 'dart:async';

import 'package:flutter/material.dart';

import 'package:smartbudget/design_system/motion/ds_motion.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';

enum _Phase { idle, preparing, progress, finishing, done, error }

/// The animated "Export PDF" pill.
///
/// Tap → a small PDF sheet drops into the pill and the file name shows →
/// the pill fills with a percentage above it → it turns green with a
/// spinner → a check with [doneLabel] → back to rest.
///
/// [onExport] does the actual work. It may call `reportProgress(0..1)` to
/// push the fill forward; between marks the fill creeps on its own towards
/// 90 % until the work finishes. Throwing from it shows the error state (the caller tells the
/// user why).
class PdfExportPill extends StatefulWidget {
  const PdfExportPill({
    super.key,
    required this.label,
    required this.doneLabel,
    required this.fileName,
    required this.onExport,
    this.locked = false,
    this.onLockedTap,
    this.onBeforeStart,
    this.fullWidth = false,
  });

  /// Spans the width it is given in every phase (no width morph).
  final bool fullWidth;

  final String label;
  final String doneLabel;
  final String fileName;
  /// Builds the file. Returns the step that hands it to the user (the
  /// print / save sheet), which runs only after the green "done" state has
  /// been seen — otherwise the system sheet covers the animation at once.
  ///
  /// `reportStatus` replaces the file name in the pill with a line saying
  /// what is being waited on (the AI writing its reading, say); null puts
  /// the file name back.
  final Future<Future<void> Function()?> Function(
      ValueChanged<double> reportProgress,
      ValueChanged<String?> reportStatus) onExport;

  /// Shows a lock and calls [onLockedTap] instead of exporting.
  final bool locked;
  final VoidCallback? onLockedTap;

  /// Runs before the animation starts (e.g. a consent dialog). Returning
  /// false cancels the export.
  final Future<bool> Function()? onBeforeStart;

  @override
  State<PdfExportPill> createState() => _PdfExportPillState();
}

class _PdfExportPillState extends State<PdfExportPill> {
  _Phase _phase = _Phase.idle;
  double _progress = 0;

  /// What the pill says while working instead of the file name; null shows
  /// the file name.
  String? _status;
  bool _pressed = false;
  Timer? _creep;

  bool get _working =>
      _phase == _Phase.preparing || _phase == _Phase.progress;

  bool get _reduced => DsMotion.reduced(context);

  Future<void> _wait(int ms) =>
      Future<void>.delayed(Duration(milliseconds: _reduced ? ms ~/ 4 : ms));

  void _set(VoidCallback fn) {
    if (mounted) setState(fn);
  }

  Future<void> _tap() async {
    if (_phase != _Phase.idle) return;
    if (widget.locked) {
      widget.onLockedTap?.call();
      return;
    }
    if (widget.onBeforeStart != null) {
      final bool go = await widget.onBeforeStart!();
      if (!go || !mounted) return;
    }

    _set(() {
      _phase = _Phase.preparing;
      _progress = 0;
    });
    await _wait(450); // the sheet drops in
    _set(() => _phase = _Phase.progress);

    // The fill creeps on its own between real marks. While a slow step is
    // announced (the AI writing), it creeps much slower and stops short, so
    // it keeps moving for the whole wait instead of parking at 90 %.
    _creep = Timer.periodic(const Duration(milliseconds: 120), (_) {
      final bool slow = _status != null;
      final double cap = slow ? 0.85 : 0.9;
      if (_progress >= cap) return;
      _set(() => _progress += (cap - _progress) * (slow ? 0.012 : 0.07));
    });

    _status = null;
    final Stopwatch shown = Stopwatch()..start();
    Future<void> Function()? deliver;
    try {
      deliver = await widget.onExport((double p) {
        // Never backwards: a real mark below the creep is simply passed.
        // The last stretch to 100 % is drawn by the sweep below.
        final double v = p.clamp(0.0, 0.95);
        if (v > _progress) _set(() => _progress = v);
      }, (String? status) => _set(() => _status = status));
    } catch (_) {
      _creep?.cancel();
      _set(() {
        _phase = _Phase.error;
        _status = null;
      });
      await _wait(1600);
      _set(() {
        _phase = _Phase.idle;
        _progress = 0;
      });
      return;
    }

    _set(() => _status = null);
    // A fast export still shows its progress long enough to be read.
    final int left = 900 - shown.elapsedMilliseconds;
    if (left > 0) await _wait(left);
    _creep?.cancel();

    // The fill sweeps to the end and the percentage counts up to 100 %.
    final double from = _progress;
    for (int i = 1; i <= 8; i++) {
      _set(() => _progress = from + (1 - from) * i / 8);
      await _wait(70);
    }
    await _wait(350);

    _set(() => _phase = _Phase.finishing); // green + spinner
    await _wait(600);
    _set(() => _phase = _Phase.done); // check + "PDF ready"
    await _wait(900);

    // Only now the system sheet opens over the app.
    if (deliver != null) {
      try {
        await deliver();
      } catch (_) {
        // The caller reports its own failure.
      }
    }
    await _wait(600);
    _set(() {
      _phase = _Phase.idle;
      _progress = 0;
    });
  }

  @override
  void dispose() {
    _creep?.cancel();
    super.dispose();
  }

  /// The width the parent offers, for [PdfExportPill.fullWidth].
  double? _span;

  double get _width {
    if (widget.fullWidth && _span != null) return _span!;
    switch (_phase) {
      case _Phase.idle:
        return 190;
      case _Phase.preparing:
      case _Phase.progress:
      case _Phase.finishing:
        return 230;
      case _Phase.done:
      case _Phase.error:
        return 170;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.fullWidth) return _pill(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        _span = box.maxWidth.isFinite ? box.maxWidth : null;
        return _pill(context);
      },
    );
  }

  Widget _pill(BuildContext context) {
    final DsColors c = context.dsColors;
    final Color accent = c.income;
    final Duration morph = DsMotion.of(context, const Duration(milliseconds: 450));

    final Color bg = switch (_phase) {
      _Phase.finishing || _Phase.done => accent,
      _Phase.error => c.expense,
      _ => c.surfaceMuted,
    };

    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) {
          setState(() => _pressed = false);
          _tap();
        },
        child: AnimatedScale(
          scale: _pressed && _phase == _Phase.idle ? 0.96 : 1,
          duration: const Duration(milliseconds: 120),
          child: Padding(
            // Room for the percentage above the pill.
            padding: const EdgeInsets.only(top: 18),
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                AnimatedContainer(
                  duration: morph,
                  curve: Curves.easeOutCubic,
                  width: _width,
                  height: 46,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(
                      color: _working
                          ? accent.withValues(alpha: 0.45)
                          : c.border,
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: c.shadow,
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(23),
                    child: Stack(
                      children: <Widget>[
                        if (_working) _fill(accent),
                        Center(
                          child: Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 8),
                            child: AnimatedSwitcher(
                              duration: DsMotion.of(
                                  context, const Duration(milliseconds: 280)),
                              transitionBuilder:
                                  (Widget child, Animation<double> a) =>
                                      FadeTransition(
                                opacity: a,
                                child: ScaleTransition(
                                  scale: Tween<double>(begin: 0.85, end: 1)
                                      .animate(a),
                                  child: child,
                                ),
                              ),
                              child: _content(c),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                PositionedDirectional(
                  top: -18,
                  end: 12,
                  child: AnimatedOpacity(
                    opacity: _phase == _Phase.progress ? 1 : 0,
                    duration: const Duration(milliseconds: 220),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: _progress),
                      duration: const Duration(milliseconds: 300),
                      builder: (_, double v, __) => Text(
                        '${(v * 100).round()}%',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: v >= 1 ? accent : c.textMuted,
                        ),
                      ),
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

  Widget _fill(Color accent) {
    return Positioned.fill(
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: _progress),
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
          builder: (_, double v, __) => FractionallySizedBox(
            widthFactor: v,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: <Color>[
                    accent.withValues(alpha: 0.08),
                    accent.withValues(alpha: 0.28),
                  ],
                ),
                border: BorderDirectional(
                  end: BorderSide(color: accent, width: 3),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(DsColors c) {
    final TextStyle onPill = TextStyle(
      fontWeight: FontWeight.w600,
      fontSize: 13,
      color: c.textPrimary,
    );
    const TextStyle onAccent = TextStyle(
      fontWeight: FontWeight.w700,
      fontSize: 13,
      color: Colors.white,
    );

    switch (_phase) {
      case _Phase.idle:
        return Row(
          key: const ValueKey<String>('idle'),
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: c.bgElevated,
                shape: BoxShape.circle,
                border: Border.all(color: c.border),
              ),
              child: Icon(
                widget.locked
                    ? Icons.lock_outline_rounded
                    : Icons.picture_as_pdf_outlined,
                size: 16,
                color: c.textMuted,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(widget.label,
                  overflow: TextOverflow.ellipsis, style: onPill),
            ),
          ],
        );

      case _Phase.preparing:
      case _Phase.progress:
        return Row(
          key: const ValueKey<String>('work'),
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration:
                  DsMotion.of(context, const Duration(milliseconds: 500)),
              curve: Curves.easeOutBack,
              builder: (_, double t, Widget? child) => Transform.translate(
                offset: Offset(0, -34 * (1 - t)),
                child: Transform.rotate(
                  angle: -0.25 * (1 - t),
                  child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
                ),
              ),
              child: const _PdfSheet(),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Text(_status ?? widget.fileName,
                    key: ValueKey<String>(_status ?? widget.fileName),
                    overflow: TextOverflow.ellipsis,
                    textDirection:
                        _status == null ? TextDirection.ltr : null,
                    style: onPill),
              ),
            ),
          ],
        );

      case _Phase.finishing:
        return const SizedBox(
          key: ValueKey<String>('finishing'),
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
              strokeWidth: 2.4, color: Colors.white),
        );

      case _Phase.done:
        return Row(
          key: const ValueKey<String>('done'),
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.check_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: Text(widget.doneLabel,
                  overflow: TextOverflow.ellipsis, style: onAccent),
            ),
          ],
        );

      case _Phase.error:
        return const Icon(Icons.close_rounded,
            key: ValueKey<String>('error'), color: Colors.white, size: 20);
    }
  }
}

/// A tiny PDF sheet with a red tag.
class _PdfSheet extends StatelessWidget {
  const _PdfSheet();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 28,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(3),
              border: Border.all(color: Colors.black12),
              boxShadow: const <BoxShadow>[
                BoxShadow(color: Colors.black12, blurRadius: 3),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(4, 5, 4, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List<Widget>.generate(
                3,
                (int i) => Container(
                  margin: const EdgeInsets.only(bottom: 3),
                  height: 2,
                  width: i == 2 ? 8 : 13,
                  color: Colors.black12,
                ),
              ),
            ),
          ),
          Positioned(
            left: -3,
            bottom: 3,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
              decoration: BoxDecoration(
                color: const Color(0xFFE5383B),
                borderRadius: BorderRadius.circular(2),
              ),
              child: const Text(
                'PDF',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 6.5,
                    fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

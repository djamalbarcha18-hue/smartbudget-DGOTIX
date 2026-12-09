import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'package:smartbudget/features/reports/data/pdf_pages/pdf_pages.dart';

/// A PDF's pages drawn as pictures: the in-app print preview of a sheet
/// before it is downloaded or printed (DGOTIX Digital Store).
///
/// What shows is the PDF file itself, drawn by the same renderer as the
/// report preview ([pdfPagesPng]; on the web pdf.js bundled on the site,
/// web/pdfjs), never a screenshot of the editor: the preview is the file.
///
/// The sheet can be zoomed (pinch, wheel or the buttons) and moved when
/// zoomed in. [safeArea] draws the margins (the printable area) as a dashed
/// line over the sheet, a guide only: it is not in the file.
///
/// If drawing fails or shows nothing in time, a plain sheet icon shows
/// instead — never an endless spinner; the page's own buttons still work.
class PdfPagesView extends StatefulWidget {
  const PdfPagesView({
    super.key,
    required this.bytes,
    this.safeArea,
    this.caption,
  });

  /// The PDF (built when the view opens).
  final Future<Uint8List> bytes;

  /// The printable area as fractions of the sheet (left, top, right,
  /// bottom), or null for no guide.
  final (double, double, double, double)? safeArea;

  /// A line under the sheet: its paper and size.
  final String? caption;

  @override
  State<PdfPagesView> createState() => _PdfPagesViewState();
}

class _PdfPagesViewState extends State<PdfPagesView> {
  final List<Uint8List> _pages = <Uint8List>[];
  final TransformationController _zoom = TransformationController();
  bool _failed = false;
  bool _guides = true;
  StreamSubscription<Uint8List>? _sub;
  Timer? _watchdog;

  static const double _minZoom = 0.5;
  static const double _maxZoom = 8;

  @override
  void initState() {
    super.initState();
    _render();
  }

  void _giveUp() {
    _watchdog?.cancel();
    if (mounted && _pages.isEmpty) setState(() => _failed = true);
  }

  Future<void> _render() async {
    _watchdog = Timer(Duration(seconds: kIsWeb ? 25 : 10), () {
      if (_pages.isEmpty) {
        _sub?.cancel();
        _giveUp();
      }
    });
    try {
      final Uint8List pdf = await widget.bytes;
      if (!mounted) return;
      // Drawn sharp enough to zoom into (3 × 72 dpi).
      _sub = pdfPagesPng(pdf, scale: 3).listen(
        (Uint8List png) {
          if (!mounted) return;
          _watchdog?.cancel();
          setState(() => _pages.add(png));
        },
        onError: (Object _) => _giveUp(),
        onDone: () {
          if (_pages.isEmpty) _giveUp();
        },
        cancelOnError: true,
      );
    } catch (_) {
      _giveUp();
    }
  }

  void _zoomBy(double factor) {
    final double now = _zoom.value.getMaxScaleOnAxis();
    final double next = (now * factor).clamp(_minZoom, _maxZoom);
    final Size? view = context.size;
    final Offset c = view == null
        ? Offset.zero
        : Offset(view.width / 2, view.height / 2);
    // Zoom about the middle of the view.
    final double f = next / now;
    final Matrix4 m = Matrix4.translationValues(c.dx, c.dy, 0)
        .multiplied(Matrix4.diagonal3Values(f, f, 1))
        .multiplied(Matrix4.translationValues(-c.dx, -c.dy, 0));
    _zoom.value = m.multiplied(_zoom.value);
  }

  @override
  void dispose() {
    _watchdog?.cancel();
    _sub?.cancel();
    _zoom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    if (_failed) {
      return Center(
        child: Icon(Icons.picture_as_pdf_outlined, size: 64, color: cs.outline),
      );
    }
    if (_pages.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final (double, double, double, double)? safe = widget.safeArea;
    return ColoredBox(
      color: cs.surfaceContainerHighest,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints box) {
                final double width = box.maxWidth.clamp(0, 760).toDouble();
                return InteractiveViewer(
                  transformationController: _zoom,
                  constrained: false,
                  minScale: _minZoom,
                  maxScale: _maxZoom,
                  boundaryMargin: const EdgeInsets.all(400),
                  child: SizedBox(
                    width: box.maxWidth,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 72),
                      child: Column(
                        children: <Widget>[
                          for (final Uint8List p in _pages) ...<Widget>[
                            SizedBox(
                              width: width - 32,
                              child: _Sheet(
                                png: p,
                                safe: _guides ? safe : null,
                                guide: cs.primary,
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          if (widget.caption case final String c)
                            Text(c,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(color: cs.onSurfaceVariant)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          PositionedDirectional(
            end: 12,
            bottom: 12,
            child: Material(
              color: cs.surface,
              elevation: 3,
              borderRadius: BorderRadius.circular(24),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  IconButton(
                    tooltip: '−',
                    icon: const Icon(Icons.zoom_out_rounded),
                    onPressed: () => _zoomBy(1 / 1.5),
                  ),
                  IconButton(
                    tooltip: '1:1',
                    icon: const Icon(Icons.fit_screen_rounded),
                    onPressed: () => _zoom.value = Matrix4.identity(),
                  ),
                  IconButton(
                    tooltip: '+',
                    icon: const Icon(Icons.zoom_in_rounded),
                    onPressed: () => _zoomBy(1.5),
                  ),
                  if (safe != null)
                    IconButton(
                      isSelected: _guides,
                      icon: const Icon(Icons.border_clear_rounded),
                      selectedIcon: const Icon(Icons.border_outer_rounded),
                      onPressed: () => setState(() => _guides = !_guides),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One sheet: the page picture with its edge and, when asked, the margins.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.png, required this.safe, required this.guide});

  final Uint8List png;
  final (double, double, double, double)? safe;
  final Color guide;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0x33000000), width: 0.5),
        boxShadow: const <BoxShadow>[
          BoxShadow(
              color: Color(0x33000000), blurRadius: 10, offset: Offset(0, 3)),
        ],
      ),
      child: Stack(
        children: <Widget>[
          Image.memory(
            png,
            fit: BoxFit.fitWidth,
            width: double.infinity,
            gaplessPlayback: true,
            filterQuality: FilterQuality.medium,
          ),
          if (safe case final (double, double, double, double) s)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _SafeAreaPainter(s, guide)),
              ),
            ),
        ],
      ),
    );
  }
}

/// The printable area's edge, dashed.
class _SafeAreaPainter extends CustomPainter {
  _SafeAreaPainter(this.safe, this.colour);

  final (double, double, double, double) safe;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final (double l, double t, double r, double b) = safe;
    final Rect rect = Rect.fromLTRB(
        l * size.width, t * size.height, size.width - r * size.width,
        size.height - b * size.height);
    final Paint p = Paint()
      ..color = colour.withValues(alpha: 0.8)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    const double dash = 6;
    const double gap = 4;
    void line(Offset a, Offset z) {
      final double len = (z - a).distance;
      final Offset dir = (z - a) / len;
      for (double d = 0; d < len; d += dash + gap) {
        canvas.drawLine(a + dir * d,
            a + dir * (d + dash > len ? len : d + dash), p);
      }
    }

    line(rect.topLeft, rect.topRight);
    line(rect.topRight, rect.bottomRight);
    line(rect.bottomRight, rect.bottomLeft);
    line(rect.bottomLeft, rect.topLeft);
  }

  @override
  bool shouldRepaint(_SafeAreaPainter old) =>
      old.safe != safe || old.colour != colour;
}

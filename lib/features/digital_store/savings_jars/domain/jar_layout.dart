/// How a card's jars fill the space they are given: shared by the screen
/// preview and the PDF so both lay the grid out the same way, and no jar
/// ever runs past the page.
library;

import 'dart:math' as math;

class JarGrid {
  const JarGrid(this.columns, this.rows, this.cellWidth, this.cellHeight);

  final int columns;
  final int rows;
  final double cellWidth;
  final double cellHeight;
}

abstract final class JarLayout {
  /// A jar is a little wider than it is tall, like a glass jar.
  static const double jarAspect = 0.95; // height / width

  /// The grid of [count] jars in a [width] × [height] box with [gap]
  /// between them: the column count that gives the biggest jars.
  static JarGrid grid(int count, double width, double height,
      {double gap = 4}) {
    if (count <= 0 || width <= 0 || height <= 0) {
      return const JarGrid(1, 0, 0, 0);
    }
    JarGrid best = const JarGrid(1, 0, 0, 0);
    double bestSize = -1;
    for (int c = 1; c <= count; c++) {
      final int r = (count + c - 1) ~/ c;
      final double cw = (width - gap * (c - 1)) / c;
      final double ch = (height - gap * (r - 1)) / r;
      if (cw <= 0 || ch <= 0) continue;
      // The jar that fits the cell at the jar's own proportions.
      final double size = math.min(cw, ch / jarAspect);
      if (size > bestSize + 0.01) {
        bestSize = size;
        best = JarGrid(c, r, cw, ch);
      }
    }
    return best;
  }

  /// Columns for a preview of [count] jars in [width] whose height can grow
  /// (the screen): jars about [target] wide.
  static int columnsFor(int count, double width, {double target = 64}) {
    final int c = (width / target).floor().clamp(4, 12);
    // Prefer a column count that leaves no lone jar on the last row.
    for (int k = c; k >= math.max(4, c - 2); k--) {
      if (count % k == 0) return k;
    }
    return c;
  }
}

/// The small shapes a card is decorated with, in a unit box (y pointing
/// down): drawn the same way on screen and in the PDF.
abstract final class JarShapes {
  /// A heart as one move and four cubic curves: [x1,y1, x2,y2, x3,y3] each.
  static const List<double> heartStart = <double>[0.5, 0.92];
  static const List<List<double>> heartCurves = <List<double>>[
    <double>[0.08, 0.62, 0.0, 0.36, 0.13, 0.19],
    <double>[0.26, 0.02, 0.46, 0.07, 0.5, 0.26],
    <double>[0.54, 0.07, 0.74, 0.02, 0.87, 0.19],
    <double>[1.0, 0.36, 0.92, 0.62, 0.5, 0.92],
  ];

  /// A four-pointed sparkle.
  static const List<List<double>> sparkle = <List<double>>[
    <double>[0.5, 0.0],
    <double>[0.6, 0.4],
    <double>[1.0, 0.5],
    <double>[0.6, 0.6],
    <double>[0.5, 1.0],
    <double>[0.4, 0.6],
    <double>[0.0, 0.5],
    <double>[0.4, 0.4],
  ];
}

/// Where a card's decorations sit, as fractions of the page (x from the
/// start side, y from the top) and a size in points at A4.
class DecorSpot {
  const DecorSpot(this.x, this.y, this.size, {this.strong = false});
  final double x;
  final double y;
  final double size;

  /// Full colour (the others are softened).
  final bool strong;

  /// In the page's side and bottom margins only (the margin is 22 pt), so
  /// a decoration never covers a word, a logo or a jar.
  static const List<DecorSpot> page = <DecorSpot>[
    DecorSpot(0.019, 0.30, 10),
    DecorSpot(0.981, 0.42, 12, strong: true),
    DecorSpot(0.019, 0.62, 12, strong: true),
    DecorSpot(0.981, 0.80, 10),
    DecorSpot(0.06, 0.987, 9),
    DecorSpot(0.94, 0.987, 9, strong: true),
  ];
}

/// The bands of a card page, in points at A4 (multiply by the paper's scale
/// for A3). Shared by the screen preview and the PDF so both match.
class JarPageMetrics {
  const JarPageMetrics._(this.width, this.height, this.headerScale);

  factory JarPageMetrics.of({required bool landscape}) => landscape
      ? const JarPageMetrics._(842, 595, 0.8)
      : const JarPageMetrics._(595, 842, 1.0);

  final double width;
  final double height;

  /// The title block is shorter on a landscape page.
  final double headerScale;

  static const double pad = 22;
  static const double gap = 10;
  static const double jarGap = 5;
  static const double footerH = 50;
  static const double trackH = 52;

  double get headerH => 168 * headerScale;
  double get innerW => width - 2 * pad;

  /// The owl beside the title (its picture is 478 × 560).
  double get mascotW => headerH * 478 / 560;

  double get gridH =>
      height - 2 * pad - headerH - footerH - trackH - 3 * gap;
}

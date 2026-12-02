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
  /// A jar is a little taller than it is wide.
  static const double jarAspect = 1.18; // height / width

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

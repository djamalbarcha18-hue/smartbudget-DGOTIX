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

/// The bands of a card, in design units: the screen preview draws them as
/// they are, the PDF multiplies them by [pt] (points per unit). Two kinds:
///
/// * a full page (A4 or A3): the jars fill what is left of the page;
/// * real-size jars ([JarPageMetrics.realSize]): each jar is a square of a
///   set size on paper (1 cm by default), the card is as big as its jars
///   need, and it prints at that size to be cut out and stuck on a piggy
///   bank. The same design as the full page (title, jars, name, notes and
///   progress lines, footer), only smaller.
class JarPageMetrics {
  const JarPageMetrics._({
    required this.width,
    required this.height,
    required this.headerScale,
    required this.pt,
    this.pad = 22,
    this.gap = 10,
    this.jarGap = 5,
    this.footerH = 50,
    this.trackH = 52,
    this.cell,
    this.columns,
  });

  /// A full A4 page (times the paper's scale for A3).
  factory JarPageMetrics.page(
          {required bool landscape, double scale = 1, bool pen = false}) =>
      landscape
          ? JarPageMetrics._(
              width: 842,
              height: 595,
              headerScale: 0.8,
              pt: scale,
              trackH: pen ? penTrackH : 52)
          : JarPageMetrics._(
              width: 595,
              height: 842,
              headerScale: 1,
              pt: scale,
              trackH: pen ? penTrackH : 52);

  /// A pen card has only its name and notes lines (no progress bar).
  static const double penTrackH = 24;

  /// [count] jars, each a [mm] square on paper, 1 mm apart.
  factory JarPageMetrics.realSize(int count, int mm, {bool pen = false}) {
    const double mmPt = 72 / 25.4;
    final int cols = columnsFor(count);
    final int rows = (count + cols - 1) ~/ cols;
    final double cellPt = mm * mmPt;
    const double gapPt = mmPt;
    final double gridWPt = cols * cellPt + (cols - 1) * gapPt;
    final double gridHPt = rows * cellPt + (rows - 1) * gapPt;
    // The card is drawn with the same design at half the width of an A4
    // page, so its words stay readable; never narrower than 9 cm.
    const double designW = 297.5;
    const double pad = 12;
    const double innerW = designW - 2 * pad;
    const double minWPt = 90 * mmPt;
    final double pt = gridWPt / innerW > minWPt / designW
        ? gridWPt / innerW
        : minWPt / designW;
    const double headerScale = 0.5;
    const double gap = 8;
    const double footerH = 50;
    final double trackH = pen ? penTrackH : 52;
    final double gridH = gridHPt / pt;
    final double height =
        2 * pad + 168 * headerScale + gridH + trackH + footerH + 3 * gap;
    return JarPageMetrics._(
      width: designW,
      height: height,
      headerScale: headerScale,
      pt: pt,
      pad: pad,
      gap: gap,
      jarGap: gapPt / pt,
      footerH: footerH,
      trackH: trackH,
      cell: cellPt / pt,
      columns: cols,
    );
  }

  /// The card's metrics.
  factory JarPageMetrics.forCard({
    required int count,
    required int? jarMm,
    required bool landscape,
    double paperScale = 1,
    bool pen = false,
  }) =>
      jarMm == null
          ? JarPageMetrics.page(
              landscape: landscape, scale: paperScale, pen: pen)
          : JarPageMetrics.realSize(count, jarMm, pen: pen);

  /// Square-ish grids no wider than 15 jars: 25 → 5, 50 → 10, 100 → 10.
  static int columnsFor(int count) {
    int c = 1;
    while (c * c < count) {
      c++;
    }
    for (int k = c; k <= c + 3 && k <= 15; k++) {
      if (count % k == 0) return k;
    }
    return c > 15 ? 15 : c;
  }

  final double width;
  final double height;

  /// The title block is shorter on a landscape page and a small card.
  final double headerScale;

  /// Points on paper per design unit.
  final double pt;

  final double pad;
  final double gap;
  final double jarGap;
  final double footerH;

  /// The name, notes and progress lines.
  final double trackH;

  /// Real size: one jar's square, and the grid's columns.
  final double? cell;
  final int? columns;

  bool get realSize => cell != null;

  double get headerH => 168 * headerScale;
  double get innerW => width - 2 * pad;

  /// The owl beside the title (its picture is 478 × 560).
  double get mascotW => headerH * 478 / 560;

  double get gridH => height -
      2 * pad -
      headerH -
      footerH -
      trackH -
      (trackH > 0 ? 3 : 2) * gap;

  /// The card's size on paper, in points.
  double get widthPt => width * pt;
  double get heightPt => height * pt;

  /// The jars' grid: fixed squares on a real-size card, else the biggest
  /// jars the page holds.
  JarGrid grid(int count) {
    final double? c = cell;
    if (c == null) return JarLayout.grid(count, innerW, gridH, gap: jarGap);
    final int cols = columns!;
    return JarGrid(cols, (count + cols - 1) ~/ cols, c, c);
  }

  /// Space before the grid so a real-size grid sits in the middle.
  double gridInset(JarGrid g) {
    if (!realSize) return 0;
    final double w = g.columns * g.cellWidth + (g.columns - 1) * jarGap;
    // Never negative: a grid that fills the width exactly is off by a hair.
    final double inset = (innerW - w) / 2;
    return inset > 0 ? inset : 0;
  }
}

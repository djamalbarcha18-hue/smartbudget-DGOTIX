/// Where a design goes on a sheet of paper: the shared print engine of
/// SmartBudget's printable products (DGOTIX Digital Store).
///
/// Pure arithmetic in PDF points (1/72 inch), no Flutter and no PDF
/// library, so the PDF, the in-app preview and the image exports all place
/// a design the same way, and the rules are tested on their own.
library;

import 'dart:math' as math;

/// Paper sizes, upright, in millimetres.
enum PaperSize {
  a5(148, 210, 'A5'),
  a4(210, 297, 'A4'),
  a3(297, 420, 'A3'),
  letter(215.9, 279.4, 'Letter');

  const PaperSize(this.widthMm, this.heightMm, this.label);

  final double widthMm;
  final double heightMm;
  final String label;

  /// Width × height in points, turned when [landscape].
  (double, double) pt({bool landscape = false}) {
    final double w = widthMm * PrintLayout.ptPerMm;
    final double h = heightMm * PrintLayout.ptPerMm;
    return landscape ? (h, w) : (w, h);
  }

  /// "210 × 297 mm" (turned when [landscape]).
  String mmLabel({bool landscape = false}) {
    String n(double v) =>
        v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    final String w = n(widthMm);
    final String h = n(heightMm);
    return landscape ? '$h × $w mm' : '$w × $h mm';
  }
}

/// How a design fills its sheet.
enum PrintFit {
  /// As big as the printable area allows, proportions kept.
  fitPage,

  /// At the design's own size on paper (100 %).
  original,

  /// At [PrintSetup.scalePct] of its own size.
  custom,
}

/// The user's print settings: fit, margins and scale. The paper and its
/// orientation belong to each product (they also shape its design).
class PrintSetup {
  const PrintSetup({
    this.fit = PrintFit.original,
    this.marginMm = 0,
    this.scalePct = 100,
  });

  final PrintFit fit;

  /// Blank space kept on every side of the sheet (the safe print area);
  /// 0: the design may run to the edge of the paper.
  final int marginMm;

  /// For [PrintFit.custom], of the design's own size.
  final int scalePct;

  /// The margins offered (home printers leave about 3–5 mm unprinted).
  static const List<int> margins = <int>[0, 5, 10, 15];

  /// The custom scales offered, in percent.
  static const int minScale = 25;
  static const int maxScale = 400;

  PrintSetup copyWith({PrintFit? fit, int? marginMm, int? scalePct}) =>
      PrintSetup(
        fit: fit ?? this.fit,
        marginMm: marginMm ?? this.marginMm,
        scalePct: (scalePct ?? this.scalePct).clamp(minScale, maxScale),
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'fit': fit.name,
        'margin': marginMm,
        'scale': scalePct,
      };

  factory PrintSetup.fromJson(Object? j, {PrintSetup or = const PrintSetup()}) {
    if (j is! Map) return or;
    final int margin = (j['margin'] as num?)?.toInt() ?? or.marginMm;
    final int scale = (j['scale'] as num?)?.toInt() ?? or.scalePct;
    return PrintSetup(
      fit: PrintFit.values.asNameMap()[j['fit']] ?? or.fit,
      marginMm: margin.clamp(0, 50),
      scalePct: scale.clamp(minScale, maxScale),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PrintSetup &&
      other.fit == fit &&
      other.marginMm == marginMm &&
      other.scalePct == scalePct;

  @override
  int get hashCode => Object.hash(fit, marginMm, scalePct);
}

/// A design placed on its sheet, in points.
class PrintPlacement {
  const PrintPlacement({
    required this.pageWidth,
    required this.pageHeight,
    required this.margin,
    required this.scale,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  final double pageWidth;
  final double pageHeight;

  /// The blank border on each side (the safe area is inside it).
  final double margin;

  /// Points on paper per design unit.
  final double scale;

  /// The design's box on the sheet.
  final double left;
  final double top;
  final double width;
  final double height;

  /// The printable area: the sheet less its margins.
  double get safeWidth => pageWidth - 2 * margin;
  double get safeHeight => pageHeight - 2 * margin;

  /// Whether the whole design is inside the safe area (nothing cut off).
  bool get fits =>
      width <= safeWidth + PrintLayout.eps &&
      height <= safeHeight + PrintLayout.eps &&
      left >= margin - PrintLayout.eps &&
      top >= margin - PrintLayout.eps;

  /// How big it prints compared with the design's own size (1 = 100 %).
  double relativeTo(double natural) => natural == 0 ? 0 : scale / natural;
}

abstract final class PrintLayout {
  static const double ptPerMm = 72 / 25.4;

  /// Rounding room when comparing sizes in points.
  static const double eps = 0.01;

  /// Places a [contentWidth] × [contentHeight] design (in design units) on
  /// a [pageWidth] × [pageHeight] sheet (points). [natural] is the design's
  /// own size in points per unit (what [PrintFit.original] prints at).
  /// Proportions are always kept; the design is centred on the sheet.
  static PrintPlacement place({
    required double contentWidth,
    required double contentHeight,
    required double pageWidth,
    required double pageHeight,
    required PrintSetup setup,
    double natural = 1,
  }) {
    final double margin =
        math.max(0, setup.marginMm) * ptPerMm;
    final double availW = math.max(0, pageWidth - 2 * margin);
    final double availH = math.max(0, pageHeight - 2 * margin);
    final double fill = (contentWidth <= 0 || contentHeight <= 0)
        ? 0
        : math.min(availW / contentWidth, availH / contentHeight);
    final double scale = switch (setup.fit) {
      PrintFit.fitPage => fill,
      PrintFit.original => natural,
      PrintFit.custom => natural * setup.scalePct / 100,
    };
    final double w = contentWidth * scale;
    final double h = contentHeight * scale;
    return PrintPlacement(
      pageWidth: pageWidth,
      pageHeight: pageHeight,
      margin: margin,
      scale: scale,
      left: (pageWidth - w) / 2,
      top: (pageHeight - h) / 2,
      width: w,
      height: h,
    );
  }

  /// The biggest custom scale (percent of [natural]) at which the design
  /// still fits the safe area, rounded down to a whole percent.
  static int maxScalePct({
    required double contentWidth,
    required double contentHeight,
    required double pageWidth,
    required double pageHeight,
    required int marginMm,
    required double natural,
  }) {
    final PrintPlacement p = place(
      contentWidth: contentWidth,
      contentHeight: contentHeight,
      pageWidth: pageWidth,
      pageHeight: pageHeight,
      setup: PrintSetup(fit: PrintFit.fitPage, marginMm: marginMm),
    );
    if (natural <= 0) return 0;
    return (p.scale / natural * 100 + 1e-6).floor();
  }

  /// Pixels for [pt] points at [dpi].
  static int px(double pt, int dpi) => (pt / 72 * dpi).round();
}

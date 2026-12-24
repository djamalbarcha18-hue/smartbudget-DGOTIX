/// "Share SmartBudget": the public link to the platform and a QR code for it.
///
/// Pure Dart (no Flutter) so it is unit-testable. The QR is produced as a
/// self-contained SVG: vector, so it stays sharp at any print size.
library;

import 'package:barcode/barcode.dart';

import 'package:smartbudget/core/config/app_config.dart';

abstract final class ShareQr {
  /// The link the QR code opens.
  ///
  /// Uses [AppConfig.publicUrl] when set (e.g. a custom domain). Otherwise it
  /// is the address the app is currently served from, minus any in-app route,
  /// so it keeps working if the site moves. Falls back to the known deployment
  /// when there is no web address (tests, non-web builds).
  static String appUrl({Uri? current}) {
    if (AppConfig.publicUrl.trim().isNotEmpty) return AppConfig.publicUrl.trim();
    final Uri base = current ?? Uri.base;
    if (base.scheme == 'http' || base.scheme == 'https') {
      String path = base.path;
      if (!path.endsWith('/')) {
        // Drop a trailing file name (e.g. index.html) but keep the base dir.
        final int slash = path.lastIndexOf('/');
        path = slash >= 0 ? path.substring(0, slash + 1) : '/';
      }
      return Uri(
        scheme: base.scheme,
        host: base.host,
        port: base.hasPort ? base.port : null,
        path: path,
      ).toString();
    }
    return AppConfig.fallbackUrl;
  }

  /// Dark navy: as easy for a scanner as black on white.
  static const String ink = '#0B2250';

  /// The brand blue behind the DG mark, the same in every theme.
  static const String brand = '#1680F7';

  /// A QR code for [data] as a standalone SVG: dark modules on white, with the
  /// 4-module quiet zone scanners need, so it reads on any background (dark
  /// mode, coloured flyers). High error correction tolerates print wear.
  ///
  /// [branded] (the default) draws soft-cornered modules with the app's icon
  /// in the middle. The icon covers about 6% of the code, and high correction
  /// restores up to 30%. Pass false for codes printed very small, where the
  /// icon can't be made out: plain black squares.
  static String svg(String data, {double size = 512, bool branded = true}) {
    // The standard quiet zone is 4 modules on each side. The smallest QR
    // symbol is 21 modules wide, so size/5 (> 4/21 of the width) guarantees
    // at least 4 modules for every symbol size; larger symbols get more.
    final double margin = size / 5;
    final double total = size + margin * 2;
    final String body = branded
        ? _branded(matrix(data), margin, size)
        : _plain(data, margin, size);
    final String t = total.toStringAsFixed(0);
    return '<svg xmlns="http://www.w3.org/2000/svg" '
        'width="$t" height="$t" viewBox="0 0 $t $t">'
        '<rect width="$t" height="$t" fill="#ffffff"/>'
        '$body'
        '</svg>';
  }

  static Barcode get _code =>
      Barcode.qrCode(errorCorrectLevel: BarcodeQRCorrectionLevel.high);

  static String _plain(String data, double margin, double size) {
    final String body = _code.toSvg(
      data,
      x: margin,
      y: margin,
      width: size,
      height: size,
      drawText: false,
      fullSvg: false,
    );
    // Portable markup: a plain fill attribute and no empty text element.
    return body
        .replaceAllMapped(RegExp(r'style="fill: (#[0-9a-fA-F]{6})"'),
            (Match m) => 'fill="${m[1]}"')
        .replaceAll(RegExp(r'<text[^>]*>\s*</text>'), '');
  }

  /// The code's modules, row by row (true is dark).
  static List<List<bool>> matrix(String data) {
    // The library hands out runs of same-coloured modules, one module high.
    final List<BarcodeElement> runs =
        _code.make(data, width: 1, height: 1).toList();
    final int n = (1 / runs.first.height).round();
    final List<List<bool>> m = List<List<bool>>.generate(
        n, (_) => List<bool>.filled(n, false));
    for (final BarcodeElement e in runs) {
      if (e is! BarcodeBar || !e.black) continue;
      final int y = (e.top * n).round();
      final int from = (e.left * n).round();
      final int to = ((e.left + e.width) * n).round();
      for (int x = from; x < to; x++) {
        m[y][x] = true;
      }
    }
    return m;
  }

  /// How many modules wide the icon's place is, in a code of [n] modules:
  /// under a quarter of the side, and odd so that it is centred.
  static int iconModules(int n) => (n * 0.24).floor() | 1;

  static String _branded(List<List<bool>> m, double margin, double size) {
    final int n = m.length;
    final double u = size / n;
    final int k = iconModules(n);
    final int a = (n - k) ~/ 2, b = a + k;
    String f(double v) => v.toStringAsFixed(2);
    double at(num module) => margin + module * u;

    // Modules: soft squares that touch their neighbours (dots with gaps read
    // less well from an angle).
    final double r = u * 0.28, side = u * 1.01 - 2 * r;
    final StringBuffer d = StringBuffer();
    for (int y = 0; y < n; y++) {
      for (int x = 0; x < n; x++) {
        if (!m[y][x]) continue;
        final bool finder =
            (y < 7 && (x < 7 || x >= n - 7)) || (y >= n - 7 && x < 7);
        final bool icon = x >= a && x < b && y >= a && y < b;
        if (finder || icon) continue;
        d.write('M ${f(at(x) + r)} ${f(at(y))}'
            'h${f(side)}q${f(r)} 0 ${f(r)} ${f(r)}'
            'v${f(side)}q0 ${f(r)} ${f(-r)} ${f(r)}'
            'h${f(-side)}q${f(-r)} 0 ${f(-r)} ${f(-r)}'
            'v${f(-side)}q0 ${f(-r)} ${f(r)} ${f(-r)}z');
      }
    }
    final StringBuffer out = StringBuffer('<path d="$d" fill="$ink"/>');

    // The three corner marks scanners look for.
    for (final (int x, int y) in <(int, int)>[(0, 0), (n - 7, 0), (0, n - 7)]) {
      out
        ..write('<rect x="${f(at(x + 0.5))}" y="${f(at(y + 0.5))}" '
            'width="${f(6 * u)}" height="${f(6 * u)}" rx="${f(1.3 * u)}" '
            'ry="${f(1.3 * u)}" fill="none" stroke="$ink" '
            'stroke-width="${f(u)}"/>')
        ..write('<rect x="${f(at(x + 2))}" y="${f(at(y + 2))}" '
            'width="${f(3 * u)}" height="${f(3 * u)}" rx="${f(0.7 * u)}" '
            'ry="${f(0.7 * u)}" fill="$ink"/>');
    }

    // The app icon: the white DG mark on brand blue, drawn (no picture), so
    // it stays sharp in print and in the PDF pages.
    final double icon = (k - 0.7) * u;
    final double left = margin + (size - icon) / 2;
    final double scale = icon * 0.68 / _markWidth;
    out
      ..write('<rect x="${f(left)}" y="${f(left)}" width="${f(icon)}" '
          'height="${f(icon)}" rx="${f(icon * 0.24)}" '
          'ry="${f(icon * 0.24)}" fill="$brand"/>')
      ..write('<g transform="translate('
          '${f(left + icon * 0.16)} '
          '${f(left + (icon - _markHeight * scale) / 2)}) '
          'scale(${scale.toStringAsFixed(5)}) '
          'translate(${-_markLeft} ${-_markTop})">');
    for (final String path in _mark) {
      out.write('<path d="$path" fill="#ffffff"/>');
    }
    out.write('</g>');
    return out.toString();
  }

  // The DG mark of assets/brand/dgotix-logo.svg, in that file's coordinates.
  static const double _markLeft = 305;
  static const double _markTop = 287;
  static const double _markWidth = 262;
  static const double _markHeight = 189;
  static const List<String> _mark = <String>[
    'M405.145 318.77C376.923 304.932 354.113 297.669 324.145 291.77'
    'C294.178 285.872 321.14 315.794 321.14 315.794L364.14 328.294'
    'C396.605 341.748 413.494 354.47 420.645 383.77'
    'C421.696 410.083 414.349 423.252 394.645 435.27'
    'C374.942 447.288 394.645 463.27 394.645 463.27'
    'C411.221 455.234 420.137 448.396 435.645 433.77L437.145 349.77'
    'C424.71 333.752 421.145 328.27 405.145 318.77Z',
    'M339 402.805C339.056 402.717 359 371.788 359 402.805V464H339'
    'V402.805Z',
    'M364 382.406C364.06 382.281 384 341.055 384 382.406V464H364'
    'V382.406Z',
    'M313.646 423.77C313.681 423.712 333.645 391.299 333.646 423.77'
    'V463.77H313.646V423.77Z',
    'M547.646 316.27C572.237 310.719 547.646 291.77 547.646 291.77'
    'C523.484 295.794 510.024 299.326 486.146 307.77'
    'C461.334 317.066 449.66 327.168 433.646 349.77V390.77V433.27'
    'C448.661 452.847 463.688 463.095 488.146 464.27'
    'C507.204 465.186 519.445 460.804 534.646 449.27'
    'C550.525 437.222 558.485 425.864 562.146 406.27'
    'C563.938 396.673 562.146 381.27 562.146 381.27'
    'C562.146 381.27 497.395 353.892 488.146 381.27'
    'C485.021 390.52 488.146 406.27 488.146 406.27H534.646'
    'C523.214 431.674 501.697 443.638 477.646 436.27'
    'C453.671 428.926 443.371 404.559 447.146 379.77'
    'C450.58 357.215 465.392 344.58 486.146 333.77'
    'C506.899 322.96 547.646 316.27 547.646 316.27Z',
  ];
}

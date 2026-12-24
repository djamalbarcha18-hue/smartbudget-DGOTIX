import 'package:flutter_test/flutter_test.dart';

import 'package:smartbudget/core/config/app_config.dart';
import 'package:smartbudget/features/share/domain/share_qr.dart';

void main() {
  group('ShareQr.appUrl', () {
    test('drops the in-app route and keeps the base folder', () {
      expect(
        ShareQr.appUrl(
            current: Uri.parse(
                'https://djamalbarcha18-hue.github.io/smartbudget-DGOTIX/#/settings')),
        'https://djamalbarcha18-hue.github.io/smartbudget-DGOTIX/',
      );
    });

    test('keeps a non-default port and drops query and file name', () {
      expect(ShareQr.appUrl(current: Uri.parse('http://localhost:8080/#/plans')),
          'http://localhost:8080/');
      expect(
          ShareQr.appUrl(
              current: Uri.parse('https://example.com/app/index.html?x=1')),
          'https://example.com/app/');
    });

    test('falls back to the known deployment when there is no web address',
        () {
      expect(ShareQr.appUrl(current: Uri.parse('file:///tmp/test')),
          AppConfig.fallbackUrl);
    });
  });

  group('ShareQr.svg', () {
    final String svg = ShareQr.svg('https://example.com/');

    test('is a standalone SVG with a white background', () {
      expect(svg, startsWith('<svg xmlns="http://www.w3.org/2000/svg"'));
      expect(svg, endsWith('</svg>'));
      expect(svg, contains('fill="#ffffff"'));
    });

    test('draws dark modules with portable markup', () {
      expect(svg, contains('<path d="M '));
      expect(svg, contains('fill="${ShareQr.ink}"'));
      expect(svg, isNot(contains('style=')));
      expect(svg, isNot(contains('<text')));
    });

    test('is deterministic and depends on the data', () {
      expect(ShareQr.svg('https://example.com/'), svg);
      expect(ShareQr.svg('https://example.org/'), isNot(svg));
    });

    test('size controls the canvas, including the quiet zone', () {
      final String big = ShareQr.svg('https://example.com/', size: 1024);
      // 1024 + 2 × 1024/5 = 1433.6 → 1434
      expect(big, contains('viewBox="0 0 1434 1434"'));
    });

    test('the plain code has no icon', () {
      final String plain = ShareQr.svg('https://example.com/', branded: false);
      expect(plain, contains('fill="#000000"'));
      expect(plain, isNot(contains(ShareQr.brand)));
      expect(plain, isNot(contains('style=')));
      expect(plain, isNot(contains('<text')));
    });

    test('the icon is drawn, not a picture, so it prints everywhere', () {
      expect(svg, contains('fill="${ShareQr.brand}"'));
      expect(svg, isNot(contains('<image')));
      expect(svg, isNot(contains('NaN')));
    });

    test('every module outside the icon and the corners is drawn', () {
      for (final String link in <String>[
        AppConfig.appShareUrl,
        '${AppConfig.appShareUrl}?ref=AB12CD34',
      ]) {
        final List<List<bool>> m = ShareQr.matrix(link);
        final int n = m.length;
        // A QR side is 17 + 4 × version, with a finder in three corners.
        expect((n - 17) % 4, 0);
        for (final (int x, int y) in <(int, int)>[
          (0, 0),
          (n - 7, 0),
          (0, n - 7),
        ]) {
          expect(m[y].sublist(x, x + 7), everyElement(isTrue));
          expect(m[y + 3].sublist(x, x + 7),
              <bool>[true, false, true, true, true, false, true]);
        }
        final int k = ShareQr.iconModules(n);
        final int a = (n - k) ~/ 2;
        int drawn = 0;
        for (int y = 0; y < n; y++) {
          for (int x = 0; x < n; x++) {
            final bool corner =
                (y < 7 && (x < 7 || x >= n - 7)) || (y >= n - 7 && x < 7);
            final bool icon = x >= a && x < a + k && y >= a && y < a + k;
            if (m[y][x] && !corner && !icon) drawn++;
          }
        }
        expect('M '.allMatches(ShareQr.svg(link)).length, drawn);
        // Far below the 30% that high correction can restore.
        expect(k.isOdd, isTrue);
        expect(k * k / (n * n), lessThan(0.08));
      }
    });
  });
}

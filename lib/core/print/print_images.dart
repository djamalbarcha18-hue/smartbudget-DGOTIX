/// Print resolution written into image files, so a PNG or JPEG exported at
/// 300 DPI also says so: image and print programs then open it at its real
/// size on paper instead of guessing 72 or 96 DPI.
library;

import 'dart:typed_data';

abstract final class PrintImages {
  static const List<int> _pngSignature = <int>[
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
  ];

  /// [png] with a pHYs chunk of [dpi] (pixels per metre, as PNG stores it),
  /// replacing any it had. Anything that is not a PNG comes back unchanged.
  static Uint8List pngWithDpi(Uint8List png, int dpi) {
    if (png.length < 33 || !_startsWith(png, _pngSignature)) return png;
    final int ppm = (dpi / 0.0254).round();
    final BytesBuilder out = BytesBuilder(copy: false)
      ..add(png.sublist(0, 8));
    int i = 8;
    bool written = false;
    while (i + 12 <= png.length) {
      final int len = _u32(png, i);
      final int end = i + 12 + len;
      if (end > png.length) return png;
      final String type = String.fromCharCodes(png.sublist(i + 4, i + 8));
      if (type != 'pHYs') out.add(png.sublist(i, end));
      // Right after the header, as the format asks (before the pixels).
      if (type == 'IHDR' && !written) {
        final ByteData d = ByteData(9)
          ..setUint32(0, ppm)
          ..setUint32(4, ppm)
          ..setUint8(8, 1); // unit: metre
        out.add(_chunk('pHYs', d.buffer.asUint8List()));
        written = true;
      }
      i = end;
    }
    return written ? out.toBytes() : png;
  }

  /// The DPI a PNG declares, or null.
  static int? pngDpi(Uint8List png) {
    if (png.length < 33 || !_startsWith(png, _pngSignature)) return null;
    int i = 8;
    while (i + 12 <= png.length) {
      final int len = _u32(png, i);
      final String type = String.fromCharCodes(png.sublist(i + 4, i + 8));
      if (type == 'pHYs' && len == 9 && png[i + 16] == 1) {
        return (_u32(png, i + 8) * 0.0254).round();
      }
      if (type == 'IDAT') return null;
      i += 12 + len;
    }
    return null;
  }

  /// [jpeg] with its JFIF header saying [dpi] (dots per inch). A JPEG
  /// without a JFIF header comes back unchanged.
  static Uint8List jpegWithDpi(Uint8List jpeg, int dpi) {
    final int at = _jfif(jpeg);
    if (at < 0) return jpeg;
    final Uint8List out = Uint8List.fromList(jpeg);
    out[at + 7] = 1; // units: dots per inch
    out[at + 8] = (dpi >> 8) & 0xFF;
    out[at + 9] = dpi & 0xFF;
    out[at + 10] = (dpi >> 8) & 0xFF;
    out[at + 11] = dpi & 0xFF;
    return out;
  }

  /// The DPI a JPEG's JFIF header declares, or null.
  static int? jpegDpi(Uint8List jpeg) {
    final int at = _jfif(jpeg);
    if (at < 0 || jpeg[at + 7] != 1) return null;
    return (jpeg[at + 8] << 8) | jpeg[at + 9];
  }

  /// Where "JFIF\0" starts in the APP0 segment right after the start
  /// marker, or -1.
  static int _jfif(Uint8List j) {
    if (j.length < 20 || j[0] != 0xFF || j[1] != 0xD8) return -1;
    if (j[2] != 0xFF || j[3] != 0xE0) return -1;
    const List<int> id = <int>[0x4A, 0x46, 0x49, 0x46, 0x00];
    for (int k = 0; k < id.length; k++) {
      if (j[6 + k] != id[k]) return -1;
    }
    return 6;
  }

  static bool _startsWith(Uint8List b, List<int> p) {
    for (int k = 0; k < p.length; k++) {
      if (b[k] != p[k]) return false;
    }
    return true;
  }

  static int _u32(Uint8List b, int i) =>
      (b[i] << 24) | (b[i + 1] << 16) | (b[i + 2] << 8) | b[i + 3];

  static Uint8List _chunk(String type, Uint8List data) {
    final Uint8List t = Uint8List.fromList(type.codeUnits);
    final ByteData head = ByteData(4)..setUint32(0, data.length);
    final ByteData crc = ByteData(4)
      ..setUint32(0, _crc32(<int>[...t, ...data]));
    return (BytesBuilder(copy: false)
          ..add(head.buffer.asUint8List())
          ..add(t)
          ..add(data)
          ..add(crc.buffer.asUint8List()))
        .toBytes();
  }

  static final List<int> _crcTable = List<int>.generate(256, (int n) {
    int c = n;
    for (int k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? 0xEDB88320 ^ (c >>> 1) : c >>> 1;
    }
    return c;
  });

  static int _crc32(List<int> bytes) {
    int c = 0xFFFFFFFF;
    for (final int b in bytes) {
      c = _crcTable[(c ^ b) & 0xFF] ^ (c >>> 8);
    }
    return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;
  }
}

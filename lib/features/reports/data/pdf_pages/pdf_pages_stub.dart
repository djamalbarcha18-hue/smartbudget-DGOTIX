import 'dart:typed_data';

/// Pages as PNGs, one event per page. Not available here.
Stream<Uint8List> pdfPagesPng(Uint8List pdf, {double scale = 2}) =>
    Stream<Uint8List>.error(UnsupportedError('PDF pages'));

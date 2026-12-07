import 'dart:typed_data';

import 'package:printing/printing.dart';

/// Pages as PNGs, one event per page, in order ([scale] 1 = 72 dpi).
/// A copy is drawn so [pdf] stays intact for download and share.
Stream<Uint8List> pdfPagesPng(Uint8List pdf, {double scale = 2}) =>
    Printing.raster(Uint8List.fromList(pdf), dpi: 72 * scale)
        .asyncMap((PdfRaster r) => r.toPng());

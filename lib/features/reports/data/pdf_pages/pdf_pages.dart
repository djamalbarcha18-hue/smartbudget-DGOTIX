/// The pages of a PDF as PNG pictures, for the in-app report preview.
///
/// Android / iOS ([pdf_pages_io.dart]): drawn on the device by the printing
/// package. Web ([pdf_pages_web.dart]): drawn by pdf.js bundled on the site
/// (web/pdfjs), loaded only when a preview opens.
library;

export 'pdf_pages_stub.dart'
    if (dart.library.js_interop) 'pdf_pages_web.dart'
    if (dart.library.io) 'pdf_pages_io.dart';

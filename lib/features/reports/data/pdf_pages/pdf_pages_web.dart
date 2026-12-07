import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

Future<void>? _loading;

/// web/pdfjs/render.js, added once; it loads pdf.js itself when first used.
Future<void> _load() {
  if (globalContext.has('sbPdfPages')) return Future<void>.value();
  return _loading ??= () {
    final Completer<void> done = Completer<void>();
    final web.HTMLScriptElement s = web.HTMLScriptElement()
      ..src = Uri.parse(web.document.baseURI).resolve('pdfjs/render.js').toString();
    s.onload = ((web.Event _) => done.complete()).toJS;
    s.onerror = ((web.Event _) {
      _loading = null;
      done.completeError(StateError('render.js not loaded'));
    }).toJS;
    web.document.head!.append(s);
    return done.future;
  }();
}

/// Pages as PNGs, one event per page, in order ([scale] 1 = 72 dpi).
/// A copy is sent to pdf.js (it takes over the buffer it is given), so
/// [pdf] stays intact for download and share.
Stream<Uint8List> pdfPagesPng(Uint8List pdf, {double scale = 2}) {
  final StreamController<Uint8List> out = StreamController<Uint8List>();
  () async {
    try {
      await _load();
      final JSFunction onPage = ((JSString dataUrl) {
        if (out.isClosed) return;
        final String s = dataUrl.toDart;
        out.add(base64Decode(s.substring(s.indexOf(',') + 1)));
      }).toJS;
      await globalContext
          .callMethod<JSPromise<JSAny?>>('sbPdfPages'.toJS,
              Uint8List.fromList(pdf).toJS, scale.toJS, onPage)
          .toDart;
    } catch (e) {
      if (!out.isClosed) out.addError(e);
    } finally {
      if (!out.isClosed) await out.close();
    }
  }();
  return out.stream;
}

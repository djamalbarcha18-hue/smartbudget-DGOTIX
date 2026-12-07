// SmartBudget: draws the pages of a PDF the app just made (the report
// preview), with pdf.js bundled on this site (web/pdfjs, pdfjs-dist 3.2.146,
// Apache-2.0, see LICENSE). Loaded only when a preview opens; nothing comes
// from another site and nothing runs eval, so the page's
// Content-Security-Policy stays as it is.
(function () {
  'use strict';

  var loading = null;

  function url(file) {
    return new URL('pdfjs/' + file, document.baseURI).href;
  }

  function lib() {
    return window.pdfjsLib || window['pdfjs-dist/build/pdf'] || null;
  }

  function load() {
    if (lib()) return Promise.resolve(lib());
    if (!loading) {
      loading = new Promise(function (resolve, reject) {
        var s = document.createElement('script');
        s.src = url('pdf.min.js');
        s.onload = function () {
          var pdfjs = lib();
          if (!pdfjs) {
            loading = null;
            reject(new Error('pdf.js missing'));
            return;
          }
          pdfjs.GlobalWorkerOptions.workerSrc = url('pdf.worker.min.js');
          resolve(pdfjs);
        };
        s.onerror = function () {
          loading = null;
          reject(new Error('pdf.js not loaded'));
        };
        document.head.appendChild(s);
      });
    }
    return loading;
  }

  // Calls onPage(dataUrl) once per page, in order, as each is drawn.
  window.sbPdfPages = async function (data, scale, onPage) {
    var pdfjs = await load();
    var doc = await pdfjs.getDocument({
      data: data,
      isEvalSupported: false,
    }).promise;
    try {
      for (var i = 1; i <= doc.numPages; i++) {
        var page = await doc.getPage(i);
        var vp = page.getViewport({ scale: scale });
        var canvas = document.createElement('canvas');
        canvas.width = Math.ceil(vp.width);
        canvas.height = Math.ceil(vp.height);
        var ctx = canvas.getContext('2d');
        ctx.fillStyle = '#ffffff';
        ctx.fillRect(0, 0, canvas.width, canvas.height);
        await page.render({ canvasContext: ctx, viewport: vp }).promise;
        onPage(canvas.toDataURL('image/png'));
        page.cleanup();
        canvas.width = 0;
        canvas.height = 0;
      }
    } finally {
      doc.destroy();
    }
  };
})();

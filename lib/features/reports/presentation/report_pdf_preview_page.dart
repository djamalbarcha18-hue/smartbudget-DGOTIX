import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/features/backup/data/file_io.dart';
import 'package:smartbudget/features/share/data/native_share.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The exported report, shown inside the app right after the export
/// animation: read it first, then download or share it from the top bar.
///
/// The pages are drawn on the device (Android / iOS). On the web they are
/// not: drawing a PDF there needs pdf.js from an outside site, which the
/// app's security policy blocks — so the web shows a "ready" card with the
/// same two buttons. The same card shows if drawing fails or stalls.
class ReportPdfPreviewPage extends StatefulWidget {
  const ReportPdfPreviewPage({
    super.key,
    required this.bytes,
    required this.fileName,
  });

  final Uint8List bytes;
  final String fileName;

  static Future<void> open(BuildContext context,
          {required Uint8List bytes, required String fileName}) =>
      Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) =>
            ReportPdfPreviewPage(bytes: bytes, fileName: fileName),
      ));

  @override
  State<ReportPdfPreviewPage> createState() => _ReportPdfPreviewPageState();
}

class _ReportPdfPreviewPageState extends State<ReportPdfPreviewPage> {
  /// Pages drawn so far, by page index.
  final Map<int, ui.Image> _pages = <int, ui.Image>{};
  int _next = 0;

  /// True: show the "ready" card instead of the pages.
  bool _fallback = kIsWeb;

  StreamSubscription<PdfRaster>? _sub;
  Timer? _watchdog;

  @override
  void initState() {
    super.initState();
    if (!_fallback) _render();
  }

  void _giveUp() {
    _watchdog?.cancel();
    if (mounted && _pages.isEmpty) setState(() => _fallback = true);
  }

  void _render() {
    // Nothing on screen after a while: show the card, never an endless
    // spinner.
    _watchdog = Timer(const Duration(seconds: 10), () {
      if (_pages.isEmpty) {
        _sub?.cancel();
        _giveUp();
      }
    });
    try {
      // A copy: the bytes stay intact for download and share.
      _sub = Printing.raster(Uint8List.fromList(widget.bytes), dpi: 144)
          .listen(
        (PdfRaster r) async {
          final int i = _next++;
          final ui.Image img = await r.toImage();
          if (!mounted) {
            img.dispose();
            return;
          }
          _watchdog?.cancel();
          setState(() => _pages[i] = img);
        },
        onError: (Object _) => _giveUp(),
        onDone: () {
          if (_next == 0) _giveUp();
        },
        cancelOnError: true,
      );
    } catch (_) {
      _giveUp();
    }
  }

  @override
  void dispose() {
    _watchdog?.cancel();
    _sub?.cancel();
    for (final ui.Image img in _pages.values) {
      img.dispose();
    }
    super.dispose();
  }

  Future<void> _download() => downloadBytes(
      filename: widget.fileName, bytes: widget.bytes, mime: 'application/pdf');

  Future<void> _share() async {
    final NativeShareResult r = await shareNatively(
      title: widget.fileName,
      pngBytes: widget.bytes,
      filename: widget.fileName,
      mime: 'application/pdf',
    );
    // A browser that can't share files gets the file instead.
    if (r == NativeShareResult.unsupported) await _download();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;

    return Scaffold(
      backgroundColor: c.bgPage,
      appBar: AppBar(
        title: Text(l.reportPreviewTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l.reportShare,
            icon: const Icon(Icons.share_outlined),
            onPressed: _share,
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12, start: 4),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: c.income,
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
              ),
              icon: const Icon(Icons.download_rounded, size: 18),
              label: Text(l.reportDownload),
              onPressed: _download,
            ),
          ),
        ],
      ),
      body: _fallback
          ? _readyCard(l, c)
          : _pages.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : _pageList(c),
    );
  }

  Widget _pageList(DsColors c) {
    final List<int> order = _pages.keys.toList()..sort();
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: order.length,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (_, int k) {
        final ui.Image img = _pages[order[k]]!;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                      color: c.shadow,
                      blurRadius: 12,
                      offset: const Offset(0, 4)),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: AspectRatio(
                  aspectRatio: img.width / img.height,
                  child: RawImage(image: img, fit: BoxFit.contain),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _readyCard(AppLocalizations l, DsColors c) {
    final TextTheme t = Theme.of(context).textTheme;
    final String size = '${(widget.bytes.length / 1024).ceil()} KB';
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: c.income.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.picture_as_pdf_rounded,
                    size: 42, color: c.income),
              ),
              const SizedBox(height: 16),
              Text(l.reportReadyHint,
                  textAlign: TextAlign.center,
                  style: t.titleMedium?.copyWith(color: c.textPrimary)),
              const SizedBox(height: 8),
              Text('${widget.fileName} · $size',
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.ltr,
                  style: t.bodySmall?.copyWith(color: c.textMuted)),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: c.income,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.download_rounded),
                  label: Text(l.reportDownload),
                  onPressed: _download,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.share_outlined),
                  label: Text(l.reportShare),
                  onPressed: _share,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

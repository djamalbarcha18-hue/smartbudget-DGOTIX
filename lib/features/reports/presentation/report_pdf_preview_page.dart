import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/features/backup/data/file_io.dart';
import 'package:smartbudget/features/reports/data/pdf_pages/pdf_pages.dart';
import 'package:smartbudget/features/share/data/native_share.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The exported report, shown inside the app right after the export
/// animation: read it first, then download or share it from the top bar.
///
/// The pages are drawn on the device (Android / iOS) or by pdf.js bundled
/// on the site (web). If drawing fails or shows nothing in time, a "ready"
/// card with the same two buttons shows instead — never an endless spinner.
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
  /// Pages drawn so far, in order (PNG).
  final List<Uint8List> _pages = <Uint8List>[];

  /// True: show the "ready" card instead of the pages.
  bool _fallback = false;

  StreamSubscription<Uint8List>? _sub;
  Timer? _watchdog;

  @override
  void initState() {
    super.initState();
    _render();
  }

  void _giveUp() {
    _watchdog?.cancel();
    if (mounted && _pages.isEmpty) setState(() => _fallback = true);
  }

  void _render() {
    // Nothing on screen after a while: show the card, never an endless
    // spinner. The web loads pdf.js the first time, so it gets longer.
    _watchdog = Timer(Duration(seconds: kIsWeb ? 25 : 10), () {
      if (_pages.isEmpty) {
        _sub?.cancel();
        _giveUp();
      }
    });
    try {
      _sub = pdfPagesPng(widget.bytes).listen(
        (Uint8List png) {
          if (!mounted) return;
          _watchdog?.cancel();
          setState(() => _pages.add(png));
        },
        onError: (Object _) => _giveUp(),
        onDone: () {
          if (_pages.isEmpty) _giveUp();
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
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _pages.length,
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (_, int i) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              boxShadow: <BoxShadow>[
                BoxShadow(
                    color: c.shadow, blurRadius: 12, offset: const Offset(0, 4)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.memory(
                _pages[i],
                fit: BoxFit.fitWidth,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
        ),
      ),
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
                alignment: Alignment.center,
                child: const _PdfSheetIcon(),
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
                    foregroundColor: c.textPrimary,
                    side: BorderSide(color: c.borderStrong),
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

/// A drawn PDF sheet (no icon font: an icon missing from a cached font
/// would leave an empty circle).
class _PdfSheetIcon extends StatelessWidget {
  const _PdfSheetIcon();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      height: 46,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: Colors.black12),
              boxShadow: const <BoxShadow>[
                BoxShadow(color: Colors.black12, blurRadius: 4),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(6, 8, 6, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List<Widget>.generate(
                4,
                (int i) => Container(
                  margin: const EdgeInsets.only(bottom: 4),
                  height: 3,
                  width: i == 3 ? 12 : 22,
                  color: Colors.black12,
                ),
              ),
            ),
          ),
          Positioned(
            left: -6,
            bottom: 5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFE5383B),
                borderRadius: BorderRadius.circular(3),
              ),
              child: const Text(
                'PDF',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'package:smartbudget/features/reports/data/pdf_pages/pdf_pages.dart';

/// A PDF's pages drawn as pictures, one under the other: the in-app preview
/// of a sheet before it is downloaded or printed (DGOTIX Digital Store).
///
/// Uses the same renderer as the report preview ([pdfPagesPng]): on the web,
/// pdf.js bundled on the site (web/pdfjs). The printing package's own
/// PdfPreview fetches pdf.js from a CDN, which the site's
/// Content-Security-Policy blocks, so it spun forever there.
///
/// If drawing fails or shows nothing in time, a plain sheet icon shows
/// instead — never an endless spinner; the page's own buttons still work.
class PdfPagesView extends StatefulWidget {
  const PdfPagesView({super.key, required this.bytes});

  /// The PDF (built when the view opens).
  final Future<Uint8List> bytes;

  @override
  State<PdfPagesView> createState() => _PdfPagesViewState();
}

class _PdfPagesViewState extends State<PdfPagesView> {
  final List<Uint8List> _pages = <Uint8List>[];
  bool _failed = false;
  StreamSubscription<Uint8List>? _sub;
  Timer? _watchdog;

  @override
  void initState() {
    super.initState();
    _render();
  }

  void _giveUp() {
    _watchdog?.cancel();
    if (mounted && _pages.isEmpty) setState(() => _failed = true);
  }

  Future<void> _render() async {
    _watchdog = Timer(Duration(seconds: kIsWeb ? 25 : 10), () {
      if (_pages.isEmpty) {
        _sub?.cancel();
        _giveUp();
      }
    });
    try {
      final Uint8List pdf = await widget.bytes;
      if (!mounted) return;
      _sub = pdfPagesPng(pdf).listen(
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

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Center(
        child: Icon(Icons.picture_as_pdf_outlined,
            size: 64, color: Theme.of(context).colorScheme.outline),
      );
    }
    if (_pages.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _pages.length,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (_, int i) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 10,
                      offset: Offset(0, 3)),
                ],
              ),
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
}

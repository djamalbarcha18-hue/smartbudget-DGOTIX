import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/features/backup/data/file_io.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';

/// The exported report, shown inside the app right after the export
/// animation: read it first, then download or share it from the top bar.
/// No system print screen, no "complete action using".
class ReportPdfPreviewPage extends StatelessWidget {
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

  Future<void> _download() =>
      downloadBytes(filename: fileName, bytes: bytes, mime: 'application/pdf');

  Future<void> _share(String failed) async {
    try {
      await Printing.sharePdf(bytes: bytes, filename: fileName);
    } catch (_) {
      AppNotify.error(failed);
    }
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
            onPressed: () => _share(l.reportPdfFailed),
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
      body: PdfPreview(
        build: (PdfPageFormat _) async => bytes,
        useActions: false,
        allowPrinting: false,
        allowSharing: false,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        pdfFileName: fileName,
        maxPageWidth: 720,
        scrollViewDecoration: BoxDecoration(color: c.bgPage),
      ),
    );
  }
}

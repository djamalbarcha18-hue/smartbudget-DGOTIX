import 'package:flutter/material.dart';
import 'package:smartbudget/core/env/app_env.dart';
import 'package:smartbudget/features/ai/application/ai_consent.dart';
import 'package:smartbudget/features/billing/application/entitlement_controller.dart';
import 'package:smartbudget/features/billing/domain/plan.dart';
import 'package:smartbudget/features/billing/presentation/plan_labels.dart';
import 'package:smartbudget/features/billing/presentation/store_pro_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/receipts/application/receipt_scan_controller.dart';
import 'package:smartbudget/features/receipts/domain/invoice_notes.dart';
import 'package:smartbudget/features/receipts/domain/invoice_reading.dart';
import 'package:smartbudget/features/receipts/domain/receipt_ocr_engine.dart';
import 'package:smartbudget/features/receipts/domain/scanned_receipt.dart';
import 'package:smartbudget/features/receipts/presentation/invoice_review_sheet.dart';
import 'package:smartbudget/features/transactions/domain/categories.dart';
import 'package:smartbudget/features/transactions/domain/transaction.dart';
import 'package:smartbudget/features/transactions/presentation/transaction_editor_sheet.dart';
import 'package:smartbudget/features/wallets/application/wallets_controller.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';

/// "Scan receipt" action: capture → reading (with its stages on the button) →
/// the checked invoice → prefilled Add-expense sheet.
class ReceiptScanButton extends ConsumerStatefulWidget {
  const ReceiptScanButton({super.key, this.expand = false, this.onFinished});

  /// Full width (e.g. inside the Quick entry sheet).
  final bool expand;

  /// Called once the scanned expense sheet has closed (saved or not), so a
  /// sheet that opened the scan can close itself behind it.
  final VoidCallback? onFinished;

  @override
  ConsumerState<ReceiptScanButton> createState() => _ReceiptScanButtonState();
}

class _ReceiptScanButtonState extends ConsumerState<ReceiptScanButton> {
  bool _busy = false;
  ScanStage? _stage;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final String busyLabel = switch (_stage) {
      ScanStage.preparing => l.receiptStagePreparing,
      ScanStage.reading => l.receiptStageReading,
      ScanStage.checking => l.receiptStageChecking,
      null => l.receiptScanning,
    };
    return DsButton(
      label: _busy ? busyLabel : l.scanReceipt,
      icon: Icons.document_scanner_outlined,
      variant: DsButtonVariant.secondary,
      expand: widget.expand,
      onPressed: _busy ? null : _start,
    );
  }

  Future<void> _start() async {
    final ImageSource? source = await _chooseSource();
    if (source == null) return;
    await _run(source);
  }

  Future<ImageSource?> _chooseSource() {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    return showModalBottomSheet<ImageSource>(
      useRootNavigator: true,
      context: context,
      backgroundColor: c.bgElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const SizedBox(height: DsSpacing.sm),
            ListTile(
              leading: Icon(Icons.photo_camera_outlined, color: c.brand),
              title: Text(l.sourceCamera),
              onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: c.brand),
              title: Text(l.sourceGallery),
              onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
            ),
            const SizedBox(height: DsSpacing.sm),
          ],
        ),
      ),
    );
  }

  Future<void> _run(ImageSource source) async {
    final AppLocalizations l = AppLocalizations.of(context);
    final NavigatorState navigator = Navigator.of(context);
    final GoRouter router = GoRouter.of(context);
    // A cloud scan sends the photo to DGOTIX AI: asked once beforehand.
    if (ref.read(receiptScanEnabledProvider) &&
        (!await AiConsent.ensure(context, ref,
            use: AiConsentUse.receipt) || !mounted)) {
      return;
    }

    setState(() => _busy = true);
    try {
      final ReceiptScanner scanner = ref.read(receiptScannerProvider);
      final ScannedReceipt r = await scanner.scan(
        source: source,
        onStage: (ScanStage s) {
          if (mounted) setState(() => _stage = s);
        },
      );

      final InvoiceReading? invoice = r.invoice;
      if (invoice != null) {
        final bool duplicate = await scanner.isLikelyDuplicate(r);
        if (!mounted) return;
        setState(() {
          _busy = false;
          _stage = null;
        });
        final InvoiceReading? accepted = await InvoiceReviewSheet.show(
          navigator.context,
          reading: invoice,
          timings: r.timings,
          duplicate: duplicate,
          offline: !r.fromCloud,
          cloudQuotaReached: r.cloudQuotaReached,
          cloudProOnly: ref.read(effectivePlanProvider) == Plan.free,
          onUpgrade: () => router.go('/plans'),
          walletCurrency: ref.read(
              walletCurrencyProvider(ref.read(effectiveDefaultWalletProvider))),
        );
        if (accepted == null) return;
        await scanner.markAdded(r);
        if (!mounted) return;
        await TransactionEditorSheet.show(
          navigator.context,
          type: TransactionType.expense,
          prefill: TransactionDraft(
            amount: accepted.total,
            category: Catalog.expenseCategories.contains(accepted.category)
                ? accepted.category
                : null,
            date: accepted.date,
            description: accepted.supplier,
            // The products stay with the expense.
            notes: InvoiceNotes.of(accepted),
          ),
        );
        widget.onFinished?.call();
        return;
      }

      // An older scanner (total only): straight to the expense sheet.
      final TransactionDraft draft = TransactionDraft(
        amount: r.totalAmount,
        // Only prefill a category the dropdown actually offers.
        category:
            Catalog.expenseCategories.contains(r.category) ? r.category : null,
        date: r.date,
        description: r.merchantName,
      );

      if (!mounted) return;
      AppNotify.success(l.receiptScanFilled);
      await TransactionEditorSheet.show(
        navigator.context,
        type: TransactionType.expense,
        prefill: draft,
      );
      widget.onFinished?.call();
    } on ReceiptScanException catch (e) {
      if (e.code == ReceiptScanError.cancelled) return;
      // A quota wall is upgrade-only (never "use your own key").
      final bool quota = e.code == ReceiptScanError.quotaExceeded;
      // The scanner unavailable: its short cause code too (e.g. "model_400"),
      // so it can be reported and fixed — the code only: the server may add
      // the upstream model's own error text, which can name the provider,
      // the model or its address, and never belongs on screen.
      final String? code = scanCauseCode(e.detail);
      AppNotify.show(
        code == null ? _messageFor(e.code, l) : '${_messageFor(e.code, l)} ($code)',
        type: quota ? NotifyType.warning : NotifyType.error,
        action: quota
            ? NotifyAction(
                label: upgradeLabel(l, ai: true),
                onPressed: () => router.go('/plans'))
            : null,
      );
    } catch (_) {
      AppNotify.error(_messageFor(ReceiptScanError.unknown, l));
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _stage = null;
        });
      }
    }
  }

  String _messageFor(ReceiptScanError code, AppLocalizations l) {
    switch (code) {
      case ReceiptScanError.backendUnavailable:
        return l.receiptErrBackend;
      case ReceiptScanError.notSignedIn:
        return l.receiptErrSignIn;
      case ReceiptScanError.unreadable:
        return l.receiptErrUnreadable;
      case ReceiptScanError.noTotal:
        return l.receiptErrNoTotal;
      case ReceiptScanError.network:
        return l.receiptErrNetwork;
      case ReceiptScanError.rateLimited:
        return l.receiptErrRateLimited;
      case ReceiptScanError.quotaExceeded:
        // FREE has no cloud scans at all: it's a Pro feature, not a used-up
        // monthly allowance.
        return ref.read(effectivePlanProvider) == Plan.free
            ? (AppEnv.storeFreeMode
                ? '${l.upgradeLockedBody(l.featCloudOcr, 'Pro')} ${storeProWhereText(l)}'
                : l.receiptErrProOnly)
            : l.receiptErrQuota;
      case ReceiptScanError.offlineUnsupported:
        return l.receiptErrOffline;
      case ReceiptScanError.providerError:
      case ReceiptScanError.unknown:
      case ReceiptScanError.cancelled:
        return l.receiptErrGeneric;
    }
  }
}

/// The short cause code of a scanner failure ("model_400", "no_key",
/// "limit_daily"), without anything the server appended after it; null when
/// there is no code. Shown in brackets after the localized message.
String? scanCauseCode(String? detail) {
  if (detail == null) return null;
  final RegExpMatch? m = RegExp(r'^[a-z0-9_]+').firstMatch(detail.trim());
  return m?.group(0);
}

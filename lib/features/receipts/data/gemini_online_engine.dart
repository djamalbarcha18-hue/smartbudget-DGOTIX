import 'dart:convert';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:smartbudget/core/env/app_env.dart';

import 'package:smartbudget/features/receipts/domain/receipt_ocr_engine.dart';
import 'package:smartbudget/features/receipts/domain/scanned_receipt.dart';

/// Cloud OCR via the `receipt-scan` Supabase Edge Function (Gemini Flash):
/// one call per photo, which reads the header, items and totals (v2).
///
/// The image never goes to Google directly; it is proxied through the function.
/// DGOTIX is the only AI provider: the function scans with DGOTIX's server key
/// and meters every scan against the plan's cloud-OCR quota (users never bring
/// their own key). Only ever used when Supabase is configured AND a user is
/// signed in (the controller checks).
class GeminiOnlineEngine implements ReceiptOcrEngine {
  const GeminiOnlineEngine({this.timeout = defaultTimeout, this.invoke});

  /// The longest the app waits for a reading. The server gives up on the
  /// model at 30 s (and gives the scan back), so it normally answers first;
  /// this covers a connection that stalls on the way.
  static const Duration defaultTimeout = Duration(seconds: 45);

  final Duration timeout;

  /// Calls the `receipt-scan` function with this body (tests); null: the
  /// signed-in Supabase client.
  final Future<FunctionResponse> Function(Map<String, dynamic> body)? invoke;

  Future<FunctionResponse> _invoke(Map<String, dynamic> body) =>
      invoke?.call(body) ??
      (AppEnv.demoAi
          ? Future<FunctionResponse>.delayed(
              const Duration(milliseconds: 1800),
              () => FunctionResponse(status: 200, data: _demoReading))
          : Supabase.instance.client.functions
              .invoke('receipt-scan', body: body));

  static const Map<String, dynamic> _demoReading = <String, dynamic>{
    'ok': true,
    'v': 2,
    'data': <String, dynamic>{
      'sup': 'سوبرماركت النخيل',
      'inv': 'F-20481',
      'dt': '2026-12-22',
      'cur': 'DZD',
      'sym': 'DA',
      'cat': 'الطعام',
      'it': <Map<String, dynamic>>[
        <String, dynamic>{'n': 'حليب 1 لتر', 'q': '4', 'u': '120', 't': '480', 'c': 0.95},
        <String, dynamic>{'n': 'زيت 2 لتر', 'q': '1', 'u': '650', 't': '650', 'c': 0.95},
        <String, dynamic>{'n': 'سميد 5 كغ', 'q': '1', 'u': '900', 't': '900', 'c': 0.95},
        <String, dynamic>{'n': 'قهوة 250 غ', 'q': '2', 'u': '380', 't': '760', 'c': 0.95},
        <String, dynamic>{'n': 'تمر دقلة نور', 'q': '1', 'u': '1100', 't': '1100', 'c': 0.95},
      ],
      'tot': '3890',
    },
  };

  @override
  bool get isAvailable => true;

  @override
  Future<ScannedReceipt> recognize(ReceiptImage image) async {
    final bool split = image.parts.length > 1;
    final String b64 = split ? '' : base64Encode(image.bytes);

    late final FunctionResponse res;
    try {
      res = await _invoke(<String, dynamic>{
        if (split)
          // Strips of a very long receipt, read in parallel by the server.
          'images': <String>[for (final p in image.parts) base64Encode(p)]
        else
          'imageBase64': b64,
        'mimeType': image.mimeType,
        // The invoice reader: items and totals, amounts as printed.
        'v': 2,
      }).timeout(timeout);
    } on FunctionException catch (e) {
      throw _mapFunctionException(e);
    } catch (_) {
      throw const ReceiptScanException(ReceiptScanError.network);
    }

    final Object? data = res.data;
    if (data is! Map) {
      throw const ReceiptScanException(ReceiptScanError.providerError);
    }
    final Map<String, dynamic> map = data.cast<String, dynamic>();

    if (map['ok'] == true && map['v'] == 2 && map['data'] is Map) {
      // Parsed and checked by the caller (InvoiceAnalyzer).
      final Object? ms = map['ms'];
      return ScannedReceipt(
        merchantName: '',
        date: null,
        totalAmount: 0,
        currency: '',
        category: '',
        confidence: 0,
        fromCloud: true,
        raw: (map['data'] as Map).cast<String, dynamic>(),
        timings: ScanTimings(
          model: ms is Map && ms['model'] is num
              ? (ms['model'] as num).round()
              : 0,
        ),
      );
    }
    if (map['ok'] == true) {
      // A server not yet updated: total only.
      return ScannedReceipt.fromCloudJson(map);
    }
    final String? reason = map['reason']?.toString();
    if (reason == 'unreadable') {
      throw const ReceiptScanException(ReceiptScanError.unreadable);
    }
    if (reason == 'no_total') {
      throw const ReceiptScanException(ReceiptScanError.noTotal);
    }
    throw ReceiptScanException(_codeFromError(map['error']?.toString()));
  }

  ReceiptScanException _mapFunctionException(FunctionException e) {
    String? err;
    String? detail;
    final Object? details = e.details;
    if (details is Map) {
      err = details['error']?.toString();
      detail = err == 'ocr_unavailable' ? details['reason']?.toString() : null;
      // The day's cap, not the plan's: "try again later", no upgrade.
      if (err == 'quota_exceeded' && details['scope'] == 'daily') {
        err = 'rate_limited';
      }
    }
    return ReceiptScanException(_codeFromError(err),
        status: e.status, detail: detail);
  }

  ReceiptScanError _codeFromError(String? err) {
    switch (err) {
      case 'ocr_unavailable':
        return ReceiptScanError.backendUnavailable;
      case 'rate_limited':
        return ReceiptScanError.rateLimited;
      case 'timeout':
        // The model took too long: like a lost connection, read on the
        // device where possible.
        return ReceiptScanError.network;
      case 'quota_exceeded':
        return ReceiptScanError.quotaExceeded;
      case 'missing_token':
      case 'invalid_token':
        return ReceiptScanError.notSignedIn;
      case 'too_large':
        return ReceiptScanError.unreadable;
      case 'no_image':
      case 'provider_error':
      case 'empty_response':
      case 'bad_json':
        return ReceiptScanError.providerError;
      default:
        return ReceiptScanError.unknown;
    }
  }
}

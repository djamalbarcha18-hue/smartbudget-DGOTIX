import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:smartbudget/core/env/app_env.dart';

import 'package:smartbudget/features/assistant/domain/ai_conversation.dart';
import 'package:smartbudget/features/ai/application/ai_server_quota.dart';
import 'package:smartbudget/features/ai/domain/ai_errors.dart';
import 'package:smartbudget/features/ai/domain/ai_quota.dart';
import 'package:smartbudget/features/ai/domain/ai_registry.dart';

/// One answer from the DGOTIX AI gateway (server-side, keys held by the Edge
/// Function). The provider is intentionally NOT exposed.
class GatewayAnswer {
  const GatewayAnswer({
    required this.text,
    required this.model,
    required this.inputTokens,
    required this.outputTokens,
    required this.fallbackUsed,
    this.quota,
  });
  final String text;
  final String model;
  final int inputTokens;
  final int outputTokens;
  final bool fallbackUsed;

  /// The allowance after this answer, as the server counts it.
  final AiQuotaInfo? quota;
}

/// Client for the `ai-gateway` Edge Function. This is the provider-independent
/// path: the app asks DGOTIX AI, the gateway does quota → routing → provider →
/// failover server-side, so no provider key or provider logic lives in the
/// client. Available only when Supabase is configured and the user is signed in.
class AiGatewayService {
  const AiGatewayService({this.onQuota});

  /// Told the server's allowance whenever a reply carries it.
  final void Function(AiQuotaInfo quota)? onQuota;

  /// Asks only for the allowance (no model call, nothing counted). Null when
  /// the server can't say; never an error for the caller.
  Future<AiQuotaInfo?> status() async {
    if (AppEnv.demoAi) return null;
    try {
      final FunctionResponse res = await Supabase.instance.client.functions
          .invoke('ai-gateway', body: <String, dynamic>{'task': 'status'});
      final Object? data = res.data;
      if (data is! Map || data['ok'] != true) return null;
      final AiQuotaInfo? q = AiQuotaInfo.fromJson(data['quota']);
      if (q != null) onQuota?.call(q);
      return q;
    } catch (_) {
      return null;
    }
  }

  Future<GatewayAnswer> ask({
    required AiTaskType task,
    required String prompt,
    required String context,
    List<ChatMessage> history = const <ChatMessage>[],
  }) async {
    if (AppEnv.demoAi) {
      await Future<void>.delayed(const Duration(milliseconds: 2600));
      return GatewayAnswer(
          text: prompt.contains('ريال') ? _demoAnswerSar : _demoAnswer(task), model: 'demo', inputTokens: 0,
          outputTokens: 0, fallbackUsed: false);
    }
    late final FunctionResponse res;
    try {
      res = await Supabase.instance.client.functions.invoke(
        'ai-gateway',
        body: <String, dynamic>{
          'task': task.name,
          'prompt': prompt,
          'context': context,
          // Conversation memory (already trimmed by AiConversation.history);
          // the gateway re-validates and caps it server-side.
          'history': <Map<String, String>>[
            for (final ChatMessage m in history)
              <String, String>{
                'role': m.fromUser ? 'user' : 'assistant',
                'text': m.text,
              },
          ],
        },
      );
    } on FunctionException catch (e) {
      final AiFailure f = _mapFunctionError(e.status, e.details);
      if (f.quota != null) onQuota?.call(f.quota!);
      throw f;
    } catch (_) {
      throw const AiFailure(AiErrorKind.providerUnavailable);
    }

    final Object? data = res.data;
    if (data is! Map || data['ok'] != true) {
      throw const AiFailure(AiErrorKind.providerUnavailable);
    }
    final Map<String, dynamic> m = data.cast<String, dynamic>();
    final Object? usage = m['usage'];
    final Map<String, dynamic> u =
        usage is Map ? usage.cast<String, dynamic>() : <String, dynamic>{};
    final AiQuotaInfo? quota = AiQuotaInfo.fromJson(m['quota']);
    if (quota != null) onQuota?.call(quota);
    return GatewayAnswer(
      quota: quota,
      text: (m['text'] ?? '').toString(),
      model: (m['model'] ?? '').toString(),
      inputTokens: (u['input'] as num?)?.toInt() ?? 0,
      outputTokens: (u['output'] as num?)?.toInt() ?? 0,
      fallbackUsed: m['fallbackUsed'] == true,
    );
  }

  static const String _demoAnswerSar =
      'حسب مصاريفك هذا الشهر، يمكنك توفير نحو 1,000 ر.س:\n\n'
      '• **المطاعم والتوصيل (1,450 ر.س):** وجبتان أقل في الأسبوع ← توفير 400 ر.س\n'
      '• **البقالة (2,300 ر.س):** قائمة أسبوعية تخفّضها 10% ← 230 ر.س\n'
      '• **الاشتراكات (310 ر.س):** اشتراكان لا تستعملهما ← 120 ر.س\n'
      '• **ادّخر أولاً:** حوّل 250 ر.س إلى «صندوق الطوارئ» يوم الراتب\n\n'
      'بهذا تصل إلى هدفك قبل موعده بشهرين';

  static String _demoAnswer(AiTaskType task) => task.name.contains('report')
      ? 'شهر متوازن: ادّخرت 20% من دخلك. أكبر بند كان الطعام، والمطاعم أقل من الميزانية. اقتراح الشهر القادم: حوّل 5,000 د.ج إضافية إلى صندوق الطوارئ مباشرة بعد الراتب.'
      : 'حسب مصاريفك في ديسمبر، يمكنك توفير نحو 10,000 د.ج شهرياً:\n\n'
          '• **الطعام (29,220 د.ج):** قائمة مشتريات أسبوعية تخفّضه 10% ← توفير 2,900 د.ج\n'
          '• **المطاعم (4,330 د.ج):** وجبتان أقل في الشهر ← 2,100 د.ج\n'
          '• **الوقود (5,630 د.ج):** اجمع مشاويرك في رحلة واحدة ← 1,000 د.ج\n'
          '• **ادّخر أولاً:** حوّل 4,000 د.ج إلى «صندوق الطوارئ» يوم الراتب\n\n'
          'بهذا تصل إلى هدفك قبل موعده بثلاثة أشهر';

  AiFailure _mapFunctionError(int? status, Object? details) {
    final String code =
        details is Map ? (details['error']?.toString() ?? '') : '';
    // Too many questions in a short time (per-account rate limit): wait.
    if (code == 'rate_limited') {
      return const AiFailure(AiErrorKind.rateLimited);
    }
    if (code == 'quota_exceeded' || status == 429) {
      return AiFailure(AiErrorKind.quotaExceeded,
          quota:
              AiQuotaInfo.fromJson(details is Map ? details['quota'] : null));
    }
    if (code == 'missing_token' || code == 'invalid_token' || status == 401) {
      return const AiFailure(AiErrorKind.invalidApiKey);
    }
    // The gateway already hides which provider failed — surface a neutral,
    // retryable "temporarily unavailable".
    return const AiFailure(AiErrorKind.providerUnavailable);
  }
}

final aiGatewayServiceProvider = Provider<AiGatewayService>((ref) =>
    AiGatewayService(
        onQuota: (AiQuotaInfo q) =>
            ref.read(aiServerQuotaProvider.notifier).set(q)));

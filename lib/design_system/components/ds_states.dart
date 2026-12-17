import 'package:flutter/material.dart';

import 'package:smartbudget/design_system/theme/page_ink.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';

/// Consistent loading state.
class DsLoading extends StatelessWidget {
  const DsLoading({super.key, this.message});
  final String? message;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2.6, color: c.brand),
          ),
          if (message != null) ...<Widget>[
            const SizedBox(height: DsSpacing.md),
            Text(message!, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

/// Consistent empty state (used wherever no SmartBudget data is available yet —
/// preferred over fabricating placeholder numbers).
class DsEmpty extends StatelessWidget {
  const DsEmpty({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.action,
    this.art,
  });

  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;

  /// A picture in place of [icon] (e.g. the DGOTIX owl).
  final Widget? art;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DsSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            art ??
                Icon(icon,
                    size: 40, color: context.inkAccent.withValues(alpha: 0.6)),
            const SizedBox(height: DsSpacing.md),
            Text(title,
                style: t.titleMedium?.copyWith(color: context.inkPrimary),
                textAlign: TextAlign.center),
            if (message != null) ...<Widget>[
              const SizedBox(height: DsSpacing.xs),
              Text(
                message!,
                style: t.bodySmall?.copyWith(color: context.inkMuted),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...<Widget>[
              const SizedBox(height: DsSpacing.lg),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Consistent error state.
class DsError extends StatelessWidget {
  const DsError({super.key, required this.message, this.onRetry, this.retryLabel});
  final String message;
  final VoidCallback? onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    final DsColors c = context.dsColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DsSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.error_outline_rounded, size: 40, color: c.expense),
            const SizedBox(height: DsSpacing.md),
            Text(
              message,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: context.inkPrimary),
              textAlign: TextAlign.center,
            ),
            if (onRetry != null) ...<Widget>[
              const SizedBox(height: DsSpacing.lg),
              TextButton(
                onPressed: onRetry,
                child: Text(retryLabel ?? 'Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

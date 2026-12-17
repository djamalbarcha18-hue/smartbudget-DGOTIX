import 'package:flutter/material.dart';

import 'package:smartbudget/design_system/notifications/app_notify.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';

/// Soft, warm colours for each kind of notification: calm tints rather than
/// loud blocks of colour, tuned separately for dark and light themes so the
/// words stay easy to read in both.
@immutable
class NotifyPalette {
  const NotifyPalette({
    required this.accent,
    required this.background,
    required this.border,
    required this.iconBackground,
    required this.text,
    required this.subtle,
  });

  /// The kind's colour (icon, button).
  final Color accent;

  /// The card, a light wash of [accent] over the theme's raised surface.
  final Color background;
  final Color border;
  final Color iconBackground;
  final Color text;
  final Color subtle;

  static Color _accent(NotifyType type, bool dark) => switch (type) {
        // Mint, coral, honey and a quiet blue: warm and clear, never harsh.
        NotifyType.success =>
          dark ? const Color(0xFF6CCFA8) : const Color(0xFF2E9873),
        NotifyType.error =>
          dark ? const Color(0xFFF2928A) : const Color(0xFFCF5A4E),
        NotifyType.warning =>
          dark ? const Color(0xFFF3C47A) : const Color(0xFFBF8420),
        NotifyType.info =>
          dark ? const Color(0xFF8DBAF5) : const Color(0xFF3A7BD5),
      };

  /// The theme's colours (the classic set when a screen has none).
  static DsColors _colors(BuildContext context, bool dark) =>
      Theme.of(context).extension<DsColors>() ??
      (dark ? DsColors.dark : DsColors.light);

  static NotifyPalette of(BuildContext context, NotifyType type) {
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final DsColors c = _colors(context, dark);
    // Emerald Night speaks in its own colours; other themes keep the shared
    // set.
    final Color accent = c.brand == DsColors.emerald.brand
        ? switch (type) {
            NotifyType.success => c.income,
            NotifyType.error => c.expense,
            NotifyType.warning => c.warning,
            NotifyType.info => c.saving,
          }
        : _accent(type, dark);
    final Color base = dark ? c.surface : c.bgElevated;
    return NotifyPalette(
      accent: accent,
      background:
          Color.alphaBlend(accent.withValues(alpha: dark ? 0.09 : 0.06), base),
      border: accent.withValues(alpha: dark ? 0.24 : 0.22),
      iconBackground: accent.withValues(alpha: dark ? 0.16 : 0.12),
      text: c.textPrimary,
      subtle: c.textMuted,
    );
  }
}

/// The notification itself: a small rounded card with the kind's icon, the
/// message, an optional button and a close button. Direction (RTL/LTR) comes
/// from the app's language.
class AppNotificationCard extends StatelessWidget {
  const AppNotificationCard({
    super.key,
    required this.notification,
    required this.onClose,
  });

  final AppNotification notification;
  final VoidCallback onClose;

  static IconData iconFor(NotifyType type) => switch (type) {
        NotifyType.success => Icons.check_circle_outline_rounded,
        NotifyType.error => Icons.error_outline_rounded,
        NotifyType.warning => Icons.warning_amber_rounded,
        NotifyType.info => Icons.info_outline_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final NotifyPalette p = NotifyPalette.of(context, notification.type);
    final DsColors c = NotifyPalette._colors(
        context, Theme.of(context).brightness == Brightness.dark);
    final TextTheme t = Theme.of(context).textTheme;
    final MaterialLocalizations ml = MaterialLocalizations.of(context);
    final NotifyAction? action = notification.action;
    const BorderRadius radius = BorderRadius.all(Radius.circular(18));

    return Semantics(
      container: true,
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: c.shadow.withValues(alpha: c.shadow.a * 0.7),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: p.background,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: p.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
                DsSpacing.md, 10, DsSpacing.xs, 10),
            child: Row(
              children: <Widget>[
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: p.iconBackground,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(iconFor(notification.type),
                      size: 19, color: p.accent),
                ),
                const SizedBox(width: DsSpacing.md),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (notification.title != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            notification.title!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.titleSmall?.copyWith(
                                color: p.text, fontWeight: FontWeight.w700),
                          ),
                        ),
                      Text(
                        notification.message,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: (notification.title == null
                                ? t.bodyMedium?.copyWith(
                                    color: p.text,
                                    fontWeight: FontWeight.w500)
                                : t.bodySmall?.copyWith(color: p.subtle))
                            ?.copyWith(height: 1.35),
                      ),
                    ],
                  ),
                ),
                if (action != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                        start: DsSpacing.xs),
                    child: TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: p.accent,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                            horizontal: DsSpacing.sm),
                        textStyle: t.labelLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      onPressed: () {
                        onClose();
                        action.onPressed();
                      },
                      child: Text(action.label),
                    ),
                  ),
                // No IconButton: its tooltip needs an Overlay, and the
                // host sits above the app's Navigator.
                Semantics(
                  button: true,
                  label: ml.closeButtonLabel,
                  child: InkResponse(
                    onTap: onClose,
                    radius: 20,
                    child: Padding(
                      padding: const EdgeInsets.all(DsSpacing.sm + 2),
                      child: Icon(Icons.close_rounded,
                          size: 17, color: p.subtle),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

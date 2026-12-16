import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:smartbudget/design_system/components/ds_button.dart';
import 'package:smartbudget/design_system/components/latin_digits_formatter.dart';
import 'package:smartbudget/design_system/tokens/ds_colors.dart';
import 'package:smartbudget/design_system/tokens/ds_spacing.dart';
import 'package:smartbudget/features/auth/data/mfa_service.dart';
import 'package:smartbudget/l10n/gen/app_localizations.dart';
import 'package:smartbudget/design_system/notifications/app_notify.dart';

/// Settings: optional two-step verification (a code from an authenticator
/// app at each new sign-in). Turning it on adds the app, checks one code,
/// then it is on; turning it off asks first.
class MfaSection extends ConsumerStatefulWidget {
  const MfaSection({super.key});

  @override
  ConsumerState<MfaSection> createState() => _MfaSectionState();
}

class _MfaSectionState extends ConsumerState<MfaSection> {
  /// The verified authenticator, or null (off). Loading: [_loading].
  String? _factor;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final String? f = await ref.read(mfaServiceProvider).verifiedFactorId();
      if (mounted) setState(() => _factor = f);
    } catch (_) {
      // Offline: shown as off; trying to turn it on says why.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _turnOn() async {
    final AppLocalizations l = AppLocalizations.of(context);
    setState(() => _busy = true);
    MfaEnrollment? e;
    try {
      e = await ref.read(mfaServiceProvider).enroll();
    } catch (_) {
      AppNotify.error(l.authErrNetwork);
    }
    if (mounted) setState(() => _busy = false);
    if (e == null || !mounted) return;
    final MfaEnrollment setup = e;
    final bool? done = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _SetupDialog(enrollment: setup),
    );
    if (done == true) {
      AppNotify.success(l.mfaEnabled);
      // Other devices signed in with the password only are signed out, so
      // each one asks for the code at its next sign-in.
      try {
        await ref.read(mfaServiceProvider).signOutOthers();
      } catch (_) {
        // Their sessions are refused by the database anyway.
      }
      await _load();
    }
  }

  Future<void> _turnOff() async {
    final AppLocalizations l = AppLocalizations.of(context);
    final String? factor = _factor;
    if (factor == null) return;
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l.mfaTurnOff),
        content: Text(l.mfaTurnOffBody),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l.cancel)),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l.mfaTurnOff)),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(mfaServiceProvider).unenroll(factor);
      if (mounted) setState(() => _factor = null);
    } catch (_) {
      AppNotify.error(l.authErrNetwork);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(DsSpacing.md),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    final bool on = _factor != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l.mfaBody, style: t.bodySmall?.copyWith(color: c.textMuted)),
        if (on) ...<Widget>[
          const SizedBox(height: DsSpacing.sm),
          Row(
            children: <Widget>[
              Icon(Icons.verified_user_rounded, size: 18, color: c.income),
              const SizedBox(width: DsSpacing.xs),
              Expanded(
                child: Text(l.mfaEnabled,
                    style: t.labelLarge?.copyWith(
                        color: c.income, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ],
        const SizedBox(height: DsSpacing.md),
        DsButton(
          label: on ? l.mfaTurnOff : l.mfaTurnOn,
          variant: on ? DsButtonVariant.secondary : DsButtonVariant.primary,
          expand: true,
          onPressed: _busy ? null : (on ? _turnOff : _turnOn),
        ),
      ],
    );
  }
}

/// Adding SmartBudget to the authenticator app, then one code to finish.
class _SetupDialog extends ConsumerStatefulWidget {
  const _SetupDialog({required this.enrollment});
  final MfaEnrollment enrollment;

  @override
  ConsumerState<_SetupDialog> createState() => _SetupDialogState();
}

class _SetupDialogState extends ConsumerState<_SetupDialog> {
  final TextEditingController _code = TextEditingController();
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (mounted) setState(() {});
    });
  }
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final AppLocalizations l = AppLocalizations.of(context);
    if (_code.text.trim().length != 6) {
      setState(() => _error = l.mfaWrongCode);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(mfaServiceProvider)
          .verify(widget.enrollment.factorId, _code.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) setState(() => _error = l.mfaWrongCode);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The code copied from the authenticator app (spaces dropped).
  Future<void> _paste() async {
    ClipboardData? d;
    try {
      d = await Clipboard.getData(Clipboard.kTextPlain);
    } catch (_) {
      return; // The browser refused: a long press in the field still pastes.
    }
    final String digits = (d?.text ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty || !mounted) return;
    final String code = digits.length > 6 ? digits.substring(0, 6) : digits;
    setState(() {
      _code.text = code;
      _error = null;
    });
    if (code.length == 6) await _verify();
  }

  Future<void> _cancel() async {
    // The unfinished setup is dropped, so nothing is left half on.
    try {
      await ref.read(mfaServiceProvider).unenroll(widget.enrollment.factorId);
    } catch (_) {
      // Dropped at the next setup anyway.
    }
    if (mounted) Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final DsColors c = context.dsColors;
    final TextTheme t = Theme.of(context).textTheme;
    final MfaEnrollment e = widget.enrollment;
    // While the code is typed only the field stays, so the keyboard never
    // pushes it out of sight (focus, not the keyboard inset: a phone browser
    // shrinks the page instead of reporting an inset).
    final bool typing =
        _focus.hasFocus || MediaQuery.viewInsetsOf(context).bottom > 0;
    return AlertDialog(
      title: Text(l.mfaTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (!typing) ...<Widget>[
              Text(l.mfaSetupBody, style: t.bodyMedium),
              const SizedBox(height: DsSpacing.md),
              OutlinedButton.icon(
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(l.mfaOpenApp),
                onPressed: () => launchUrl(Uri.parse(e.uri),
                    mode: LaunchMode.externalApplication),
              ),
              TextButton.icon(
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: Text(l.mfaCopyKey),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: e.secret));
                  AppNotify.success(l.lockRecoveryCopied);
                },
              ),
              const SizedBox(height: DsSpacing.sm),
            ],
            TextField(
              controller: _code,
              focusNode: _focus,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              autofillHints: const <String>[AutofillHints.oneTimeCode],
              inputFormatters: <TextInputFormatter>[
                ...LatinDigitsFormatter.only,
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              decoration: InputDecoration(
                hintText: l.mfaCodeHint,
                errorText: _error,
                suffixIcon: IconButton(
                  icon: const Icon(Icons.content_paste_rounded),
                  onPressed: _paste,
                ),
              ),
              onSubmitted: (_) => _verify(),
            ),
            if (!typing) ...<Widget>[
              const SizedBox(height: DsSpacing.md),
              // For adding it from a second device.
              Center(
                child: Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(DsSpacing.sm),
                  child: SvgPicture.string(e.qrSvg, width: 140, height: 140),
                ),
              ),
              const SizedBox(height: DsSpacing.xs),
              Directionality(
                textDirection: TextDirection.ltr,
                child: SelectableText(e.secret,
                    textAlign: TextAlign.center,
                    style: t.bodySmall?.copyWith(
                        fontFamily: 'monospace', color: c.textMuted)),
              ),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
            onPressed: _busy ? null : _cancel, child: Text(l.cancel)),
        FilledButton(
            onPressed: _busy ? null : _verify, child: Text(l.mfaVerify)),
      ],
    );
  }
}

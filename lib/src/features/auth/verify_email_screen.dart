import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muno/src/core/core.dart';

/// Shown after email/password registration (and for any signed-in but
/// unverified email/password user). The user must open the one-time
/// verification link sent by Firebase; once verified we go straight to the
/// dashboard (no login form).
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  Timer? _pollTimer;
  Timer? _cooldownTimer;
  bool _checking = false;
  bool _resending = false;
  int _cooldown = 0;

  String get _email => firebase_auth.FirebaseAuth.instance.currentUser?.email ?? '-';

  @override
  void initState() {
    super.initState();
    // Auto-detect verification so the user lands on dashboard right after
    // clicking the link, without pressing anything.
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) => _checkVerified(silent: true));
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldown = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _cooldown--);
      if (_cooldown <= 0) timer.cancel();
    });
  }

  Future<void> _checkVerified({bool silent = false}) async {
    if (_checking) return;
    if (!silent) setState(() => _checking = true);
    try {
      final verified = await ref.read(authProvider.notifier).reloadEmailVerified();
      if (!mounted) return;
      if (verified) {
        _pollTimer?.cancel();
        // Router redirect allows /home once the live user is verified.
        context.go('/home');
      } else if (!silent) {
        AppSnackbar.showError(context, AppLocalizations.of(context).verifyEmailNotYet);
      }
    } catch (_) {
      if (!mounted || silent) return;
      AppSnackbar.showError(context, AppLocalizations.of(context).verifyEmailNotYet);
    } finally {
      if (mounted && !silent) setState(() => _checking = false);
    }
  }

  Future<void> _resend() async {
    if (_resending || _cooldown > 0) return;
    setState(() => _resending = true);
    try {
      await ref.read(authProvider.notifier).sendEmailVerification();
      if (!mounted) return;
      _startCooldown();
      AppSnackbar.showSuccess(context, AppLocalizations.of(context).verifyEmailSent);
    } catch (e) {
      if (!mounted) return;
      AppSnackbar.showError(context, e is AuthException ? e.message : e.toString());
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  Future<void> _useAnotherEmail() async {
    _pollTimer?.cancel();
    await ref.read(authProvider.notifier).logout();
    if (mounted) context.go('/register');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);

    return MunoScaffold(
      bar: MunoTopBar(title: l10n.verifyEmailTitle),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          MunoCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(color: c.blueSoft, shape: BoxShape.circle),
                  child: Icon(Icons.mark_email_unread_rounded, size: 32, color: c.blue),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.verifyEmailHeading,
                  textAlign: TextAlign.center,
                  style: munoHeadline(22, c.onSurface),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.verifyEmailSubtitle,
                  textAlign: TextAlign.center,
                  style: munoBody(13, c.onSurfaceVariant),
                ),
                const SizedBox(height: 6),
                Text(
                  _email,
                  textAlign: TextAlign.center,
                  style: munoBody(14, c.blue, weight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.verifyEmailInstruction,
                  textAlign: TextAlign.center,
                  style: munoBody(13, c.onSurfaceVariant),
                ),
                const SizedBox(height: 24),
                MunoPrimaryButton(
                  label: _checking ? l10n.verifyEmailChecking : l10n.verifyEmailIHaveVerified,
                  onPressed: (_checking || _resending) ? null : () => _checkVerified(),
                  loading: _checking,
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: (_resending || _cooldown > 0 || _checking) ? null : _resend,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: c.blue,
                    side: BorderSide(color: c.border),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(MunoSizes.radiusPill)),
                  ),
                  child: Text(
                    _cooldown > 0 ? '${l10n.verifyEmailResend} ($_cooldown s)' : l10n.verifyEmailResend,
                    style: munoBody(14, _cooldown > 0 || _resending ? c.onSurfaceVariant : c.blue, weight: FontWeight.w600),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _checking ? null : _useAnotherEmail,
                  child: Text(l10n.verifyEmailUseAnother, style: munoBody(13, c.onSurfaceVariant, weight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

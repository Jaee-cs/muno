import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muno/src/core/core.dart';

/// Password recovery page opened from the login screen.
///
/// Sends a secure, server-generated reset link to the registered email
/// (Firebase Auth backend). The link expires and can only be used once; the
/// new password is never stored on the device.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  bool _isSending = false;
  bool _sent = false;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _emailController.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _cooldown--);
      if (_cooldown <= 0) timer.cancel();
    });
  }

  Future<void> _send() async {
    if (_isSending || _cooldown > 0) return;
    if (!_formKey.currentState!.validate()) return;

    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _isSending = true);
    try {
      await ref.read(authRepositoryProvider).sendPasswordResetEmail(_emailController.text);
      if (!mounted) return;
      setState(() => _sent = true);
      _startCooldown();
      AppSnackbar.showSuccess(context, l10n.resetPasswordSent);
    } catch (e) {
      if (mounted) {
        AppSnackbar.showError(context, e is AuthException ? e.message : e.toString());
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);

    return MunoScaffold(
      bar: MunoTopBar(title: l10n.forgotPasswordPageTitle, showBack: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          MunoCard(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.lock_reset_rounded, size: 44, color: c.blue),
                  const SizedBox(height: 12),
                  Text(
                    l10n.forgotPasswordPageTitle,
                    textAlign: TextAlign.center,
                    style: munoHeadline(20, c.onSurface),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.forgotPasswordSubtitle,
                    textAlign: TextAlign.center,
                    style: munoBody(13, c.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    enabled: !_sent,
                    style: munoBody(15, c.onSurface),
                    onFieldSubmitted: (_) => _send(),
                    decoration: munoInputDecoration(
                      context,
                      hint: l10n.emailPlaceholder,
                      prefixIcon: Icon(Icons.alternate_email_rounded, color: c.outline),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return l10n.emailRequired;
                      if (!value.contains('@') || !value.contains('.')) return l10n.emailInvalid;
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  if (!_sent)
                    MunoPrimaryButton(
                      label: l10n.sendResetLink,
                      icon: Icons.send_rounded,
                      loading: _isSending,
                      onPressed: _send,
                    )
                  else ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: c.greenSoft,
                        borderRadius: BorderRadius.circular(MunoSizes.radiusRow),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.mark_email_read_rounded, size: 20, color: c.green),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.resetLinkSentTitle,
                                  style: munoBody(13, c.onSurface, weight: FontWeight.w700),
                                ),
                                const SizedBox(height: 2),
                                Text(l10n.resetLinkSentBody, style: munoBody(12, c.onSurfaceVariant)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    MunoPrimaryButton(
                      label: _cooldown > 0 ? l10n.waitSeconds(_cooldown) : l10n.resend,
                      icon: Icons.refresh_rounded,
                      loading: _isSending,
                      onPressed: _cooldown > 0 ? null : _send,
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => context.go('/login'),
                    child: Text(
                      l10n.backToLogin,
                      style: munoBody(13, c.blue, weight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.shield_outlined, size: 14, color: c.outline),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(l10n.otpNotSupportedNote, style: munoBody(11, c.outline)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

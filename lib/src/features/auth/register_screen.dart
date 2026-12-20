import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muno/src/core/core.dart';

/// Register screen.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  bool _isGoogleLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    final l10n = AppLocalizations.of(context);
    setState(() => _isLoading = true);
    try {
      await ref.read(authProvider.notifier).register(
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
      if (mounted) {
        AppSnackbar.showSuccess(context, l10n.verifyEmailSent);
        context.go('/verify-email');
      }
    } catch (e) {
      if (!mounted) return;
      if (e is AuthException && e.emailInUse) {
        // One email = one account: guide the user to the existing account.
        AppSnackbar.showError(context, e.message);
        context.go('/login');
        return;
      }
      AppSnackbar.showError(context, e is AuthException ? e.message : e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogle() async {
    FocusScope.of(context).unfocus();
    setState(() => _isGoogleLoading = true);
    try {
      await ref.read(authProvider.notifier).loginWithGoogle();
      // Navigation is handled by the router redirect.
    } catch (e) {
      if (!mounted) return;
      if (e is AuthException && e.cancelled) return;
      if (e is AuthException && e.emailInUse) {
        AppSnackbar.showError(context, e.message);
        context.go('/login');
        return;
      }
      AppSnackbar.showError(
        context,
        e is AuthException
            ? e.message
            : AppLocalizations.of(context).googleSignInFailed,
      );
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  Widget _buildDivider(MunoColors c, AppLocalizations l10n) {
    return Row(
      children: [
        Expanded(child: Container(height: 2, color: c.surfaceHigh)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            l10n.orSignInWith.toUpperCase(),
            style: munoBody(11, c.onSurfaceVariant, weight: FontWeight.w600)
                .copyWith(letterSpacing: 0.8),
          ),
        ),
        Expanded(child: Container(height: 2, color: c.surfaceHigh)),
      ],
    );
  }

  Widget _buildGoogleButton(MunoColors c, AppLocalizations l10n) {
    return SizedBox(
      height: 54,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isGoogleLoading ? null : _handleGoogle,
          borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
          child: Ink(
            decoration: BoxDecoration(
              color: c.card,
              border: Border.all(color: c.border, width: 1.4),
              borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
            ),
            child: Center(
              child: _isGoogleLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        valueColor: AlwaysStoppedAnimation(c.blue),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const _GoogleLogo(size: 20),
                        const SizedBox(width: 12),
                        Text(
                          l10n.continueWithGoogle,
                          style: munoBody(14, c.onSurface, weight: FontWeight.w700),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MunoAuthHeader(subtitle: l10n.registerSubtitle),
                  const SizedBox(height: 24),
                  MunoCard(
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.signUp,
                            style: munoHeadline(20, c.onSurface),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 20),
                          TextFormField(
                            controller: _nameController,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.words,
                            style: munoBody(15, c.onSurface),
                            decoration: munoInputDecoration(
                              context,
                              hint: l10n.yourName,
                              prefixIcon: Icon(Icons.person_outline_rounded, color: c.outline),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) return l10n.nameRequired;
                              if (value.trim().length < AppConstants.minNameLength) {
                                return l10n.nameMin(AppConstants.minNameLength);
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            style: munoBody(15, c.onSurface),
                            decoration: munoInputDecoration(
                              context,
                              hint: l10n.emailHint,
                              prefixIcon: Icon(Icons.email_outlined, color: c.outline),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) return l10n.emailRequired;
                              if (!value.contains('@') || !value.contains('.')) return l10n.emailInvalid;
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.next,
                            style: munoBody(15, c.onSurface),
                            decoration: munoInputDecoration(
                              context,
                              hint: l10n.passwordMinHint(AppConstants.minPasswordLength),
                              prefixIcon: Icon(Icons.lock_outline_rounded, color: c.outline),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                  color: c.outline,
                                  size: 20,
                                ),
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) return l10n.passwordRequired;
                              if (value.length < AppConstants.minPasswordLength) {
                                return l10n.passwordMin(AppConstants.minPasswordLength);
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _confirmPasswordController,
                            obscureText: _obscureConfirm,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _handleRegister(),
                            style: munoBody(15, c.onSurface),
                            decoration: munoInputDecoration(
                              context,
                              hint: l10n.confirmPassword,
                              prefixIcon: Icon(Icons.lock_reset_rounded, color: c.outline),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                  color: c.outline,
                                  size: 20,
                                ),
                                onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) return l10n.confirmPasswordRequired;
                              if (value != _passwordController.text) return l10n.passwordMismatch;
                              return null;
                            },
                          ),
                          const SizedBox(height: 22),
                          MunoPrimaryButton(
                            label: l10n.signUp,
                            loading: _isLoading,
                            onPressed: _handleRegister,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildDivider(c, l10n),
                  const SizedBox(height: 16),
                  _buildGoogleButton(c, l10n),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(l10n.haveAccount, style: munoBody(13, c.onSurfaceVariant)),
                      TextButton(
                        onPressed: () => context.go('/login'),
                        child: Text(
                          l10n.signIn,
                          style: munoBody(13, c.blue, weight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The four-colour Google "G", drawn without an external SVG dependency.
class _GoogleLogo extends StatelessWidget {
  final double size;

  const _GoogleLogo({this.size = 20});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width / 24.0;
    final Offset center = Offset(12 * s, 12 * s);
    final double radius = 8.2 * s;
    final double strokeW = 4.6 * s;
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.butt;

    void arc(Color color, double startDeg, double sweepDeg) {
      paint.color = color;
      canvas.drawArc(
        rect,
        startDeg * math.pi / 180.0,
        sweepDeg * math.pi / 180.0,
        false,
        paint,
      );
    }

    arc(const Color(0xFF4285F4), 300, 60);
    arc(const Color(0xFF34A853), 0, 100);
    arc(const Color(0xFFFBBC05), 100, 110);
    arc(const Color(0xFFEA4335), 210, 90);

    final Paint bar = Paint()..color = const Color(0xFF4285F4);
    final double barH = strokeW;
    canvas.drawRect(
      Rect.fromLTRB(
        center.dx - 0.5 * s,
        center.dy - barH / 2,
        center.dx + radius + strokeW / 2,
        center.dy + barH / 2,
      ),
      bar,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
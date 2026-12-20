import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muno/src/core/core.dart';

/// Login screen — matches the "aesthetic pastel violet" reference design.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _isLoading = false;
  bool _isGoogleLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    setState(() => _isLoading = true);
    try {
      await ref.read(authProvider.notifier).login(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            rememberMe: _rememberMe,
          );
      // Navigation is handled by the router redirect.
    } catch (e) {
      if (mounted) {
        AppSnackbar.showError(
          context,
          e is AuthException ? e.message : e.toString(),
        );
      }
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
      // A cancelled popup is not an error worth surfacing.
      if (e is AuthException && e.cancelled) return;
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

  void _handleForgotPassword() {
    context.go('/forgot-password');
  }

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, c, l10n),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 6, 24, 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildBranding(c, l10n),
                        const SizedBox(height: 24),
                        _buildFormCard(context, c, l10n),
                        const SizedBox(height: 22),
                        _buildDivider(c, l10n),
                        const SizedBox(height: 18),
                        _buildGoogleButton(c, l10n),
                        const SizedBox(height: 22),
                        _buildRegisterRow(context, c, l10n),
                        const SizedBox(height: 16),
                        Center(
                          child: Text(
                            l10n.brandFooter,
                            style: munoBody(11, c.outline),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, MunoColors c, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
      child: Row(
        children: [
          if (context.canPop())
            IconButton(
              onPressed: () => context.pop(),
              icon: Icon(Icons.arrow_back_rounded, color: c.onSurfaceVariant),
            )
          else
            const SizedBox(width: 4),
          const MunoLogoMark(size: 28),
          const SizedBox(width: 8),
          Text(l10n.loginTitle, style: munoHeadline(18, c.onSurface)),
          const Spacer(),
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: c.ink, shape: BoxShape.circle),
            child: const Icon(Icons.person_rounded, color: Colors.white, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildBranding(MunoColors c, AppLocalizations l10n) {
    return Column(
      children: [
        SizedBox(
          width: 88,
          height: 88,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: c.shadow,
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Image.asset(
                    'assets/images/muno_app_icon.png',
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    semanticLabel: 'Muno',
                  ),
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: c.ink,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.background, width: 2),
                  ),
                  child: const Icon(Icons.auto_awesome_rounded,
                      color: Colors.white, size: 14),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: c.blueSoft,
            borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.waving_hand_rounded, color: c.blue, size: 15),
              const SizedBox(width: 7),
              Text(
                l10n.loginGreetingPill,
                style: munoBody(12, c.blue, weight: FontWeight.w700),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          l10n.loginHeadline,
          style: munoHeadline(26, c.onSurface),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: Text(
            l10n.loginSubtitle,
            style: munoBody(14, c.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _buildFormCard(BuildContext context, MunoColors c, AppLocalizations l10n) {
    return MunoCard(
      radius: 24,
      padding: const EdgeInsets.all(22),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _fieldLabel(c, l10n.emailLabel),
            const SizedBox(height: 8),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              style: munoBody(15, c.onSurface),
              onChanged: (_) => setState(() {}),
              decoration: munoSoftInputDecoration(
                context,
                hint: l10n.emailPlaceholder,
                prefixIcon:
                    Icon(Icons.alternate_email_rounded, color: c.blue, size: 20),
                suffixIcon: _emailController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: Icon(Icons.close_rounded,
                            color: c.onSurfaceVariant, size: 16),
                        onPressed: () => setState(() => _emailController.clear()),
                        style: IconButton.styleFrom(
                          backgroundColor: c.surfaceHigh,
                          minimumSize: const Size(28, 28),
                          padding: EdgeInsets.zero,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) return l10n.emailRequired;
                if (!value.contains('@') || !value.contains('.')) {
                  return l10n.emailInvalid;
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            _fieldLabel(c, l10n.passwordLabel),
            const SizedBox(height: 8),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _handleLogin(),
              style: munoBody(15, c.onSurface),
              decoration: munoSoftInputDecoration(
                context,
                hint: l10n.passwordPlaceholder,
                prefixIcon: Icon(Icons.lock_outline_rounded, color: c.blue, size: 20),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: c.outline,
                    size: 20,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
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
            const SizedBox(height: 6),
            Row(
              children: [
                GestureDetector(
                  onTap: () => setState(() => _rememberMe = !_rememberMe),
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: _rememberMe ? c.ink : c.surfaceHigh,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: _rememberMe
                            ? const Icon(Icons.check_rounded,
                                color: Colors.white, size: 14)
                            : null,
                      ),
                      const SizedBox(width: 9),
                      Text(
                        l10n.rememberMe,
                        style: munoBody(13, c.onSurface,
                            weight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: _handleForgotPassword,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    l10n.forgotPassword,
                    style: munoBody(13, c.blue, weight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            MunoPrimaryButton(
              label: l10n.loginNow,
              trailingIcon: Icons.arrow_forward_rounded,
              loading: _isLoading,
              onPressed: _handleLogin,
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldLabel(MunoColors c, String text) => Text(
        text,
        style: munoBody(13, c.onSurface, weight: FontWeight.w600),
      );

  Widget _buildDivider(MunoColors c, AppLocalizations l10n) {
    return Row(
      children: [
        Expanded(child: Container(height: 2, color: c.surfaceHigh)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Container(
            color: c.background,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l10n.orSignInWith.toUpperCase(),
              style: munoBody(11, c.onSurfaceVariant, weight: FontWeight.w600)
                  .copyWith(letterSpacing: 0.8),
            ),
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

  Widget _buildRegisterRow(
      BuildContext context, MunoColors c, AppLocalizations l10n) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(l10n.noAccountMuno, style: munoBody(13, c.onSurfaceVariant)),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () => context.go('/register'),
          child: Text(
            l10n.registerNow,
            style: munoBody(13, c.blue, weight: FontWeight.w800).copyWith(
              decoration: TextDecoration.underline,
              decorationColor: c.blue,
            ),
          ),
        ),
      ],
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

    // Screen angles: 0 = right (3 o'clock), clockwise positive.
    arc(const Color(0xFF4285F4), 300, 60); // blue — upper right / right
    arc(const Color(0xFF34A853), 0, 100); // green — bottom right
    arc(const Color(0xFFFBBC05), 100, 110); // yellow — bottom left
    arc(const Color(0xFFEA4335), 210, 90); // red — top left / top

    // The blue cross-bar that turns the ring into a "G".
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

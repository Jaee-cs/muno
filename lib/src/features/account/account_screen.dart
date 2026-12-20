import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:muno/src/core/core.dart';

/// Account settings page: personal information (name, email) and security
/// (password). Credential changes are executed by Firebase Auth (backend);
/// nothing sensitive is stored on the device.
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  Future<void> _editName(UserProfile profile) async {
    final l10n = AppLocalizations.of(context);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(initial: profile.name),
    );
    if (name == null || !mounted) return;

    try {
      await ref.read(profileProvider.notifier).updateName(name);
      await ref.read(authRepositoryProvider).updateDisplayName(name);
      if (mounted) AppSnackbar.showSuccess(context, l10n.nameSaved);
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e.toString());
    }
  }

  Future<void> _changeEmail(UserProfile profile) async {
    final l10n = AppLocalizations.of(context);
    final auth = ref.read(authRepositoryProvider);

    final newEmail = await showDialog<String>(
      context: context,
      builder: (_) => _EmailDialog(currentEmail: profile.email),
    );
    if (newEmail == null || !mounted) return;

    try {
      // Verify identity first when the account has a password.
      if (auth.hasPasswordProvider) {
        final password = await showDialog<String>(
          context: context,
          builder: (_) => const _PasswordVerifyDialog(),
        );
        if (password == null || !mounted) return;
        await auth.reauthenticateWithPassword(password);
        if (!mounted) return;
      }
      await auth.requestEmailChange(newEmail);
      if (mounted) AppSnackbar.showSuccess(context, l10n.emailVerificationSent);
    } catch (e) {
      if (mounted) {
        AppSnackbar.showError(context, e is AuthException ? e.message : e.toString());
      }
    }
  }

  Future<void> _changePassword() async {
    final l10n = AppLocalizations.of(context);
    final auth = ref.read(authRepositoryProvider);

    if (!auth.hasPasswordProvider) {
      final currentEmail = auth.currentEmail;
      final send = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: _dialogCard(
            dialogContext,
            title: l10n.changePassword,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.googleAccountNoPassword, style: munoBody(13, MunoColors.of(dialogContext).onSurfaceVariant)),
                const SizedBox(height: 16),
                MunoPrimaryButton(
                  label: l10n.sendResetLink,
                  icon: Icons.send_rounded,
                  onPressed: currentEmail == null ? null : () => Navigator.of(dialogContext).pop(true),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(l10n.cancel),
                ),
              ],
            ),
          ),
        ),
      );
      if (send == true && currentEmail != null && mounted) {
        try {
          await auth.sendPasswordResetEmail(currentEmail);
          if (mounted) AppSnackbar.showSuccess(context, l10n.resetPasswordSent);
        } catch (e) {
          if (mounted) {
            AppSnackbar.showError(context, e is AuthException ? e.message : e.toString());
          }
        }
      }
      return;
    }

    final result = await showDialog<({String current, String next})>(
      context: context,
      builder: (_) => const _ChangePasswordDialog(),
    );
    if (result == null || !mounted) return;

    try {
      await auth.changePassword(currentPassword: result.current, newPassword: result.next);
      if (mounted) AppSnackbar.showSuccess(context, l10n.passwordChanged);
    } on AuthException catch (e) {
      if (mounted) AppSnackbar.showError(context, e.message);
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);
    final profile = ref.watch(profileProvider).valueOrNull;

    return MunoScaffold(
      bar: MunoTopBar(title: l10n.account, showBack: true),
      child: profile == null
          ? const Center(child: AppLoadingIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                MunoCard(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      MunoAvatar(
                        initials: profile.name,
                        photoUrl: profile.photoUrl,
                        size: 56,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: munoHeadline(17, c.onSurface),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              profile.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: munoBody(12, c.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // A. Personal information
                MunoSectionHeader(title: l10n.personalInfo),
                const SizedBox(height: 8),
                MunoCard(
                  radius: MunoSizes.radiusRow,
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    children: [
                      _settingRow(
                        context,
                        c,
                        icon: Icons.person_rounded,
                        iconColor: c.blue,
                        title: l10n.fullName,
                        value: profile.name,
                        onEdit: () => _editName(profile),
                      ),
                      Divider(height: 1, thickness: 1, color: c.border.withValues(alpha: 0.6), indent: 56),
                      _settingRow(
                        context,
                        c,
                        icon: Icons.alternate_email_rounded,
                        iconColor: c.blue,
                        title: l10n.emailAddress,
                        value: profile.email,
                        onEdit: () => _changeEmail(profile),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // B. Account security
                MunoSectionHeader(title: l10n.securityAccount),
                const SizedBox(height: 8),
                MunoCard(
                  radius: MunoSizes.radiusRow,
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    children: [
                      _settingRow(
                        context,
                        c,
                        icon: Icons.lock_rounded,
                        iconColor: c.green,
                        title: l10n.password,
                        value: '••••••••',
                        actionLabel: l10n.changePassword,
                        onEdit: _changePassword,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.shield_outlined, size: 14, color: c.outline),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.otpNotSupportedNote,
                          style: munoBody(11, c.outline),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _settingRow(
    BuildContext context,
    MunoColors c, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String value,
    required VoidCallback onEdit,
    String? actionLabel,
  }) {
    return InkWell(
      onTap: onEdit,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          children: [
            MunoIconBadge(icon: icon, background: c.cardLow, foreground: iconColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: munoBody(14, c.onSurface, weight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: munoBody(12, c.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (actionLabel != null)
              Text(
                actionLabel,
                style: munoBody(12, c.blue, weight: FontWeight.w700),
              )
            else
              Icon(Icons.edit_outlined, size: 17, color: c.outline),
            const SizedBox(width: 2),
            Icon(Icons.chevron_right_rounded, color: c.outline),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shared dialog shell
// ---------------------------------------------------------------------------

Widget _dialogCard(BuildContext context, {required String title, required Widget child}) {
  final c = MunoColors.of(context);
  return Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: c.background,
      borderRadius: BorderRadius.circular(28),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: c.isDark ? 0.5 : 0.18),
          blurRadius: 32,
          offset: const Offset(0, 12),
        ),
      ],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, textAlign: TextAlign.center, style: munoHeadline(18, c.onSurface)),
        const SizedBox(height: 18),
        child,
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Dialogs
// ---------------------------------------------------------------------------

class _NameDialog extends StatefulWidget {
  final String initial;
  const _NameDialog({required this.initial});

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: _dialogCard(
        context,
        title: l10n.editName,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _controller,
                autofocus: true,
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
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: c.onSurface,
                        side: BorderSide(color: c.border),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: c.ink,
                        foregroundColor: c.onInk,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(l10n.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmailDialog extends StatefulWidget {
  final String currentEmail;
  const _EmailDialog({required this.currentEmail});

  @override
  State<_EmailDialog> createState() => _EmailDialogState();
}

class _EmailDialogState extends State<_EmailDialog> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: _dialogCard(
        context,
        title: l10n.changeEmail,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${l10n.emailAddress}: ${widget.currentEmail}',
                style: munoBody(12, c.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _controller,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                style: munoBody(15, c.onSurface),
                decoration: munoInputDecoration(
                  context,
                  hint: l10n.newEmailLabel,
                  prefixIcon: Icon(Icons.alternate_email_rounded, color: c.outline),
                ),
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (v.isEmpty) return l10n.emailRequired;
                  if (!v.contains('@') || !v.contains('.')) return l10n.emailInvalid;
                  if (v.toLowerCase() == widget.currentEmail.toLowerCase()) {
                    return l10n.emailInvalid;
                  }
                  return null;
                },
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: c.onSurface,
                        side: BorderSide(color: c.border),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: c.ink,
                        foregroundColor: c.onInk,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(l10n.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PasswordVerifyDialog extends StatefulWidget {
  const _PasswordVerifyDialog();

  @override
  State<_PasswordVerifyDialog> createState() => _PasswordVerifyDialogState();
}

class _PasswordVerifyDialogState extends State<_PasswordVerifyDialog> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: _dialogCard(
        context,
        title: l10n.changeEmail,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.verifyIdentityHint, style: munoBody(12, c.onSurfaceVariant)),
              const SizedBox(height: 12),
              TextFormField(
                controller: _controller,
                autofocus: true,
                obscureText: _obscure,
                style: munoBody(15, c.onSurface),
                decoration: munoInputDecoration(
                  context,
                  hint: l10n.currentPasswordLabel,
                  prefixIcon: Icon(Icons.lock_outline_rounded, color: c.outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      color: c.outline,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (value) =>
                    (value == null || value.isEmpty) ? l10n.passwordRequired : null,
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              MunoPrimaryButton(label: l10n.save, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _obscure = true;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop((current: _currentController.text, next: _newController.text));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: _dialogCard(
        context,
        title: l10n.changePassword,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _currentController,
                obscureText: _obscure,
                style: munoBody(15, c.onSurface),
                decoration: munoInputDecoration(
                  context,
                  hint: l10n.currentPasswordLabel,
                  prefixIcon: Icon(Icons.lock_outline_rounded, color: c.outline),
                ),
                validator: (value) =>
                    (value == null || value.isEmpty) ? l10n.passwordRequired : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _newController,
                obscureText: _obscure,
                style: munoBody(15, c.onSurface),
                decoration: munoInputDecoration(
                  context,
                  hint: l10n.newPasswordLabel,
                  prefixIcon: Icon(Icons.lock_reset_rounded, color: c.outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      color: c.outline,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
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
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmController,
                obscureText: _obscure,
                style: munoBody(15, c.onSurface),
                decoration: munoInputDecoration(
                  context,
                  hint: l10n.confirmNewPasswordLabel,
                  prefixIcon: Icon(Icons.lock_reset_rounded, color: c.outline),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) return l10n.confirmPasswordRequired;
                  if (value != _newController.text) return l10n.passwordMismatch;
                  return null;
                },
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              MunoPrimaryButton(label: l10n.save, onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

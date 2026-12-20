import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:muno/src/core/core.dart';

/// Profile / Account tab — reference "profile_settings" layout with Muno branding.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _isEditingName = false;
  final _nameController = TextEditingController();
  bool _isSaving = false;
  bool _isResetting = false;

  Future<void> _handleResetData() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context,
      title: l10n.resetDataTitle,
      content: l10n.resetDataDesc,
      confirmText: l10n.yesResetData,
      cancelText: l10n.cancel,
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    // Second security step: the user must type RESET.
    final typed = await showDialog<bool>(
      context: context,
      builder: (_) => const _ResetConfirmDialog(),
    );
    if (typed != true || !mounted) return;

    setState(() => _isResetting = true);
    try {
      await ref.read(profileProvider.notifier).resetFinancialData();
      // Refresh derived (non-stream) providers so every page shows the
      // fresh-account state immediately.
      ref.invalidate(walletBalancesProvider);
      ref.invalidate(walletBalanceProvider);
      ref.invalidate(recentTransactionsProvider);
      ref.invalidate(monthlyTotalsProvider);
      ref.invalidate(expenseByCategoryProvider);
      ref.invalidate(expenseByTimeSlotProvider);
      ref.invalidate(dashboardProvider);
      ref.invalidate(statisticsProvider);
      if (mounted) AppSnackbar.showSuccess(context, l10n.resetDataSuccess);
    } catch (e) {
      if (mounted) {
        AppSnackbar.showError(context, e is ProfileException ? e.message : l10n.resetDataFailed);
      }
    } finally {
      if (mounted) setState(() => _isResetting = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _openPhotoDialog(UserProfile profile) async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, animation, secondaryAnimation) => _ProfilePhotoDialog(
        name: profile.name,
        initialPhotoUrl: profile.photoUrl,
      ),
      transitionBuilder: (dialogContext, animation, _, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  Future<void> _handleSaveName() async {
    if (!_isEditingName) return;

    final l10n = AppLocalizations.of(context);
    final newName = _nameController.text.trim();
    if (newName.length < AppConstants.minNameLength) {
      AppSnackbar.showError(context, l10n.nameMin(AppConstants.minNameLength));
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(profileProvider.notifier).updateName(newName);
      if (mounted) {
        setState(() => _isEditingName = false);
        AppSnackbar.showSuccess(context, l10n.profileSaved);
      }
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _startEditName(String currentName) {
    _nameController.text = currentName;
    setState(() => _isEditingName = true);
  }

  Future<void> _showLanguageSheet() async {
    final l10n = AppLocalizations.of(context);
    final profile = ref.read(profileProvider).valueOrNull;
    final current = profile?.language ?? 'id';
    final selected = await _showChoiceSheet(
      title: l10n.language,
      options: [
        ('id', l10n.languageIdName),
        ('en', l10n.languageEnName),
      ],
      selected: current,
    );
    if (selected != null) {
      await ref.read(profileProvider.notifier).updateLanguage(selected);
    }
  }

  Future<void> _showThemeSheet() async {
    final l10n = AppLocalizations.of(context);
    final profile = ref.read(profileProvider).valueOrNull;
    final current = profile?.themeMode ?? 'system';
    final selected = await _showChoiceSheet(
      title: l10n.appearance,
      options: [
        ('light', l10n.themeLight),
        ('dark', l10n.themeDark),
        ('system', l10n.themeSystem),
      ],
      selected: current,
    );
    if (selected != null) {
      await ref.read(profileProvider.notifier).updateThemeMode(selected);
    }
  }

  Future<String?> _showChoiceSheet({
    required String title,
    required List<(String, String)> options,
    required String selected,
  }) {
    final c = MunoColors.of(context);
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: c.background,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: c.surfaceHigh, borderRadius: BorderRadius.circular(2)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(title, style: munoHeadline(18, c.onSurface)),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: Icon(Icons.close_rounded, color: c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: c.border),
              for (final option in options) ...[
                InkWell(
                  onTap: () => Navigator.pop(ctx, option.$1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            option.$2,
                            style: munoBody(15, option.$1 == selected ? c.onSurface : c.onSurfaceVariant, weight: option.$1 == selected ? FontWeight.w600 : FontWeight.w400),
                          ),
                        ),
                        if (option.$1 == selected)
                          Icon(Icons.check_circle_rounded, size: 20, color: c.blue),
                      ],
                    ),
                  ),
                ),
                Divider(height: 1, color: c.border),
              ],
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context,
      title: l10n.signOut,
      content: l10n.logoutConfirm,
      confirmText: l10n.signOut,
      cancelText: l10n.cancel,
      isDestructive: true,
    );
    if (confirmed == true && context.mounted) {
      try {
        await ref.read(authProvider.notifier).logout();
        if (mounted) context.go('/login');
      } catch (e) {
        if (mounted) AppSnackbar.showError(context, e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);
    final profileAsync = ref.watch(profileProvider);
    final walletsCount = ref.watch(walletsProvider).valueOrNull?.length ?? 0;

    final profile = profileAsync.valueOrNull;
    final profileName = profile?.name ?? l10n.friendName;

    return MunoTabScaffold(
      bar: MunoTopBar(
        section: l10n.navProfile,
        avatarInitials: profileName,
        avatarPhotoUrl: profile?.photoUrl,
        onAvatarTap: () {},
      ),
      child: profileAsync.when(
        data: (profile) {
          if (profile == null) {
            return ListView(
              padding: kMunoTabPadding,
              children: [
                EmptyState(
                  message: l10n.profileNotFound,
                  icon: Icons.person_off_outlined,
                  ctaText: l10n.signIn,
                  onCtaPressed: () => context.go('/login'),
                ),
              ],
            );
          }
          return _content(context, c, profile, walletsCount);
        },
        loading: () => const Center(child: AppLoadingIndicator()),
        error: (e, _) => EmptyState(
          message: l10n.failedLoadProfile(e),
          icon: Icons.error_outline,
          ctaText: l10n.retry,
          onCtaPressed: () => setState(() {}),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, MunoColors c, UserProfile profile, int walletsCount) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: kMunoTabPadding,
      children: [
        // Identity card
        MunoCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              _TapScale(
                onTap: () => _openPhotoDialog(profile),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    MunoAvatar(
                      initials: profile.name,
                      photoUrl: profile.photoUrl,
                      size: 84,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: IgnorePointer(
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: c.ink,
                            shape: BoxShape.circle,
                            border: Border.all(color: c.card, width: 2),
                          ),
                          child: Icon(Icons.camera_alt_rounded, size: 14, color: c.onInk),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_isEditingName) ...[
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  textAlign: TextAlign.center,
                  style: munoBody(20, c.onSurface, weight: FontWeight.w600),
                  decoration: munoInputDecoration(context, hint: l10n.yourName),
                  onFieldSubmitted: (_) => _handleSaveName(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSaving ? null : () => setState(() => _isEditingName = false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: c.onSurface,
                          side: BorderSide(color: c.border),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: Text(l10n.cancel, style: munoBody(14, c.onSurface, weight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: _isSaving ? null : _handleSaveName,
                        style: FilledButton.styleFrom(
                          backgroundColor: c.ink,
                          foregroundColor: c.onInk,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                              )
                            : Text(l10n.save, style: munoBody(14, c.onInk, weight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                InkWell(
                  onTap: () => _startEditName(profile.name),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            profile.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: munoHeadline(20, c.onSurface),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(Icons.edit_outlined, size: 15, color: c.onSurfaceVariant),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(profile.email, style: munoBody(13, c.onSurfaceVariant)),
              const SizedBox(height: 14),
              MunoPill(
                text: l10n.verifiedAccount,
                icon: Icons.verified_rounded,
                background: c.greenSoft,
                foreground: c.green,
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: c.cardLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.account_balance_wallet_rounded, size: 16, color: c.onSurfaceVariant),
                    const SizedBox(width: 6),
                    Text(
                      l10n.nWalletsConnected(walletsCount),
                      style: munoBody(12, c.onSurface, weight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Menu
        Text(l10n.menu, style: munoBody(11, c.onSurfaceVariant, weight: FontWeight.w600)),
        const SizedBox(height: 8),
        MunoCard(
          radius: MunoSizes.radiusRow,
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              _menuRow(
                context,
                c,
                icon: Icons.account_circle_rounded,
                iconColor: c.blue,
                title: l10n.account,
                subtitle: l10n.accountMenuSubtitle,
                onTap: () => context.push('/account'),
              ),
              Divider(height: 1, thickness: 1, color: c.border.withValues(alpha: 0.6), indent: 56),
              _menuRow(
                context,
                c,
                icon: Icons.account_balance_wallet_rounded,
                iconColor: c.blue,
                title: l10n.walletsTitle,
                subtitle: l10n.walletMenuSubtitle,
                onTap: () => context.push('/wallets'),
              ),
              Divider(height: 1, thickness: 1, color: c.border.withValues(alpha: 0.6), indent: 56),
              _menuRow(
                context,
                c,
                icon: Icons.category_rounded,
                iconColor: c.green,
                title: l10n.categoriesTitle,
                subtitle: l10n.categoriesMenuSubtitle,
                onTap: () => context.push('/categories'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Settings
        Text(l10n.preferences, style: munoBody(11, c.onSurfaceVariant, weight: FontWeight.w600)),
        const SizedBox(height: 8),
        MunoCard(
          radius: MunoSizes.radiusRow,
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              _menuRow(
                context,
                c,
                icon: Icons.translate_rounded,
                iconColor: c.blue,
                title: l10n.language,
                subtitle: profile.language == 'id' ? l10n.languageIdName : l10n.languageEnName,
                onTap: _showLanguageSheet,
              ),
              Divider(height: 1, thickness: 1, color: c.border.withValues(alpha: 0.6), indent: 56),
              _menuRow(
                context,
                c,
                icon: Icons.brightness_6_rounded,
                iconColor: c.blue,
                title: l10n.appearance,
                subtitle: _getThemeLabel(l10n, profile.themeMode),
                onTap: _showThemeSheet,
              ),
              Divider(height: 1, thickness: 1, color: c.border.withValues(alpha: 0.6), indent: 56),
              _menuRow(
                context,
                c,
                icon: Icons.currency_exchange_rounded,
                iconColor: c.blue,
                title: l10n.currency,
                subtitle: l10n.rupiahIdr,
                onTap: null,
                readOnly: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Reset financial data (keeps the account)
        OutlinedButton.icon(
          onPressed: _isResetting ? null : _handleResetData,
          icon: _isResetting
              ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(c.red)))
              : Icon(Icons.restart_alt_rounded, size: 18, color: c.red),
          label: Text(l10n.resetData, style: munoBody(14, c.red, weight: FontWeight.w600)),
          style: OutlinedButton.styleFrom(
            foregroundColor: c.red,
            side: BorderSide(color: c.red.withValues(alpha: 0.5)),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        const SizedBox(height: 10),

        // Logout
        OutlinedButton.icon(
          onPressed: _handleLogout,
          icon: Icon(Icons.logout_rounded, size: 18, color: c.red),
          label: Text(l10n.signOut, style: munoBody(14, c.red, weight: FontWeight.w600)),
          style: OutlinedButton.styleFrom(
            foregroundColor: c.red,
            side: BorderSide(color: c.red.withValues(alpha: 0.5)),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Text('Muno v1.0.0', style: munoBody(11, c.outline)),
        ),
      ],
    );
  }

  Widget _menuRow(
    BuildContext context,
    MunoColors c, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    bool readOnly = false,
  }) {
    return InkWell(
      onTap: onTap,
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
                  Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: munoBody(12, c.onSurfaceVariant)),
                ],
              ),
            ),
            readOnly
                ? Icon(Icons.lock_outline_rounded, size: 16, color: c.outline)
                : Icon(Icons.chevron_right_rounded, color: c.outline),
          ],
        ),
      ),
    );
  }


  String _getThemeLabel(AppLocalizations l10n, String themeMode) {
    switch (themeMode) {
      case 'dark':
        return l10n.themeDark;
      case 'system':
        return l10n.themeSystem;
      default:
        return l10n.themeLight;
    }
  }
}

/// Wraps [child] with a subtle press-scale feedback.
class _TapScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  const _TapScale({required this.child, required this.onTap});

  @override
  State<_TapScale> createState() => _TapScaleState();
}

class _TapScaleState extends State<_TapScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapCancel: () => _setPressed(false),
      onTapUp: (_) => _setPressed(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Final security gate for resetting data: the confirm button only becomes
/// active once the user types RESET exactly.
class _ResetConfirmDialog extends StatefulWidget {
  const _ResetConfirmDialog();

  @override
  State<_ResetConfirmDialog> createState() => _ResetConfirmDialogState();
}

class _ResetConfirmDialogState extends State<_ResetConfirmDialog> {
  final _controller = TextEditingController();

  static const String _keyword = 'RESET';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);
    final matches = _controller.text == _keyword;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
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
            Icon(Icons.warning_amber_rounded, size: 40, color: c.red),
            const SizedBox(height: 10),
            Text(
              l10n.resetSecurityTitle,
              textAlign: TextAlign.center,
              style: munoHeadline(18, c.onSurface),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.resetSecurityDesc,
              textAlign: TextAlign.center,
              style: munoBody(13, c.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              style: munoBody(16, c.onSurface, weight: FontWeight.w700),
              textAlign: TextAlign.center,
              onChanged: (_) => setState(() {}),
              decoration: munoInputDecoration(context, hint: l10n.resetWordHint),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(false),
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
                    onPressed: matches ? () => Navigator.of(context).pop(true) : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: c.red,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: c.red.withValues(alpha: 0.3),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(l10n.yesResetData),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Centered floating dialog to manage the profile photo (change / remove).
class _ProfilePhotoDialog extends ConsumerStatefulWidget {
  final String name;
  final String? initialPhotoUrl;

  const _ProfilePhotoDialog({required this.name, this.initialPhotoUrl});

  @override
  ConsumerState<_ProfilePhotoDialog> createState() => _ProfilePhotoDialogState();
}

class _ProfilePhotoDialogState extends ConsumerState<_ProfilePhotoDialog> {
  final ImagePicker _imagePicker = ImagePicker();
  bool _isBusy = false;

  Future<void> _handleChangePhoto() async {
    final l10n = AppLocalizations.of(context);
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      final name = picked.name.toLowerCase();
      final ext = name.contains('.') ? name.split('.').last : '';
      const allowed = {'jpg', 'jpeg', 'png'};
      if (!allowed.contains(ext)) {
        if (mounted) AppSnackbar.showError(context, l10n.photoInvalidFormat);
        return;
      }

      final bytes = await picked.readAsBytes();
      if (bytes.length > ProfileRepository.maxPhotoBytes) {
        if (mounted) AppSnackbar.showError(context, l10n.photoTooLarge);
        return;
      }

      setState(() => _isBusy = true);
      await ref.read(profileProvider.notifier).uploadProfilePhoto(bytes: bytes, extension: ext);
      if (mounted) AppSnackbar.showSuccess(context, l10n.photoUpdated);
    } catch (e) {
      if (mounted) {
        final msg = e is ProfileException ? e.message : l10n.photoUploadFailed;
        AppSnackbar.showError(context, msg);
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _handleRemovePhoto() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context,
      title: l10n.removePhoto,
      content: l10n.removePhotoConfirm,
      confirmText: l10n.remove,
      cancelText: l10n.cancel,
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);
    try {
      await ref.read(profileProvider.notifier).deleteProfilePhoto();
      if (mounted) AppSnackbar.showSuccess(context, l10n.photoRemoved);
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, l10n.photoDeleteFailed);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(profileProvider).valueOrNull;
    final photoUrl = profile?.photoUrl ?? widget.initialPhotoUrl;
    final name = profile?.name ?? widget.name;
    final hasPhoto = photoUrl != null && photoUrl.trim().isNotEmpty;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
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
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.close_rounded, color: c.onSurfaceVariant),
                      tooltip: l10n.cancel,
                    ),
                  ),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      MunoAvatar(
                        initials: name,
                        photoUrl: photoUrl,
                        size: 140,
                      ),
                      if (_isBusy)
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.35),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: SizedBox(
                              width: 28,
                              height: 28,
                              child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isBusy ? null : _handleChangePhoto,
                      icon: const Icon(Icons.photo_camera_rounded, size: 18),
                      label: Text(
                        hasPhoto ? l10n.changePhoto : l10n.uploadPhoto,
                        style: munoBody(14, c.onInk, weight: FontWeight.w600),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: c.ink,
                        foregroundColor: c.onInk,
                        disabledBackgroundColor: c.ink.withValues(alpha: 0.5),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(MunoSizes.radiusPill)),
                      ),
                    ),
                  ),
                  if (hasPhoto) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _isBusy ? null : _handleRemovePhoto,
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        label: Text(
                          l10n.removePhoto,
                          style: munoBody(14, c.red, weight: FontWeight.w600),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: c.red,
                          side: BorderSide(color: c.red.withValues(alpha: 0.4)),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(MunoSizes.radiusPill)),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
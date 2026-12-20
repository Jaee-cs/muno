import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muno/src/core/core.dart';

/// Add/Edit wallet screen.
class AddEditWalletScreen extends ConsumerStatefulWidget {
  final String? walletId;

  const AddEditWalletScreen({super.key, this.walletId});

  @override
  ConsumerState<AddEditWalletScreen> createState() => _AddEditWalletScreenState();
}

class _AddEditWalletScreenState extends ConsumerState<AddEditWalletScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _initialBalanceController = TextEditingController();

  String _selectedType = AppConstants.walletTypes.first;
  String _selectedIcon = 'wallet';
  bool _isLoading = false;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.walletId != null;
    if (_isEditing) {
      _loadWallet();
    }
  }

  Future<void> _loadWallet() async {
    final walletId = widget.walletId!;
    final wallets = ref.read(walletsProvider).valueOrNull ?? [];
    Wallet? wallet;
    for (final w in wallets) {
      if (w.id == walletId) {
        wallet = w;
        break;
      }
    }
    if (wallet != null) {
      _nameController.text = wallet.name;
      _selectedType = wallet.type;
      _initialBalanceController.text = wallet.initialBalance.toStringAsFixed(0);
      _selectedIcon = wallet.icon;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _initialBalanceController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final l10n = AppLocalizations.of(context);
    final name = _nameController.text.trim();
    final initialBalance = double.tryParse(_initialBalanceController.text.replaceAll(',', '')) ?? 0;

    setState(() => _isLoading = true);

    try {
      if (_isEditing) {
        final currentWallet = _findWallet(widget.walletId!);
        if (currentWallet != null && initialBalance != currentWallet.initialBalance) {
          final confirmed = await ConfirmDialog.show(
            context,
            title: l10n.warning,
            content: l10n.initialBalanceWarning,
            confirmText: l10n.yesChange,
            cancelText: l10n.cancel,
            isDestructive: false,
          );
          if (confirmed != true) {
            setState(() => _isLoading = false);
            return;
          }
        }

        await ref.read(walletsProvider.notifier).updateWallet(
              walletId: widget.walletId!,
              name: name,
              type: _selectedType,
              initialBalance: initialBalance,
              icon: _selectedIcon,
            );
        if (mounted) {
          AppSnackbar.showSuccess(context, AppLocalizations.of(context).walletSaved);
          context.pop();
        }
      } else {
        await ref.read(walletsProvider.notifier).addWallet(
              name: name,
              type: _selectedType,
              initialBalance: initialBalance,
              icon: _selectedIcon,
            );
        if (mounted) {
          AppSnackbar.showSuccess(context, AppLocalizations.of(context).walletSaved);
          context.pop();
        }
      }
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleDelete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context,
      title: l10n.deleteWalletTitle,
      content: l10n.deleteWalletBody,
      confirmText: l10n.delete,
      cancelText: l10n.cancel,
      isDestructive: true,
    );
    if (confirmed == true && context.mounted) {
      try {
        await ref.read(walletsProvider.notifier).deleteWallet(widget.walletId!);
        if (mounted) {
          AppSnackbar.showSuccess(context, AppLocalizations.of(context).walletDeleted);
          context.pop();
        }
      } catch (e) {
        if (mounted) AppSnackbar.showError(context, e.toString());
      }
    }
  }

  Wallet? _findWallet(String id) {
    final wallets = ref.read(walletsProvider).valueOrNull ?? [];
    for (final w in wallets) {
      if (w.id == id) return w;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);

    return MunoScaffold(
      bar: MunoTopBar(title: _isEditing ? l10n.editWallet : l10n.addWallet, showBack: true),
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            MunoFieldLabel(l10n.walletName),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              style: munoBody(15, c.onSurface),
              decoration: munoInputDecoration(
                context,
                hint: l10n.walletNameHint,
                prefixIcon: Icon(Icons.text_fields_rounded, color: c.outline),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) return l10n.nameRequired;
                if (value.trim().length < AppConstants.minNameLength) {
                  return l10n.nameMin(AppConstants.minNameLength);
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            MunoFieldLabel(l10n.walletType),
            MunoSegment(
              labels: AppConstants.walletTypes,
              selectedIndex: AppConstants.walletTypes.indexOf(_selectedType),
              onChanged: (i) => setState(() => _selectedType = AppConstants.walletTypes[i]),
            ),
            const SizedBox(height: 18),
            MunoFieldLabel(l10n.initialBalance),
            TextFormField(
              controller: _initialBalanceController,
              keyboardType: TextInputType.number,
              style: munoBody(15, c.onSurface),
              decoration: munoInputDecoration(
                context,
                hint: '0',
                // Rupiah prefix (IDR), in Muno purple - never a dollar sign.
                prefixIcon: Center(
                  widthFactor: 1,
                  child: Text(
                    'Rp',
                    style: munoBody(15, c.blue, weight: FontWeight.w700),
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) return l10n.initialBalanceRequired;
                final amount = double.tryParse(value.replaceAll(',', '')) ?? -1;
                if (amount < 0) return l10n.initialBalanceNonNegative;
                return null;
              },
            ),
            const SizedBox(height: 18),
            MunoFieldLabel(l10n.iconLabel),
            SizedBox(
              height: 96,
              child: GridView.builder(
                scrollDirection: Axis.horizontal,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 1,
                  childAspectRatio: 1,
                  crossAxisSpacing: 12,
                ),
                itemCount: AppConstants.iconMap.length,
                itemBuilder: (context, index) {
                  final entry = AppConstants.iconMap.entries.elementAt(index);
                  return _iconCell(c, entry.key, entry.value);
                },
              ),
            ),
            const SizedBox(height: 28),
            MunoPrimaryButton(
              label: _isEditing ? l10n.saveChanges : l10n.saveWallet,
              icon: Icons.check_rounded,
              loading: _isLoading,
              onPressed: _handleSave,
            ),
            if (_isEditing) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _handleDelete,
                icon: Icon(Icons.delete_outline, size: 18, color: c.red),
                label: Text(l10n.deleteWallet, style: munoBody(14, c.red, weight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.red,
                  side: BorderSide(color: c.red.withValues(alpha: 0.5)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _iconCell(MunoColors c, String key, IconData icon) {
    final selected = _selectedIcon == key;
    return GestureDetector(
      onTap: () => setState(() => _selectedIcon = key),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: selected ? c.blueSoft : c.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? c.blue : c.border, width: selected ? 2 : 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 26, color: selected ? c.blue : c.onSurfaceVariant),
            const SizedBox(height: 4),
            Text(key, style: munoBody(10, selected ? c.blue : c.onSurfaceVariant, weight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}
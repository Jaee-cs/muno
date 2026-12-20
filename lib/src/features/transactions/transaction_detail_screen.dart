import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muno/src/core/core.dart';
import 'package:intl/intl.dart';

/// Transaction detail — reference detail layout with Muno branding.
class TransactionDetailScreen extends ConsumerWidget {
  final String transactionId;

  const TransactionDetailScreen({super.key, required this.transactionId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);
    final transactions = ref.watch(transactionsProvider).valueOrNull ?? [];
    final categories = ref.watch(categoriesProvider).valueOrNull ?? [];
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];

    Transaction? transaction;
    for (final t in transactions) {
      if (t.id == transactionId) {
        transaction = t;
        break;
      }
    }

    return MunoScaffold(
      bar: MunoTopBar(title: l10n.detailTitle, showBack: true),
      child: transaction == null
          ? EmptyState(message: l10n.transactionNotFound, icon: Icons.error_outline)
          : _detail(context, c, ref, transaction, categories, wallets),
    );
  }

  Widget _detail(
    BuildContext context,
    MunoColors c,
    WidgetRef ref,
    Transaction tx,
    List<Category> categories,
    List<Wallet> wallets,
  ) {
    final l10n = AppLocalizations.of(context);
    final typeColor = tx.isIncome ? c.green : tx.isExpense ? c.red : c.blue;
    final typeSoft = tx.isIncome ? c.greenSoft : tx.isExpense ? c.redSoft : c.blueSoft;
    final typeIcon = tx.isIncome
        ? Icons.north_east_rounded
        : tx.isExpense
            ? Icons.south_west_rounded
            : Icons.swap_horiz_rounded;
    final typeLabel = tx.isIncome ? l10n.income : tx.isExpense ? l10n.expenses : l10n.transfer;
    final amountPrefix = tx.isIncome ? '+' : tx.isExpense ? '-' : '';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        // Amount hero
        MunoCard(
          radius: MunoSizes.radiusHero,
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(color: typeSoft, shape: BoxShape.circle),
                child: Icon(typeIcon, color: typeColor, size: 28),
              ),
              const SizedBox(height: 14),
              Text(typeLabel, style: munoBody(14, c.onSurfaceVariant, weight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(
                '$amountPrefix${CurrencyFormatter.format(tx.amount)}',
                style: munoDisplay(32, typeColor),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormat('EEEE, dd MMMM yyyy • HH:mm', Localizations.localeOf(context).languageCode).format(tx.date),
                style: munoBody(12, c.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Info rows
        if (tx.categoryId != null)
          _infoCard(
            c,
            icon: munoIconFor(_categoryById(categories, tx.categoryId)?.icon),
            label: l10n.categorySingular,
            value: _categoryName(l10n, categories, tx.categoryId!),
            onTap: null,
          ),
        if (tx.walletId != null)
          _infoCard(
            c,
            icon: Icons.account_balance_wallet_rounded,
            label: tx.isIncome ? l10n.destinationWallet : l10n.sourceWallet,
            value: _walletName(l10n, wallets, tx.walletId!),
            onTap: null,
          ),
        if (tx.fromWalletId != null)
          _infoCard(
            c,
            icon: Icons.arrow_upward_rounded,
            label: l10n.sourceWallet,
            value: _walletName(l10n, wallets, tx.fromWalletId!),
            onTap: null,
          ),
        if (tx.toWalletId != null)
          _infoCard(
            c,
            icon: Icons.arrow_downward_rounded,
            label: l10n.destinationWallet,
            value: _walletName(l10n, wallets, tx.toWalletId!),
            onTap: null,
          ),
        if (tx.note != null && tx.note!.isNotEmpty)
          _infoCard(
            c,
            icon: Icons.edit_note_rounded,
            label: l10n.noteLabel,
            value: tx.note!,
            onTap: null,
          ),
        const SizedBox(height: 24),

        // Actions
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => context.push('/transaction/$transactionId/edit'),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(l10n.edit, style: munoBody(14, c.onSurface, weight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.onSurface,
                  side: BorderSide(color: c.border),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _showDeleteDialog(context, ref, tx),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: Text(l10n.delete, style: munoBody(14, Colors.white, weight: FontWeight.w600)),
                style: FilledButton.styleFrom(
                  backgroundColor: c.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _infoCard(
    MunoColors c, {
    required IconData icon,
    required String label,
    required String value,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: MunoCard(
        radius: MunoSizes.radiusRow,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: onTap,
        child: Row(
          children: [
            MunoIconBadge(icon: icon, background: c.cardLow, foreground: c.blue, size: 40, radius: 10),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: munoBody(11, c.onSurfaceVariant, weight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text(value, style: munoBody(15, c.onSurface, weight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Category? _categoryById(List<Category> categories, String? id) {
    if (id == null) return null;
    for (final cat in categories) {
      if (cat.id == id) return cat;
    }
    return null;
  }

  String _categoryName(AppLocalizations l10n, List<Category> categories, String id) {
    final cat = _categoryById(categories, id);
    return cat?.name ?? l10n.categoryNotFound;
  }

  String _walletName(AppLocalizations l10n, List<Wallet> wallets, String id) {
    for (final w in wallets) {
      if (w.id == id) return w.name;
    }
    return l10n.walletNotFound;
  }

  Future<void> _showDeleteDialog(BuildContext context, WidgetRef ref, Transaction tx) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await ConfirmDialog.show(
      context,
      title: l10n.deleteTransactionTitle,
      content: l10n.deleteTransactionBody,
      confirmText: l10n.delete,
      cancelText: l10n.cancel,
      isDestructive: true,
    );

    if (confirmed == true && context.mounted) {
      try {
        await ref.read(transactionsProvider.notifier).deleteTransaction(tx.id);
        if (context.mounted) {
          AppSnackbar.showSuccess(context, l10n.transactionDeleted);
          context.pop();
        }
      } catch (e) {
        if (context.mounted) AppSnackbar.showError(context, e.toString());
      }
    }
  }
}
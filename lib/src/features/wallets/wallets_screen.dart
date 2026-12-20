import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:muno/src/core/core.dart';

/// Wallets / Accounts screen — reference "categories_accounts" accounts tab
/// with Muno branding and PRD overrides (no account numbers, no +3.4% badge).
class WalletsScreen extends ConsumerWidget {
  const WalletsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);
    final walletsAsync = ref.watch(walletsProvider);
    final uid = fb.FirebaseAuth.instance.currentUser?.uid;
    final balances =
        (uid == null ? null : ref.watch(walletBalancesProvider(uid)))?.valueOrNull ??
            <String, double>{};

    return MunoScaffold(
      bar: MunoTopBar(title: l10n.walletsTitle, showBack: true),
      child: walletsAsync.when(
        data: (wallets) => _content(context, c, wallets, balances),
        loading: () => const Center(child: AppLoadingIndicator()),
        error: (e, _) => EmptyState(
          message: l10n.failedLoadWallets(e),
          icon: Icons.error_outline,
          ctaText: l10n.retry,
          onCtaPressed: () {},
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    MunoColors c,
    List<Wallet> wallets,
    Map<String, double> balances,
  ) {
    final l10n = AppLocalizations.of(context);
    double total = 0;
    for (final w in wallets) {
      total += balances[w.id] ?? w.initialBalance;
    }
    final activeCount = wallets.where((w) => w.isActive).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        // Total hero
        MunoHeroCard(
          label: l10n.totalBalanceInk,
          amount: CurrencyFormatter.format(total),
          footnote: l10n.activeWalletsCount(activeCount),
        ),
        const SizedBox(height: 20),
        MunoSectionHeader(
          title: l10n.activeWallets,
          trailing: Text(l10n.tapToManage, style: munoBody(11, c.onSurfaceVariant)),
        ),
        if (wallets.isEmpty)
          MunoCard(
            child: Column(
              children: [
                Icon(Icons.account_balance_wallet_outlined, size: 44, color: c.outline),
                const SizedBox(height: 12),
                Text(l10n.noWalletYet, style: munoBody(14, c.onSurface, weight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(l10n.addFirstWalletLong, textAlign: TextAlign.center, style: munoBody(12, c.onSurfaceVariant)),
              ],
            ),
          )
        else
          for (final wallet in wallets) ...[
            _walletTile(context, c, wallet, balances[wallet.id] ?? wallet.initialBalance),
            const SizedBox(height: 12),
          ],
        const SizedBox(height: 8),
        MunoPrimaryButton(
          label: l10n.addWallet,
          icon: Icons.add_rounded,
          onPressed: () => context.push('/wallets/add'),
        ),
      ],
    );
  }

  Widget _walletTile(BuildContext context, MunoColors c, Wallet wallet, double balance) {
    final l10n = AppLocalizations.of(context);
    return MunoCard(
      radius: MunoSizes.radiusRow,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      onTap: () => context.push('/wallets/${wallet.id}/edit'),
      child: Row(
        children: [
          MunoIconBadge(
            icon: munoIconFor(wallet.icon),
            background: wallet.isActive ? c.cardLow : c.surfaceContainer,
            foreground: wallet.isActive ? c.blue : c.outline,
            size: 44,
            radius: 12,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  wallet.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: munoBody(15, c.onSurface, weight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  '${wallet.type} • ${CurrencyFormatter.format(wallet.initialBalance)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: munoBody(12, c.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyFormatter.format(balance),
                style: munoBody(15, balance >= 0 ? c.onSurface : c.red, weight: FontWeight.w700),
              ),
              const SizedBox(height: 3),
              MunoPill(
                text: wallet.isActive ? l10n.walletActive : l10n.walletInactive,
                background: wallet.isActive ? c.greenSoft : c.surfaceContainer,
                foreground: wallet.isActive ? c.green : c.outline,
              ),
            ],
          ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: c.outline),
        ],
      ),
    );
  }
}
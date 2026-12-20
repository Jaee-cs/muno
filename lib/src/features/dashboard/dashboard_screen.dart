import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:intl/intl.dart';
import 'package:muno/src/core/core.dart';

enum _DashboardPeriod { all, today, week, month }

/// Dashboard / Home tab — reference "home_dashboard" layout with Muno branding
/// and PRD §4.1 overrides (no bell, no Send/Receive/Analytics pills,
/// no +4.2% badge, no constructed account numbers).
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _balanceVisible = true;
  _DashboardPeriod _period = _DashboardPeriod.month;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profileAsync = ref.watch(profileProvider);
    final dashboardAsync = ref.watch(dashboardProvider);
    final user = fb.FirebaseAuth.instance.currentUser;
    final profile = profileAsync.valueOrNull;
    final name = profile?.name ?? user?.displayName ?? l10n.friendName;

    return MunoTabScaffold(
      bar: MunoTopBar(
        section: l10n.navHome,
        avatarInitials: name,
        avatarPhotoUrl: profile?.photoUrl,
        onAvatarTap: () => context.go('/profile'),
      ),
      child: dashboardAsync.when(
        data: (data) => _buildBody(context, data, name),
        loading: () => const Center(child: AppLoadingIndicator()),
        error: (e, st) => _buildError(context, e),
      ),
    );
  }

  Widget _buildError(BuildContext context, Object error) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 48, color: c.outline),
            const SizedBox(height: 16),
            Text(l10n.failedLoadData, style: munoHeadline(18, c.onSurface)),
            const SizedBox(height: 6),
            Text('$error', textAlign: TextAlign.center, style: munoBody(13, c.onSurfaceVariant)),
            const SizedBox(height: 20),
            MunoPrimaryButton(label: l10n.retry, onPressed: () => ref.read(dashboardProvider.notifier).refresh()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, DashboardData? data, String name) {
    final c = MunoColors.of(context);
    final cards = <Widget>[];

    cards.add(_greeting(context, c, name));

    if (data == null) {
      cards.add(_signInPrompt(context, c));
    } else {
      final transactions = ref.watch(transactionsProvider).valueOrNull ?? [];
      final totals = _totalsForPeriod(transactions);
      cards.add(_heroCard(context, c, data));
      cards.add(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _periodFilter(context, c),
          const SizedBox(height: 12),
          _summaryRow(context, c, totals.income, totals.expense),
        ],
      ));
      cards.add(_walletsSection(context, c));
      cards.add(_recentSection(context, c, data));
    }

    return ListView(
      padding: kMunoTabPadding,
      children: [
        for (final card in cards) ...[card, const SizedBox(height: 20)],
      ],
    );
  }

  ({double income, double expense}) _totalsForPeriod(List<Transaction> txs) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = today.subtract(Duration(days: today.weekday - 1)); // Monday
    final weekEnd = weekStart.add(const Duration(days: 6));

    bool inPeriod(DateTime d) {
      final date = DateTime(d.year, d.month, d.day);
      switch (_period) {
        case _DashboardPeriod.all:
          return true;
        case _DashboardPeriod.today:
          return date == today;
        case _DashboardPeriod.week:
          return !date.isBefore(weekStart) && !date.isAfter(weekEnd);
        case _DashboardPeriod.month:
          return d.year == now.year && d.month == now.month;
      }
    }

    double income = 0;
    double expense = 0;
    for (final t in txs) {
      if (!inPeriod(t.date)) continue;
      if (t.isIncome) income += t.amount;
      if (t.isExpense) expense += t.amount;
    }
    return (income: income, expense: expense);
  }

  // ---- Greeting -------------------------------------------------------------
  String _greetingForTime(AppLocalizations l10n, String name) {
    final hour = DateTime.now().hour;
    final isId = l10n.navHome == 'Beranda';
    final String prefix;
    if (hour >= 4 && hour < 11) {
      prefix = isId ? 'Selamat pagi' : 'Good morning';
    } else if (hour >= 11 && hour < 15) {
      prefix = isId ? 'Selamat siang' : 'Good afternoon';
    } else if (hour >= 15 && hour < 18) {
      prefix = isId ? 'Selamat sore' : 'Good evening';
    } else {
      prefix = isId ? 'Selamat malam' : 'Good night';
    }
    return '$prefix, $name';
  }

  Widget _greeting(BuildContext context, MunoColors c, String name) {
    final l10n = AppLocalizations.of(context);
    final greeting = _greetingForTime(l10n, name);
    final now = DateTime.now();
    final locale = Localizations.localeOf(context).toString();
    final day = DateFormat('EEEE', locale).format(now);
    final date = DateFormat('d MMMM yyyy', locale).format(now);

    return LayoutBuilder(
      builder: (context, constraints) {
        // Detect wrapping so we only adjust layout when the greeting takes >1 line.
        final greetingMaxWidth = constraints.maxWidth * 0.58;
        final tp = TextPainter(
          text: TextSpan(
            text: greeting,
            style: munoHeadline(24, c.onSurface, weight: FontWeight.w700),
          ),
          maxLines: 2,
          textDirection: Directionality.of(context),
        )..layout(maxWidth: greetingMaxWidth);
        final wraps = tp.computeLineMetrics().length > 1;

        return Padding(
          // Keep the original top spacing for single-line greetings; tighten it
          // when wrapped so the taller text doesn't sit too low.
          padding: EdgeInsets.only(top: wraps ? 0 : 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: wraps ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            children: [
              // Greeting on the left.
              Flexible(
                child: Text(
                  greeting,
                  maxLines: 2,
                  style: munoHeadline(24, c.onSurface, weight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 10),
              // Day over date, stacked vertically and left-aligned, in Muno purple.
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Small "ON" status indicator.
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: const Color(0xFF4ADE80),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF4ADE80).withValues(alpha: 0.7),
                              blurRadius: 6,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            day,
                            style: munoHeadline(15, c.ink, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            date,
                            style: munoBody(12, c.blue, weight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ---- Hero card ------------------------------------------------------------
  Widget _heroCard(BuildContext context, MunoColors c, DashboardData data) {
    final l10n = AppLocalizations.of(context);
    return MunoHeroCard(
      amount: _balanceVisible ? CurrencyFormatter.format(data.totalBalance) : 'Rp••••••',
      footnote: l10n.balanceFromAllWallets,
      obscured: !_balanceVisible,
      onToggleObscure: () => setState(() => _balanceVisible = !_balanceVisible),
    );
  }

  // ---- Period filter (local to dashboard) -----------------------------------
  Widget _periodFilter(BuildContext context, MunoColors c) {
    final l10n = AppLocalizations.of(context);
    final items = <(_DashboardPeriod, String)>[
      (_DashboardPeriod.all, l10n.all),
      (_DashboardPeriod.today, l10n.today),
      (_DashboardPeriod.week, l10n.thisWeek),
      (_DashboardPeriod.month, l10n.thisMonth),
    ];

    // Equal-width pills filling the content area: symmetric margins, uniform
    // gaps, no horizontal scrolling on any screen size.
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: _PeriodPill(
              label: items[i].$2,
              selected: _period == items[i].$1,
              onTap: () => setState(() => _period = items[i].$1),
            ),
          ),
        ],
      ],
    );
  }

  // ---- Income / Expense summary ---------------------------------------------
  Widget _summaryRow(BuildContext context, MunoColors c, double income, double expense) {
    final l10n = AppLocalizations.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: MunoStatCard(
            label: l10n.income,
            value: CurrencyFormatter.format(income),
            icon: Icons.north_east_rounded,
            iconBackground: c.greenSoft,
            iconForeground: c.green,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: MunoStatCard(
            label: l10n.expenses,
            value: CurrencyFormatter.format(expense),
            icon: Icons.south_west_rounded,
            iconBackground: c.redSoft,
            iconForeground: c.red,
          ),
        ),
      ],
    );
  }

  // ---- Wallets --------------------------------------------------------------
  Widget _walletsSection(BuildContext context, MunoColors c) {
    final l10n = AppLocalizations.of(context);
    final walletsAsync = ref.watch(walletsProvider);
    final wallets = walletsAsync.valueOrNull ?? [];
    final uid = fb.FirebaseAuth.instance.currentUser?.uid;
    final balances = (uid == null ? null : ref.watch(walletBalancesProvider(uid)))?.valueOrNull ?? <String, double>{};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MunoSectionHeader(
          title: l10n.activeWallets,
          trailing: MunoPill(
            text: l10n.walletsConnected(wallets.length),
            background: c.surfaceContainer,
            foreground: c.outline,
          ),
        ),
        if (wallets.isEmpty)
          MunoCard(
            onTap: () => context.push('/wallets/add'),
            child: Row(
              children: [
                MunoIconBadge(icon: Icons.add_rounded, background: c.cardLow, foreground: c.blue),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.noWalletYet, style: munoBody(14, c.onSurface, weight: FontWeight.w600)),
                      Text(l10n.addFirstWallet, style: munoBody(12, c.onSurfaceVariant)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: c.outline),
              ],
            ),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              children: [
                for (var i = 0; i < wallets.length; i++) ...[
                  _walletCard(context, c, wallets[i], i, balances),
                  if (i != wallets.length - 1) const SizedBox(width: 12),
                ],
              ],
            ),
          ),
      ],
    );
  }

  // ---- Recent transactions --------------------------------------------------
  Widget _recentSection(BuildContext context, MunoColors c, DashboardData data) {
    final l10n = AppLocalizations.of(context);
    final categories = ref.watch(categoriesProvider).valueOrNull ?? [];
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MunoSectionHeader(
          title: l10n.recentTransactions,
          trailing: TextButton(
            onPressed: () => context.go('/transactions'),
            style: TextButton.styleFrom(
              foregroundColor: c.blue,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(l10n.viewAll, style: munoBody(12, c.blue, weight: FontWeight.w600)),
          ),
        ),
        if (data.recentTransactions.isEmpty)
          MunoCard(
            child: Column(
              children: [
                Icon(Icons.receipt_long_outlined, size: 40, color: c.outline),
                const SizedBox(height: 12),
                Text(l10n.noTransactions, style: munoBody(14, c.onSurface, weight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(l10n.startRecording, textAlign: TextAlign.center, style: munoBody(12, c.onSurfaceVariant)),
                const SizedBox(height: 16),
                MunoPrimaryButton(
                  label: l10n.addTransaction,
                  icon: Icons.add_rounded,
                  onPressed: () => context.push('/new-transaction'),
                ),
              ],
            ),
          )
        else
          MunoCard(
            padding: const EdgeInsets.all(10),
            radius: 26,
            child: Column(
              children: [
                for (var i = 0; i < data.recentTransactions.length; i++) ...[
                  _transactionTile(context, c, data.recentTransactions[i], categories, wallets),
                  if (i != data.recentTransactions.length - 1)
                    Divider(height: 1, thickness: 1, color: c.border.withValues(alpha: 0.6)),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _transactionTile(
    BuildContext context,
    MunoColors c,
    dynamic t,
    List<Category> categories,
    List<Wallet> wallets,
  ) {
    final isTransfer = t.type == 'transfer';
    final isIncome = t.type == 'income';

    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);

    IconData icon;
    String title;
    Color iconBg;
    Color iconFg;

    if (isTransfer) {
      icon = Icons.swap_horiz_rounded;
      title = l10n.transfer;
      iconBg = c.blueSoft;
      iconFg = c.blue;
    } else {
      final cat = _findCategory(categories, t.categoryId as String?);
      icon = munoIconFor(cat?.icon);
      title = cat?.name ?? (isIncome ? l10n.income : l10n.expenses);
      iconBg = isIncome ? c.greenSoft : c.redSoft;
      iconFg = isIncome ? c.green : c.red;
    }

    final String subtitle;
    if (isTransfer) {
      subtitle = '${_walletName(wallets, t.fromWalletId as String?)} → ${_walletName(wallets, t.toWalletId as String?)}';
    } else {
      subtitle = _walletName(wallets, t.walletId as String?) ;
    }

    final amount = (t.amount as double);
    final amountText = isIncome
        ? '+${CurrencyFormatter.format(amount)}'
        : isTransfer
            ? CurrencyFormatter.format(amount)
            : '-${CurrencyFormatter.format(amount)}';
    final amountColor = isIncome ? c.green : c.onSurface;

    return MunoTransactionTile(
      icon: icon,
      title: title,
      subtitle: subtitle.isEmpty
          ? DateFormatter.formatShort(t.date as DateTime, locale: locale)
          : '$subtitle • ${DateFormatter.formatShort(t.date as DateTime, locale: locale)}',
      amountText: amountText,
      amountColor: amountColor,
      statusText: isTransfer ? l10n.transfer : (isIncome ? l10n.statusIn : l10n.statusOut),
      statusColor: isIncome ? c.green : c.onSurfaceVariant,
      iconBackground: iconBg,
      iconForeground: iconFg,
      onTap: () => context.push('/transaction/${t.id}'),
    );
  }

  Widget _signInPrompt(BuildContext context, MunoColors c) {
    final l10n = AppLocalizations.of(context);
    return MunoCard(
      child: Column(
        children: [
          Icon(Icons.lock_outline_rounded, size: 40, color: c.outline),
          const SizedBox(height: 12),
          Text(l10n.notLoggedIn, style: munoBody(14, c.onSurface, weight: FontWeight.w600)),
          const SizedBox(height: 16),
          MunoPrimaryButton(label: l10n.signIn, onPressed: () => context.go('/login')),
        ],
      ),
    );
  }

  // ---- helpers --------------------------------------------------------------
  Widget _walletCard(BuildContext context, MunoColors c, Wallet w, int index, Map<String, double> balances) {
    final colors = _walletBadgeColors(c, index);
    return MunoWalletCard(
      code: _walletCode(w.name),
      typeLabel: w.type,
      amount: CurrencyFormatter.format(balances[w.id] ?? w.initialBalance),
      codeBackground: colors.$1,
      codeForeground: colors.$2,
      onTap: () => context.push('/wallets/${w.id}/edit'),
    );
  }

  Category? _findCategory(List<Category> categories, String? id) {
    if (id == null) return null;
    for (final cat in categories) {
      if (cat.id == id) return cat;
    }
    return null;
  }

  String _walletName(List<Wallet> wallets, String? id) {
    if (id == null) return '';
    for (final w in wallets) {
      if (w.id == id) return w.name;
    }
    return '';
  }

  String _walletCode(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '—';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 3) {
      return parts.take(3).map((p) => p.isEmpty ? '' : p[0]).join().toUpperCase();
    }
    return trimmed.substring(0, trimmed.length >= 3 ? 3 : trimmed.length).toUpperCase();
  }

  (Color, Color) _walletBadgeColors(MunoColors c, int index) {
    switch (index % 3) {
      case 0:
        return (c.surfaceContainer, c.blue);
      case 1:
        return (c.surfaceHigh, c.ink);
      default:
        return (c.blueSoft, c.blue);
    }
  }
}

class _PeriodPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _PeriodPill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? c.ink : c.card,
          borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
          border: Border.all(color: selected ? c.ink : c.border),
          boxShadow: selected ? [BoxShadow(color: c.shadow, blurRadius: 8, offset: const Offset(0, 2))] : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: munoBody(12, selected ? c.onInk : c.onSurfaceVariant, weight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

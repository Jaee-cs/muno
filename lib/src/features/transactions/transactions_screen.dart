import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:muno/src/core/core.dart';
import 'package:intl/intl.dart';

enum _TxPeriod { all, today, week, month, specific }

/// Transactions history tab — reference "transactions_history" layout.
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  String _selectedType = 'all'; // all, income, expense, transfer
  _TxPeriod _selectedPeriod = _TxPeriod.month;
  DateTime? _specificDate;
  bool _isExporting = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(profileProvider).valueOrNull;
    final profileName = profile?.name ?? l10n.friendName;

    return MunoTabScaffold(
      bar: MunoTopBar(
        section: l10n.navTransactions,
        avatarInitials: profileName,
        avatarPhotoUrl: profile?.photoUrl,
        onAvatarTap: () => context.go('/profile'),
      ),
      child: _buildList(context),
    );
  }

  Widget _buildList(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);
    final transactionsAsync = ref.watch(transactionsProvider);
    final categories = ref.watch(categoriesProvider).valueOrNull ?? [];
    final wallets = ref.watch(walletsProvider).valueOrNull ?? [];

    return transactionsAsync.when(
      data: (transactions) {
        final filtered = transactions.where((t) {
          final matchesType = _selectedType == 'all' || t.type == _selectedType;
          return matchesType && _matchesPeriod(t.date);
        }).toList();

        // Net liquidity for the filtered period.
        double net = 0;
        for (final t in filtered) {
          if (t.isIncome) {
            net += t.amount;
          } else if (t.isExpense) {
            net -= t.amount;
          }
        }

        // Group by date.
        final grouped = <DateTime, List<Transaction>>{};
        for (final t in filtered) {
          final key = DateTime(t.date.year, t.date.month, t.date.day);
          grouped.putIfAbsent(key, () => []).add(t);
        }
        final sortedDates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

        return ListView(
          padding: kMunoTabPadding,
          children: [
            // Header
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.ledgerTitle, style: munoHeadline(24, c.onSurface)),
                      const SizedBox(height: 2),
                      Text(l10n.ledgerSubtitle, style: munoBody(13, c.onSurfaceVariant)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Period net card
            MunoCard(
              radius: MunoSizes.radiusRow,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.netThisMonth,
                          style: munoBody(10, c.onSurfaceVariant, weight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${net >= 0 ? '+' : '-'}${CurrencyFormatter.format(net.abs())}',
                          style: munoHeadline(20, net >= 0 ? c.green : c.onSurface),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: c.blue,
                      borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.receipt_long_rounded, size: 16, color: Colors.white),
                        const SizedBox(width: 6),
                        Text(
                          l10n.xTransactions(filtered.length),
                          style: munoBody(11, Colors.white, weight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // Filters - row 1: category
            Row(
              children: [
                Expanded(child: _FilterPill(label: l10n.all, selected: _selectedType == 'all', onTap: () => setState(() => _selectedType = 'all'), compact: true)),
                const SizedBox(width: 6),
                Expanded(child: _FilterPill(label: l10n.income, selected: _selectedType == 'income', onTap: () => setState(() => _selectedType = 'income'), compact: true)),
                const SizedBox(width: 6),
                Expanded(child: _FilterPill(label: l10n.expenses, selected: _selectedType == 'expense', onTap: () => setState(() => _selectedType = 'expense'), compact: true)),
                const SizedBox(width: 6),
                Expanded(child: _FilterPill(label: l10n.transfer, selected: _selectedType == 'transfer', onTap: () => setState(() => _selectedType = 'transfer'), compact: true)),
              ],
            ),
            const SizedBox(height: 8),
            // Filters - row 2: period (single horizontal row)
            Row(
              children: [
                Expanded(child: _FilterPill(label: l10n.all, selected: _selectedPeriod == _TxPeriod.all, onTap: () => setState(() => _selectedPeriod = _TxPeriod.all), compact: true, dense: true)),
                const SizedBox(width: 4),
                Expanded(child: _FilterPill(label: l10n.today, selected: _selectedPeriod == _TxPeriod.today, onTap: () => setState(() => _selectedPeriod = _TxPeriod.today), compact: true, dense: true)),
                const SizedBox(width: 4),
                Expanded(child: _FilterPill(label: l10n.thisWeek, selected: _selectedPeriod == _TxPeriod.week, onTap: () => setState(() => _selectedPeriod = _TxPeriod.week), compact: true, dense: true)),
                const SizedBox(width: 4),
                Expanded(child: _FilterPill(label: l10n.thisMonth, selected: _selectedPeriod == _TxPeriod.month, onTap: () => setState(() => _selectedPeriod = _TxPeriod.month), compact: true, dense: true)),
                const SizedBox(width: 4),
                Expanded(
                  child: _FilterPill(
                    label: _specificDate == null ? l10n.csvDate : DateFormat('dd/MM').format(_specificDate!),
                    selected: _selectedPeriod == _TxPeriod.specific,
                    onTap: _pickSpecificDate,
                    compact: true,
                    dense: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (filtered.isEmpty) ...[
              const SizedBox(height: 8),
              EmptyState(
                message: l10n.noTransactionsInPeriod,
                icon: Icons.receipt_long_outlined,
              ),
            ] else ...[
              // History feed
              Text(l10n.history, style: munoBody(10, c.onSurfaceVariant, weight: FontWeight.w600)),
              const SizedBox(height: 8),
              for (final date in sortedDates) ...[
                _dateGroup(context, c, date, grouped[date]!, categories, wallets),
                const SizedBox(height: 20),
              ],
            ],
            const SizedBox(height: 4),
            Center(
              child: _DownloadReportButton(
                label: l10n.downloadReport,
                loading: _isExporting,
                onTap: _exportCsv,
              ),
            ),
            const SizedBox(height: 8),
          ],
        );
      },
      loading: () => const Center(child: AppLoadingIndicator()),
      error: (e, _) => EmptyState(
        message: l10n.failedLoadTransactions(e),
        icon: Icons.error_outline,
        ctaText: l10n.retry,
        onCtaPressed: () => setState(() {}),
      ),
    );
  }

  Widget _dateGroup(
    BuildContext context,
    MunoColors c,
    DateTime date,
    List<Transaction> transactions,
    List<Category> categories,
    List<Wallet> wallets,
  ) {
    double dayNet = 0;
    for (final t in transactions) {
      if (t.isIncome) {
        dayNet += t.amount;
      } else if (t.isExpense) {
        dayNet -= t.amount;
      }
    }

    final label = _dayLabel(context, date);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isToday = DateTime(date.year, date.month, date.day) == today;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(label, style: munoBody(13, c.onSurface, weight: FontWeight.w600)),
            ),
            if (dayNet != 0)
              Text(
                '${dayNet > 0 ? '+' : '-'}${CurrencyFormatter.format(dayNet.abs())}',
                style: munoBody(13, dayNet > 0 ? c.green : c.onSurfaceVariant, weight: FontWeight.w500),
              ),
          ],
        ),
        const SizedBox(height: 8),
        MunoCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          radius: MunoSizes.radiusRow,
          child: Column(
            children: [
              for (var i = 0; i < transactions.length; i++) ...[
                _tile(context, c, transactions[i], categories, wallets, isToday),
                if (i != transactions.length - 1)
                  Divider(height: 1, thickness: 1, color: c.border.withValues(alpha: 0.6)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _dayLabel(BuildContext context, DateTime date) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final dateOnly = DateTime(date.year, date.month, date.day);
    if (dateOnly == today) return l10n.today;
    if (dateOnly == yesterday) return l10n.yesterday;
    return DateFormat('EEEE, dd MMM yyyy', Localizations.localeOf(context).languageCode).format(date);
  }

  Widget _tile(
    BuildContext context,
    MunoColors c,
    Transaction t,
    List<Category> categories,
    List<Wallet> wallets,
    bool isToday,
  ) {
    final isTransfer = t.isTransfer;
    final isIncome = t.isIncome;

    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);

    Category? cat;
    if (t.categoryId != null) {
      for (final c0 in categories) {
        if (c0.id == t.categoryId) {
          cat = c0;
          break;
        }
      }
    }

    String title;
    String subtitle;
    IconData icon;
    Color iconBg;
    Color iconFg;

    if (isTransfer) {
      title = l10n.transfer;
      icon = Icons.swap_horiz_rounded;
      iconBg = c.blueSoft;
      iconFg = c.blue;
      final from = _walletName(wallets, t.fromWalletId);
      final to = _walletName(wallets, t.toWalletId);
      subtitle = '$from → $to';
    } else {
      final catName = cat?.name ?? (isIncome ? l10n.income : l10n.expenses);
      final walletName = _walletName(wallets, t.walletId);
      title = catName;
      icon = munoIconFor(cat?.icon);
      iconBg = isIncome ? c.greenSoft : c.redSoft;
      iconFg = isIncome ? c.green : c.red;
      subtitle = walletName.isEmpty ? DateFormatter.formatShort(t.date, locale: locale) : '$catName • $walletName';
    }

    final amountText = isIncome
        ? '+${CurrencyFormatter.format(t.amount)}'
        : '-${CurrencyFormatter.format(t.amount)}';

    return MunoTransactionTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      amountText: amountText,
      amountColor: isIncome ? c.green : c.onSurface,
      statusText: DateFormat('HH:mm').format(t.date),
      statusColor: c.onSurfaceVariant,
      iconBackground: iconBg,
      iconForeground: iconFg,
      onTap: () => context.push('/transaction/${t.id}'),
    );
  }

  Future<void> _pickSpecificDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _specificDate ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1),
      locale: Localizations.localeOf(context),
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (date != null) {
      setState(() {
        _specificDate = DateTime(date.year, date.month, date.day);
        _selectedPeriod = _TxPeriod.specific;
      });
    }
  }

  String _walletName(List<Wallet> wallets, String? id) {
    if (id == null) return '';
    for (final w in wallets) {
      if (w.id == id) return w.name;
    }
    return '';
  }

  bool _matchesPeriod(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    switch (_selectedPeriod) {
      case _TxPeriod.all:
        return true;
      case _TxPeriod.today:
        return d == today;
      case _TxPeriod.week:
        final weekStart = today.subtract(Duration(days: today.weekday - 1)); // Monday
        final weekEnd = weekStart.add(const Duration(days: 6));
        return !d.isBefore(weekStart) && !d.isAfter(weekEnd);
      case _TxPeriod.month:
        return date.year == now.year && date.month == now.month;
      case _TxPeriod.specific:
        final s = _specificDate;
        if (s == null) return true;
        final sd = DateTime(s.year, s.month, s.day);
        return d == sd;
    }
  }

  Future<void> _exportCsv() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _isExporting = true);

    try {
      final transactions = ref.read(transactionsProvider).valueOrNull ?? [];
      final filtered = transactions.where((t) {
        final matchesType = _selectedType == 'all' || t.type == _selectedType;
        return matchesType && _matchesPeriod(t.date);
      }).toList();

      if (filtered.isEmpty) {
        if (mounted) AppSnackbar.showError(context, l10n.noDataToExport);
        return;
      }

      final categories = ref.read(categoriesProvider).valueOrNull ?? [];
      final wallets = ref.read(walletsProvider).valueOrNull ?? [];

      final csvData = <List<String>>[];
      csvData.add([l10n.csvDate, l10n.csvType, l10n.csvCategory, l10n.csvSource, l10n.csvDest, l10n.csvAmount, l10n.csvNote]);

      for (final t in filtered) {
        String categoryName = '-';
        if (t.categoryId != null) {
          for (final cat in categories) {
            if (cat.id == t.categoryId) {
              categoryName = cat.name;
              break;
            }
          }
        }

        String walletSource = '-';
        String walletDest = '-';
        if (t.isTransfer) {
          walletSource = _walletName(wallets, t.fromWalletId).isEmpty ? '-' : _walletName(wallets, t.fromWalletId);
          walletDest = _walletName(wallets, t.toWalletId).isEmpty ? '-' : _walletName(wallets, t.toWalletId);
        } else {
          walletSource = _walletName(wallets, t.walletId).isEmpty ? '-' : _walletName(wallets, t.walletId);
        }

        csvData.add([
          DateFormatter.formatForCsv(t.date),
          t.type,
          categoryName,
          walletSource,
          walletDest,
          t.amount.toStringAsFixed(0),
          t.note ?? '-',
        ]);
      }

      final csvString = csvData.map((row) => row.map((cell) => '"$cell"').join(',')).join('\n');
      final fileName =
          'muno_transactions_${DateFormat('yyyyMMdd').format(DateTime.now())}.csv';

      await Share.shareXFiles(
        [
          XFile.fromData(
            utf8.encode(csvString),
            mimeType: 'text/csv',
            name: fileName,
          ),
        ],
        text: l10n.exportShareText(fileName),
      );

      if (mounted) AppSnackbar.showSuccess(context, l10n.csvExported);
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, l10n.exportFailed(e));
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }
}

/// Small circular header button.
class _DownloadReportButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback onTap;
  const _DownloadReportButton({required this.label, required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    final bg = c.isDark ? const Color(0xFF1F4D3A) : const Color(0xFFDFF3E8);
    final fg = c.isDark ? const Color(0xFF9BE7C4) : const Color(0xFF2E7D5B);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: loading ? null : onTap,
        borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
            border: Border.all(color: fg.withValues(alpha: 0.25)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading)
                SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(fg)))
              else
                Icon(Icons.download_rounded, size: 18, color: fg),
              const SizedBox(width: 8),
              Text(label, style: munoBody(13, fg, weight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;
  final bool dense;
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.compact = false,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    final hPad = dense ? 4.0 : (compact ? 10.0 : 14.0);
    final vPad = dense ? 7.0 : (compact ? 7.0 : 8.0);
    final fontSize = dense ? 10.0 : (compact ? 11.0 : 12.0);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
        decoration: BoxDecoration(
          color: selected ? c.ink : c.card,
          borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
          border: Border.all(color: selected ? c.ink : c.border),
          boxShadow: selected ? [BoxShadow(color: c.shadow, blurRadius: 8, offset: const Offset(0, 2))] : null,
        ),
        child: Row(
          mainAxisSize: compact ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: munoBody(fontSize, selected ? c.onInk : c.onSurfaceVariant, weight: FontWeight.w600),
                ),
              ),
            ),
            if (selected && !dense) ...[
              const SizedBox(width: 5),
              Container(width: 5, height: 5, decoration: BoxDecoration(color: c.onInk, shape: BoxShape.circle)),
            ],
          ],
        ),
      ),
    );
  }
}


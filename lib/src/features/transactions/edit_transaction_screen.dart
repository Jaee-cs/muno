import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muno/src/core/core.dart';
import 'package:intl/intl.dart';

/// Edit transaction — same layout as [AddTransactionScreen].
class EditTransactionScreen extends ConsumerStatefulWidget {
  final String transactionId;

  const EditTransactionScreen({super.key, required this.transactionId});

  @override
  ConsumerState<EditTransactionScreen> createState() => _EditTransactionScreenState();
}

class _EditTransactionScreenState extends ConsumerState<EditTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  String _selectedType = 'expense';
  String? _selectedCategoryId;
  String? _selectedWalletId;
  String? _selectedFromWalletId;
  String? _selectedToWalletId;
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;
  bool _isInitialized = false;

  static const List<double> _presets = [10000, 50000, 100000, 500000];

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  int _typeIndex(String t) {
    switch (t) {
      case 'income':
        return 1;
      case 'transfer':
        return 2;
      default:
        return 0;
    }
  }

  void _setType(int index) {
    setState(() {
      _selectedType = switch (index) { 0 => 'expense', 1 => 'income', _ => 'transfer' };
      _selectedCategoryId = null;
      _selectedWalletId = null;
      _selectedFromWalletId = null;
      _selectedToWalletId = null;
    });
  }

  void _initializeFromTransaction(Transaction transaction) {
    if (_isInitialized) return;
    _selectedType = transaction.type;
    _amountController.text = transaction.amount.toStringAsFixed(0);
    _selectedDate = transaction.date;
    _noteController.text = transaction.note ?? '';
    _selectedCategoryId = transaction.categoryId;
    _selectedWalletId = transaction.walletId;
    _selectedFromWalletId = transaction.fromWalletId;
    _selectedToWalletId = transaction.toWalletId;
    _isInitialized = true;
  }

  void _addPreset(double value) {
    final current = double.tryParse(_amountController.text.replaceAll(',', '')) ?? 0;
    _amountController.text = (current + value).toStringAsFixed(0);
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      locale: Localizations.localeOf(context),
    );
    if (date != null) setState(() => _selectedDate = date);
  }

  Future<void> _handleSave() async {
    final l10n = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.replaceAll(',', '')) ?? 0;
    if (amount <= 0) return;

    setState(() => _isLoading = true);

    try {
      await ref.read(transactionsProvider.notifier).updateTransaction(
            transactionId: widget.transactionId,
            type: _selectedType,
            amount: amount,
            date: _selectedDate,
            note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
            categoryId: _selectedType == 'transfer' ? null : _selectedCategoryId,
            walletId: _selectedType == 'transfer' ? null : _selectedWalletId,
            fromWalletId: _selectedType == 'transfer' ? _selectedFromWalletId : null,
            toWalletId: _selectedType == 'transfer' ? _selectedToWalletId : null,
          );
      if (mounted) {
        AppSnackbar.showSuccess(context, l10n.transactionUpdated);
        context.pop();
      }
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);
    final transactionsAsync = ref.watch(transactionsProvider);
    final incomeCategories = ref.watch(activeIncomeCategoriesProvider).valueOrNull ?? [];
    final expenseCategories = ref.watch(activeExpenseCategoriesProvider).valueOrNull ?? [];
    final wallets = ref.watch(activeWalletsProvider).valueOrNull ?? [];

    final transactions = transactionsAsync.valueOrNull ?? [];
    Transaction? transaction;
    for (final t in transactions) {
      if (t.id == widget.transactionId) {
        transaction = t;
        break;
      }
    }
    if (transaction != null) _initializeFromTransaction(transaction);

    final categories = _selectedType == 'income' ? incomeCategories : expenseCategories;

    return MunoScaffold(
      bar: MunoTopBar(title: l10n.editTransaction, showBack: true),
      child: transaction == null
          ? EmptyState(message: l10n.transactionNotFound, icon: Icons.error_outline)
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(color: c.blue, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 8),
                      Text(l10n.updateNote, style: munoBody(11, c.blue, weight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  MunoSegment(
                    labels: [l10n.expenses, l10n.income, l10n.transfer],
                    selectedIndex: _typeIndex(_selectedType),
                    onChanged: _setType,
                  ),
                  const SizedBox(height: 16),
                  _amountCard(c),
                  const SizedBox(height: 16),

                  if (_selectedType == 'income' || _selectedType == 'expense') ...[
                    _buildCategorySelector(context, c, categories),
                    const SizedBox(height: 12),
                    _buildWalletSelector(
                      context,
                      c,
                      wallets,
                      selectedId: _selectedWalletId,
                      label: _selectedType == 'income' ? l10n.destinationWallet : l10n.sourceWallet,
                      onSelect: (id) => setState(() => _selectedWalletId = id),
                    ),
                  ] else ...[
                    _buildWalletSelector(
                      context,
                      c,
                      wallets,
                      selectedId: _selectedFromWalletId,
                      label: l10n.sourceWallet,
                      onSelect: (id) => setState(() => _selectedFromWalletId = id),
                    ),
                    const SizedBox(height: 12),
                    _buildWalletSelector(
                      context,
                      c,
                      wallets,
                      selectedId: _selectedToWalletId,
                      label: l10n.destinationWallet,
                      onSelect: (id) => setState(() => _selectedToWalletId = id),
                    ),
                  ],
                  const SizedBox(height: 12),

                  _selectorTile(
                    context,
                    c,
                    icon: Icons.calendar_month_rounded,
                    label: l10n.transactionDate,
                    value: DateFormat('EEEE, dd MMMM yyyy', Localizations.localeOf(context).languageCode).format(_selectedDate),
                    onTap: _pickDate,
                  ),
                  const SizedBox(height: 12),
                  _noteCard(c),
                  const SizedBox(height: 24),
                  MunoPrimaryButton(
                    label: l10n.saveChanges,
                    icon: Icons.check_rounded,
                    loading: _isLoading,
                    onPressed: _handleSave,
                  ),
                ],
              ),
            ),
    );
  }

  Widget _amountCard(MunoColors c) {
    final l10n = AppLocalizations.of(context);
    final amountColor = switch (_selectedType) {
      'income' => c.green,
      'expense' => c.red,
      _ => c.onSurface,
    };
    return MunoCard(
      radius: MunoSizes.radiusRow,
      child: Column(
        children: [
          Text(l10n.enterAmount, style: munoBody(12, c.onSurfaceVariant, weight: FontWeight.w500)),
          const SizedBox(height: 6),
          TextFormField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: munoDisplay(32, amountColor),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: '0',
              hintStyle: munoDisplay(32, c.outline).copyWith(fontWeight: FontWeight.w400),
              prefixText: 'Rp ',
              prefixStyle: munoDisplay(24, c.blue),
              contentPadding: const EdgeInsets.symmetric(vertical: 4),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) return l10n.amountRequired;
              final amount = double.tryParse(value.replaceAll(',', '')) ?? 0;
              if (amount <= 0) return l10n.amountMustBeGreaterThanZero;
              return null;
            },
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final p in _presets) _presetChip(c, p),
            ],
          ),
        ],
      ),
    );
  }

  Widget _presetChip(MunoColors c, double value) {
    return GestureDetector(
      onTap: () => _addPreset(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: c.cardLow,
          borderRadius: BorderRadius.circular(MunoSizes.radiusPill),
        ),
        child: Text(
          '+${value >= 1000 ? '${(value / 1000).toStringAsFixed(0)}rb' : value.toStringAsFixed(0)}',
          style: munoBody(11, c.onSurface, weight: FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildCategorySelector(
    BuildContext context,
    MunoColors c,
    List<Category> categories,
  ) {
    final l10n = AppLocalizations.of(context);
    if (categories.isEmpty) {
      return MunoCard(
        radius: MunoSizes.radiusRow,
        child: Row(
          children: [
            MunoIconBadge(icon: Icons.warning_amber_rounded, background: c.redSoft, foreground: c.red),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _selectedType == 'income'
                    ? l10n.noIncomeCategoriesHint
                    : l10n.noExpenseCategoriesHint,
                style: munoBody(13, c.onSurfaceVariant),
              ),
            ),
          ],
        ),
      );
    }
    final selected = _categoryById(categories, _selectedCategoryId);
    return _selectorTile(
      context,
      c,
      icon: munoIconFor(selected?.icon),
      iconColor: c.blue,
      label: _selectedType == 'income' ? l10n.catIncomeLabel : l10n.catExpenseLabel,
      value: selected?.name ?? '',
      hint: l10n.pickCategory,
      onTap: () => _pickCategory(categories),
    );
  }

  Future<void> _pickCategory(List<Category> categories) async {
    final l10n = AppLocalizations.of(context);
    final id = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PickerSheet<String>(
        title: l10n.pickCategoryTitle,
        options: [
          for (final cat in categories)
            PickerOption(value: cat.id, label: cat.name, icon: munoIconFor(cat.icon)),
        ],
        selectedValue: _selectedCategoryId,
        onSelect: (v) => Navigator.pop(ctx, v),
      ),
    );
    if (id != null) setState(() => _selectedCategoryId = id);
  }

  Widget _buildWalletSelector(
    BuildContext context,
    MunoColors c,
    List<Wallet> wallets, {
    required String? selectedId,
    required String label,
    required ValueChanged<String> onSelect,
  }) {
    final l10n = AppLocalizations.of(context);
    if (wallets.isEmpty) {
      return MunoCard(
        radius: MunoSizes.radiusRow,
        child: Row(
          children: [
            MunoIconBadge(icon: Icons.warning_amber_rounded, background: c.redSoft, foreground: c.red),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                l10n.noActiveWalletHint,
                style: munoBody(13, c.onSurfaceVariant),
              ),
            ),
          ],
        ),
      );
    }
    final selected = _walletById(wallets, selectedId);
    return _selectorTile(
      context,
      c,
      icon: Icons.account_balance_wallet_rounded,
      iconColor: c.blue,
      label: label,
      value: selected == null ? '' : '${selected.name} (${selected.type})',
      hint: l10n.pickWallet,
      onTap: () async {
        final id = await showModalBottomSheet<String>(
          context: context,
          backgroundColor: Colors.transparent,
          builder: (ctx) => PickerSheet<String>(
            title: label,
            options: [
              for (final w in wallets)
                PickerOption(value: w.id, label: '${w.name} (${w.type})', icon: munoIconFor(w.icon)),
            ],
            selectedValue: selectedId,
            onSelect: (v) => Navigator.pop(ctx, v),
          ),
        );
        if (id != null) onSelect(id);
      },
    );
  }

  Widget _selectorTile(
    BuildContext context,
    MunoColors c, {
    required IconData icon,
    required String label,
    required String value,
    required VoidCallback onTap,
    Color? iconColor,
    String? hint,
  }) {
    final l10n = AppLocalizations.of(context);
    return MunoCard(
      radius: MunoSizes.radiusRow,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          MunoIconBadge(icon: icon, background: c.cardLow, foreground: iconColor ?? c.blue, size: 40, radius: 10),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: munoBody(11, c.onSurfaceVariant, weight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(
                  value.isEmpty ? (hint ?? l10n.selectPlaceholder) : value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: munoBody(14, value.isEmpty ? c.outline : c.onSurface, weight: FontWeight.w600),
                ),
              ],
            ),
          ),
          Icon(Icons.expand_more_rounded, color: c.onSurfaceVariant),
        ],
      ),
    );
  }

  Widget _noteCard(MunoColors c) {
    final l10n = AppLocalizations.of(context);
    return MunoCard(
      radius: MunoSizes.radiusRow,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MunoIconBadge(icon: Icons.edit_note_rounded, background: c.cardLow, foreground: c.onSurfaceVariant, size: 40, radius: 10),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.noteOptional, style: munoBody(11, c.onSurfaceVariant, weight: FontWeight.w500)),
                const SizedBox(height: 4),
                TextField(
                  controller: _noteController,
                  maxLines: 2,
                  minLines: 1,
                  style: munoBody(14, c.onSurface),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: l10n.noteHint,
                    hintStyle: munoBody(14, c.outline),
                  ),
                ),
              ],
            ),
          ),
        ],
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

  Wallet? _walletById(List<Wallet> wallets, String? id) {
    if (id == null) return null;
    for (final w in wallets) {
      if (w.id == id) return w;
    }
    return null;
  }
}
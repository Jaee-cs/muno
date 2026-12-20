import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muno/src/core/core.dart';
import 'package:intl/intl.dart';

/// Add transaction — reference "add_transaction" layout with Muno branding.
class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key});

  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _amountFocus = FocusNode();
  final _noteController = TextEditingController();

  String _selectedType = 'expense'; // expense, income, transfer
  String? _selectedCategoryId;
  String? _selectedWalletId;
  String? _selectedFromWalletId;
  String? _selectedToWalletId;
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;

  static const List<double> _presets = [10000, 50000, 100000, 500000];

  @override
  void initState() {
    super.initState();
    // Rebuild so the "0" placeholder only shows while the field is unfocused.
    _amountFocus.addListener(_onAmountFocusChanged);
  }

  void _onAmountFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _amountFocus.removeListener(_onAmountFocusChanged);
    _amountFocus.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  /// Parses the displayed amount ("1.250.000") into a plain number (1250000).
  double _parseAmount(String text) =>
      double.tryParse(text.replaceAll('.', '').replaceAll(',', '')) ?? 0;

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

  void _resetForm() {
    setState(() {
      _amountController.clear();
      _noteController.clear();
      _selectedCategoryId = null;
      _selectedWalletId = null;
      _selectedFromWalletId = null;
      _selectedToWalletId = null;
      _selectedDate = DateTime.now();
    });
  }

  void _addPreset(double value) {
    final current = _parseAmount(_amountController.text);
    final text = RupiahInputFormatter.group((current + value).toStringAsFixed(0));
    _amountController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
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

    final amount = _parseAmount(_amountController.text);
    if (amount <= 0) {
      _amountFocus.requestFocus();
      AppSnackbar.showError(
        context,
        _amountController.text.isEmpty ? l10n.amountRequired : l10n.amountMustBeGreaterThanZero,
      );
      return;
    }

    if (_selectedType == 'transfer') {
      if (_selectedFromWalletId == null || _selectedToWalletId == null) {
        AppSnackbar.showError(context, l10n.transferSelectWallets);
        return;
      }
      if (_selectedFromWalletId == _selectedToWalletId) {
        AppSnackbar.showError(context, l10n.transferSameWallet);
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      await ref.read(transactionsProvider.notifier).addTransaction(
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
        AppSnackbar.showSuccess(context, l10n.transactionSaved);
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
    final incomeCategories = ref.watch(activeIncomeCategoriesProvider).valueOrNull ?? [];
    final expenseCategories = ref.watch(activeExpenseCategoriesProvider).valueOrNull ?? [];
    final wallets = ref.watch(activeWalletsProvider).valueOrNull ?? [];

    final categories =
        _selectedType == 'income' ? incomeCategories : expenseCategories;

    return MunoScaffold(
      bar: MunoTopBar(title: l10n.addTransaction, showBack: true),
      child: Form(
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
                Text(l10n.entryNote, style: munoBody(11, c.blue, weight: FontWeight.w600)),
                const Spacer(),
                TextButton.icon(
                  onPressed: _resetForm,
                  style: TextButton.styleFrom(
                    foregroundColor: c.onSurfaceVariant,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.restart_alt_rounded, size: 16),
                  label: Text(l10n.reset, style: munoBody(12, c.onSurfaceVariant, weight: FontWeight.w500)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            MunoSegment(
              labels: [l10n.expenses, l10n.income, l10n.transfer],
              selectedIndex: _typeIndex(_selectedType),
              onChanged: _setType,
            ),
            if (_selectedType == 'transfer') ...[
              const SizedBox(height: 12),
              _transferInfo(c),
            ],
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
              label: l10n.saveTransaction,
              icon: Icons.check_rounded,
              loading: _isLoading,
              onPressed: _handleSave,
            ),
          ],
        ),
      ),
    );
  }

  // ---- Transfer info --------------------------------------------------------
  /// Short explanation shown only for Transfer: it moves balance between the
  /// user's own wallets and is neither income nor expense.
  Widget _transferInfo(MunoColors c) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.blueSoft,
        borderRadius: BorderRadius.circular(MunoSizes.radiusRow),
        border: Border.all(color: c.blue.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.swap_horiz_rounded, size: 18, color: c.blue),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.transferInfoTitle,
                  style: munoBody(12, c.blue, weight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(l10n.transferInfoDesc, style: munoBody(11, c.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---- Amount ---------------------------------------------------------------
  Widget _amountCard(MunoColors c) {
    final l10n = AppLocalizations.of(context);
    final amountColor = switch (_selectedType) {
      'income' => c.green,
      'expense' => c.red,
      _ => c.onSurface,
    };
    final focused = _amountFocus.hasFocus;
    return MunoCard(
      radius: MunoSizes.radiusRow,
      child: Column(
        children: [
          Text(l10n.enterAmount, style: munoBody(12, c.onSurfaceVariant, weight: FontWeight.w500)),
          const SizedBox(height: 6),
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => _amountFocus.requestFocus(),
            child: SizedBox(
              height: 52,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Prefix is a separate widget, so it is always visible and
                  // never part of the controller's numeric value.
                  Text('Rp', style: munoDisplay(24, c.blue)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: IntrinsicWidth(
                      child: TextFormField(
                        controller: _amountController,
                        focusNode: _amountFocus,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        textAlign: TextAlign.center,
                        inputFormatters: [RupiahInputFormatter()],
                        style: munoDisplay(32, amountColor).copyWith(fontFamilyFallback: null),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          // "0" only as placeholder: hidden as soon as focused.
                          hintText: focused ? null : '0',
                          hintStyle: munoDisplay(32, c.outline).copyWith(fontWeight: FontWeight.w400),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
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

  // ---- Category -------------------------------------------------------------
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

  // ---- Wallet ---------------------------------------------------------------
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

  // ---- Shared tiles ---------------------------------------------------------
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

  // ---- helpers --------------------------------------------------------------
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

/// A selectable option for [PickerSheet].
class PickerOption<T> {
  final T value;
  final String label;
  final IconData icon;
  const PickerOption({required this.value, required this.label, required this.icon});
}

/// Rounded bottom sheet with a list of tappable options.
class PickerSheet<T> extends StatelessWidget {
  final String title;
  final List<PickerOption<T>> options;
  final T? selectedValue;
  final ValueChanged<T> onSelect;

  const PickerSheet({
    super.key,
    required this.title,
    required this.options,
    required this.selectedValue,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final c = MunoColors.of(context);
    return Container(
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
                    onTap: () => Navigator.pop(context),
                    child: Icon(Icons.close_rounded, color: c.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: c.border),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final option = options[index];
                  final selected = option.value == selectedValue;
                  return InkWell(
                    onTap: () => onSelect(option.value),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
                      child: Row(
                        children: [
                          MunoIconBadge(
                            icon: option.icon,
                            background: selected ? c.cardLow : c.surfaceContainer,
                            foreground: selected ? c.blue : c.onSurfaceVariant,
                            size: 38,
                            radius: 10,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              option.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: munoBody(15, selected ? c.onSurface : c.onSurfaceVariant, weight: selected ? FontWeight.w600 : FontWeight.w400),
                            ),
                          ),
                          if (selected)
                            Icon(Icons.check_circle_rounded, size: 20, color: c.blue),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

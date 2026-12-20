import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muno/src/core/core.dart';

/// Add/Edit category screen.
class AddEditCategoryScreen extends ConsumerStatefulWidget {
  final String? categoryId;

  const AddEditCategoryScreen({super.key, this.categoryId});

  @override
  ConsumerState<AddEditCategoryScreen> createState() => _AddEditCategoryScreenState();
}

class _AddEditCategoryScreenState extends ConsumerState<AddEditCategoryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  String _selectedType = 'expense';
  String _selectedIcon = 'category';
  bool _isLoading = false;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.categoryId != null;
    if (_isEditing) {
      _loadCategory();
    }
  }

  Future<void> _loadCategory() async {
    final categoryId = widget.categoryId!;
    final categories = ref.read(categoriesProvider).valueOrNull ?? [];
    Category? category;
    for (final c in categories) {
      if (c.id == categoryId) {
        category = c;
        break;
      }
    }
    if (category != null) {
      _nameController.text = category.name;
      _selectedType = category.type;
      _selectedIcon = category.icon;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    setState(() => _isLoading = true);

    try {
      if (_isEditing) {
        await ref.read(categoriesProvider.notifier).updateCategory(
              categoryId: widget.categoryId!,
              name: name,
              type: _selectedType,
              icon: _selectedIcon,
            );
      } else {
        await ref.read(categoriesProvider.notifier).addCategory(
              name: name,
              type: _selectedType,
              icon: _selectedIcon,
            );
      }
      if (mounted) {
        AppSnackbar.showSuccess(context, AppLocalizations.of(context).categorySaved);
        context.pop();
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
      title: l10n.deleteCategoryTitle,
      content: l10n.deleteCategoryBody,
      confirmText: l10n.delete,
      cancelText: l10n.cancel,
      isDestructive: true,
    );
    if (confirmed == true && context.mounted) {
      try {
        await ref.read(categoriesProvider.notifier).deleteCategory(widget.categoryId!);
        if (mounted) {
          AppSnackbar.showSuccess(context, AppLocalizations.of(context).categoryDeleted);
          context.pop();
        }
      } catch (e) {
        if (mounted) AppSnackbar.showError(context, e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);

    return MunoScaffold(
      bar: MunoTopBar(title: _isEditing ? l10n.editCategory : l10n.addCategory, showBack: true),
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            MunoFieldLabel(l10n.categoryType),
            MunoSegment(
              labels: [l10n.expenses, l10n.income],
              selectedIndex: _selectedType == 'income' ? 1 : 0,
              onChanged: (i) => setState(() => _selectedType = i == 0 ? 'expense' : 'income'),
            ),
            const SizedBox(height: 18),
            MunoFieldLabel(l10n.categoryName),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              style: munoBody(15, c.onSurface),
              decoration: munoInputDecoration(
                context,
                hint: l10n.categoryNameHint,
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
              label: _isEditing ? l10n.saveChanges : l10n.saveCategory,
              icon: Icons.check_rounded,
              loading: _isLoading,
              onPressed: _handleSave,
            ),
            if (_isEditing) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _handleDelete,
                icon: Icon(Icons.delete_outline, size: 18, color: c.red),
                label: Text(l10n.deleteCategory, style: munoBody(14, c.red, weight: FontWeight.w600)),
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
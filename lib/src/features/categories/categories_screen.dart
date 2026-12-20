import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:muno/src/core/core.dart';

/// Categories screen — reference "categories_accounts" categories tab.
class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  int _selectedSegment = 1; // 0 = income, 1 = expense (expense default, most used)

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = MunoColors.of(context);
    final categoriesAsync = ref.watch(categoriesProvider);

    return MunoScaffold(
      bar: MunoTopBar(title: l10n.categoriesTitle, showBack: true),
      child: categoriesAsync.when(
        data: (categories) => _content(context, c, categories),
        loading: () => const Center(child: AppLoadingIndicator()),
        error: (e, _) => EmptyState(
          message: l10n.failedLoadCategories(e),
          icon: Icons.error_outline,
          ctaText: l10n.retry,
          onCtaPressed: () => setState(() {}),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, MunoColors c, List<Category> categories) {
    final l10n = AppLocalizations.of(context);
    final filtered = categories
        .where((cat) => _selectedSegment == 0 ? cat.type == 'income' : cat.type == 'expense')
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        MunoSegment(
          labels: [l10n.income, l10n.expenses],
          selectedIndex: _selectedSegment,
          onChanged: (i) => setState(() => _selectedSegment = i),
        ),
        const SizedBox(height: 20),
        MunoSectionHeader(
          title: _selectedSegment == 0 ? l10n.catIncomeLabel : l10n.catExpenseLabel,
          trailing: Text(l10n.nCategories(filtered.length), style: munoBody(11, c.onSurfaceVariant)),
        ),
        if (filtered.isEmpty)
          MunoCard(
            child: Column(
              children: [
                Icon(Icons.category_outlined, size: 44, color: c.outline),
                const SizedBox(height: 12),
                Text(
                  _selectedSegment == 0 ? l10n.noIncomeCategories : l10n.noExpenseCategories,
                  style: munoBody(14, c.onSurface, weight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(l10n.createCategoryHint, style: munoBody(12, c.onSurfaceVariant)),
              ],
            ),
          )
        else
          MunoCard(
            radius: MunoSizes.radiusPanel,
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                for (var i = 0; i < filtered.length; i++) ...[
                  _categoryTile(context, c, filtered[i]),
                  if (i != filtered.length - 1)
                    Divider(height: 1, thickness: 1, color: c.border.withValues(alpha: 0.6)),
                ],
              ],
            ),
          ),
        const SizedBox(height: 16),
        MunoPrimaryButton(
          label: l10n.addCategory,
          icon: Icons.add_rounded,
          onPressed: () => context.push('/categories/add'),
        ),
      ],
    );
  }

  Widget _categoryTile(BuildContext context, MunoColors c, Category category) {
    final l10n = AppLocalizations.of(context);
    final isIncome = category.type == 'income';
    return InkWell(
      onTap: () => context.push('/categories/${category.id}/edit'),
      borderRadius: BorderRadius.circular(MunoSizes.radiusRow),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            MunoIconBadge(
              icon: munoIconFor(category.icon),
              background: isIncome ? c.greenSoft : c.blueSoft,
              foreground: isIncome ? c.green : c.blue,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: munoBody(14, c.onSurface, weight: FontWeight.w600),
              ),
            ),
            if (!category.isActive) ...[
              MunoPill(text: l10n.statusInactive, background: c.surfaceContainer, foreground: c.outline),
              const SizedBox(width: 8),
            ],
            if (category.isDefault) ...[
              MunoPill(text: l10n.statusDefault, background: c.blueSoft, foreground: c.blue),
              const SizedBox(width: 8),
            ],
            Icon(Icons.chevron_right_rounded, color: c.outline),
          ],
        ),
      ),
    );
  }
}
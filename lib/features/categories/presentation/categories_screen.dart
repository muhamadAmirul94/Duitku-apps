import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../transactions/domain/category.dart';
import '../../transactions/domain/transaction_type.dart';
import '../../transactions/presentation/category_visuals.dart';
import '../application/category_providers.dart';

/// Manage categories: reorder active ones, open one to edit, restore
/// archived ones.
class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  TransactionType _type = TransactionType.expense;

  /// Local copy so a drag shows its result immediately.
  List<Category>? _order;

  Future<void> _onReorder(List<Category> items, int oldIndex, int newIndex) async {
    final list = [...items];
    final moved = list.removeAt(oldIndex);
    // onReorderItem already adjusts newIndex for the removed item.
    list.insert(newIndex, moved);
    setState(() => _order = list);
    try {
      await ref.read(categoryActionsProvider).reorder([for (final c in list) c.id]);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showMessage(AppLocalizations.of(context).saveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final active = ref.watch(categoriesProvider(_type));
    final archived = ref.watch(archivedCategoriesProvider(_type)).value ?? const <Category>[];

    // Drop the local order once the database reflects it (or data changed).
    final fresh = active.value;
    if (_order != null && fresh != null && _sameIds(_order!, fresh)) _order = null;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.manageCategories),
        actions: [
          IconButton(
            tooltip: l10n.newCategory,
            onPressed: () => context.push(Routes.newCategory(_type.dbValue)),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<TransactionType>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: TransactionType.expense, label: Text(l10n.expense)),
                  ButtonSegment(value: TransactionType.income, label: Text(l10n.income)),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() {
                  _type = s.first;
                  _order = null;
                }),
              ),
            ),
          ),
          Expanded(
            child: active.when(
              skipLoadingOnReload: true,
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => ErrorState(onRetry: () => ref.invalidate(categoriesProvider(_type))),
              data: (data) {
                final items = _order ?? data;
                return ReorderableListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  buildDefaultDragHandles: false,
                  itemCount: items.length,
                  onReorderItem: (o, n) => _onReorder(items, o, n),
                  header: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                    child: Text(
                      l10n.reorderHint,
                      style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                    ),
                  ),
                  itemBuilder: (context, i) => _CategoryRow(
                    key: ValueKey(items[i].id),
                    category: items[i],
                    index: i,
                    onTap: () => context.push(Routes.editCategory(items[i].id)),
                  ),
                  footer: archived.isEmpty ? null : _ArchivedSection(categories: archived),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static bool _sameIds(List<Category> a, List<Category> b) =>
      a.length == b.length && [for (var i = 0; i < a.length; i++) a[i].id == b[i].id].every((x) => x);
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({super.key, required this.category, required this.index, required this.onTap});

  final Category category;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onTap,
          leading: CategoryAvatar(category: category, size: 40),
          title: Text(category.label(l10n), style: Theme.of(context).textTheme.titleSmall),
          trailing: ReorderableDragStartListener(
            index: index,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(Icons.drag_handle_rounded, semanticLabel: l10n.reorderHandle),
            ),
          ),
        ),
      ),
    );
  }
}

class _ArchivedSection extends ConsumerWidget {
  const _ArchivedSection({required this.categories});

  final List<Category> categories;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 4),
          child: Text(l10n.archivedLabel, style: theme.textTheme.titleMedium),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
          child: Text(
            l10n.archivedCategoriesHint,
            style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
          ),
        ),
        Card(
          child: Column(
            children: [
              for (final c in categories)
                ListTile(
                  onTap: () => context.push(Routes.editCategory(c.id)),
                  leading: Opacity(opacity: 0.5, child: CategoryAvatar(category: c, size: 40)),
                  title: Text(c.label(l10n)),
                  trailing: TextButton(
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        await ref.read(categoryActionsProvider).setArchived(c.id, archived: false);
                        messenger.showMessage(l10n.categoryRestored);
                      } catch (_) {
                        messenger.showMessage(l10n.saveFailed);
                      }
                    },
                    child: Text(l10n.restoreCategory),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

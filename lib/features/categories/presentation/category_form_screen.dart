import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../transactions/domain/category.dart';
import '../../transactions/domain/transaction_type.dart';
import '../../transactions/presentation/category_visuals.dart';
import '../application/category_providers.dart';
import '../data/category_repository.dart';

/// Create a custom category of [type], or edit one when [categoryId] is set.
class CategoryFormScreen extends ConsumerWidget {
  const CategoryFormScreen({super.key, this.type = TransactionType.expense, this.categoryId});

  final TransactionType type;
  final int? categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (categoryId == null) return _CategoryForm(type: type);
    final category = ref.watch(categoryByIdProvider(categoryId!));
    return category.when(
      skipLoadingOnReload: true,
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(onRetry: () => ref.invalidate(categoryByIdProvider(categoryId!))),
      ),
      data: (c) => c == null
          ? Scaffold(
              appBar: AppBar(),
              body: ErrorState(onRetry: () => context.pop()),
            )
          : _CategoryForm(type: c.type, existing: c),
    );
  }
}

class _CategoryForm extends ConsumerStatefulWidget {
  const _CategoryForm({required this.type, this.existing});

  final TransactionType type;
  final Category? existing;

  @override
  ConsumerState<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends ConsumerState<_CategoryForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  late String _icon = widget.existing?.iconKey ?? 'other';
  late Color _color = widget.existing?.color ?? categoryColorChoices.first;
  bool _saving = false;
  bool _initialised = false;

  Category? get _existing => widget.existing;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialised) {
      // Built-in categories show their translated name until renamed.
      _name.text = _existing?.label(AppLocalizations.of(context)) ?? '';
      _initialised = true;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Returns null when a built-in category keeps its default (translated) name.
  String? _nameToSave(AppLocalizations l10n) {
    final name = _name.text.trim();
    final c = _existing;
    if (c != null && c.isSystem && !c.isRenamed && name == c.label(l10n)) return null;
    return name;
  }

  Future<void> _run(Future<void> Function() op, String successMessage, {bool pop = true}) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await op();
      if (!mounted) return;
      if (pop) context.pop();
      messenger.showMessage(successMessage);
    } on CategoryInUseException catch (e) {
      messenger.showMessage(AppLocalizations.of(context).categoryInUse(e.transactionCount));
    } catch (_) {
      messenger.showMessage(AppLocalizations.of(context).saveFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) return;
    final draft = CategoryDraft(name: _nameToSave(l10n), iconKey: _icon, colorValue: _color.toARGB32());
    final actions = ref.read(categoryActionsProvider);
    await _run(
      () => _existing == null ? actions.create(widget.type, draft) : actions.update(_existing!.id, draft),
      l10n.categorySaved,
    );
  }

  Future<void> _resetName() async {
    final l10n = AppLocalizations.of(context);
    await _run(() => ref.read(categoryActionsProvider).resetName(_existing!.id), l10n.categorySaved);
  }

  Future<void> _toggleArchive() async {
    final l10n = AppLocalizations.of(context);
    final archive = !_existing!.isArchived;
    await _run(
      () => ref.read(categoryActionsProvider).setArchived(_existing!.id, archived: archive),
      archive ? l10n.categoryArchived : l10n.categoryRestored,
    );
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteCategoryTitle),
        content: Text(l10n.deleteCategoryBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() => ref.read(categoryActionsProvider).delete(_existing!.id), l10n.categoryDeleted);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final c = _existing;
    final preview = Category(
      id: c?.id ?? 0,
      type: widget.type,
      systemKey: null,
      customName: _name.text,
      iconKey: _icon,
      color: _color,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(c == null ? l10n.newCategory : l10n.editCategory),
        actions: [
          if (c != null)
            PopupMenuButton<String>(
              enabled: !_saving,
              onSelected: (v) => switch (v) {
                'archive' => _toggleArchive(),
                'delete' => _delete(),
                _ => null,
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'archive',
                  child: Text(c.isArchived ? l10n.restoreCategory : l10n.archiveCategory),
                ),
                if (!c.isSystem)
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(l10n.delete, style: TextStyle(color: theme.colorScheme.error)),
                  ),
              ],
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Center(child: CategoryAvatar(category: preview, size: 72)),
            const SizedBox(height: 24),
            TextFormField(
              controller: _name,
              maxLength: Category.maxNameLength,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(labelText: l10n.categoryNameLabel),
              validator: (v) => (v == null || v.trim().isEmpty) ? l10n.categoryNameRequired : null,
            ),
            if (c != null && c.isRenamed)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _saving ? null : _resetName,
                  icon: const Icon(Icons.restart_alt_rounded, size: 18),
                  label: Text(l10n.resetName),
                ),
              ),
            const SizedBox(height: 12),
            Text(l10n.categoryColorLabel, style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final color in categoryColorChoices)
                  Semantics(
                    button: true,
                    selected: color.toARGB32() == _color.toARGB32(),
                    child: GestureDetector(
                      onTap: () => setState(() => _color = color),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: color.toARGB32() == _color.toARGB32()
                                ? theme.colorScheme.onSurface
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: color.toARGB32() == _color.toARGB32()
                            ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text(l10n.categoryIconLabel, style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final entry in categoryIcons.entries)
                  Semantics(
                    button: true,
                    selected: entry.key == _icon,
                    label: entry.key,
                    child: InkWell(
                      onTap: () => setState(() => _icon = entry.key),
                      borderRadius: BorderRadius.circular(14),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: entry.key == _icon
                              ? _color.withValues(alpha: 0.18)
                              : theme.colorScheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: entry.key == _icon ? _color : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          entry.value,
                          color: entry.key == _icon ? _color : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 12 + MediaQuery.viewInsetsOf(context).bottom),
          child: FilledButton(onPressed: _saving ? null : _save, child: Text(l10n.save)),
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../categories/application/category_providers.dart';
import '../../transactions/domain/category.dart';
import '../../transactions/domain/transaction_type.dart';
import '../../transactions/presentation/category_visuals.dart';
import '../application/budget_providers.dart';
import '../data/budget_repository.dart';
import '../domain/budget.dart';
import 'widgets/budget_visuals.dart';

/// Create a budget, or edit one when [budgetId] is given.
class BudgetFormScreen extends ConsumerWidget {
  const BudgetFormScreen({super.key, this.budgetId});

  final int? budgetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (budgetId == null) return const _BudgetForm();
    final budget = ref.watch(budgetByIdProvider(budgetId!));
    return budget.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(onRetry: () => ref.invalidate(budgetByIdProvider(budgetId!))),
      ),
      data: (b) => b == null
          ? Scaffold(
              appBar: AppBar(),
              body: ErrorState(onRetry: () => context.pop()),
            )
          : _BudgetForm(existing: b),
    );
  }
}

/// Sentinel for the overall budget in the target picker.
const _overall = -1;

class _BudgetForm extends ConsumerStatefulWidget {
  const _BudgetForm({this.existing});

  final Budget? existing;

  @override
  ConsumerState<_BudgetForm> createState() => _BudgetFormState();
}

class _BudgetFormState extends ConsumerState<_BudgetForm> {
  final _formKey = GlobalKey<FormState>();
  final _scroll = ScrollController();
  late final TextEditingController _amount = TextEditingController(
    text: widget.existing == null ? '' : Money.toInputText(widget.existing!.amountSen),
  );
  late bool _rollover = widget.existing?.rollover ?? false;
  int? _target; // category id, _overall, or null when not chosen
  bool _targetError = false;
  bool _saving = false;

  bool get _isEdit => widget.existing != null;

  @override
  void dispose() {
    _scroll.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final validForm = _formKey.currentState!.validate();
    setState(() => _targetError = !_isEdit && _target == null);
    if (!validForm || _targetError) {
      // Errors sit under the target list; bring the first one into view.
      await _scroll.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      return;
    }

    final amount = Money.parseToSen(_amount.text)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final actions = ref.read(budgetActionsProvider);
      if (_isEdit) {
        await actions.update(widget.existing!.id, amountSen: amount, rollover: _rollover);
      } else {
        await actions.create(
          BudgetDraft(
            categoryId: _target == _overall ? null : _target,
            amountSen: amount,
            rollover: _rollover,
          ),
        );
      }
      if (!mounted) return;
      context.pop();
      messenger.showMessage(l10n.budgetSaved);
    } on BudgetExistsException {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showMessage(l10n.budgetExists);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showMessage(l10n.saveFailed);
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteBudgetTitle),
        content: Text(l10n.deleteBudgetBody),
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
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(budgetActionsProvider).delete(widget.existing!.id);
      if (!mounted) return;
      context.pop();
      messenger.showMessage(l10n.budgetDeleted);
    } catch (_) {
      messenger.showMessage(l10n.saveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? l10n.editBudget : l10n.newBudget),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: l10n.delete,
              onPressed: _saving ? null : _delete,
              icon: Icon(Icons.delete_outline_rounded, color: theme.colorScheme.error),
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text(l10n.budgetAmountLabel, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('budgetAmountField'),
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [AmountInputFormatter()],
              style: theme.textTheme.headlineMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                hintText: '0.00',
                prefixIcon: Padding(
                  padding: const EdgeInsets.only(left: 18, right: 8),
                  child: Text(Money.symbol, style: theme.textTheme.headlineSmall),
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
              ),
              validator: (v) {
                final sen = Money.parseToSen(v ?? '');
                return (sen == null || sen <= 0) ? l10n.amountInvalid : null;
              },
            ),
            const SizedBox(height: 28),
            Text(l10n.budgetFor, style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            if (_isEdit) _FixedTarget(budget: widget.existing!) else _targetPicker(l10n),
            if (_targetError)
              Padding(
                padding: const EdgeInsets.only(top: 8, left: 4),
                child: Text(
                  l10n.categoryRequired,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                ),
              ),
            const SizedBox(height: 20),
            Card(
              child: SwitchListTile(
                value: _rollover,
                onChanged: (v) => setState(() => _rollover = v),
                secondary: const Icon(Icons.redo_rounded),
                title: Text(l10n.rolloverTitle, style: theme.textTheme.titleSmall),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(l10n.rolloverBody, style: TextStyle(color: context.finance.subtleText)),
                ),
              ),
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

  Widget _targetPicker(AppLocalizations l10n) {
    final categories = ref.watch(categoriesProvider(TransactionType.expense));
    final budgets = ref.watch(budgetsProvider);
    if (!categories.hasValue || !budgets.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    final taken = {for (final b in budgets.requireValue) b.category?.id ?? _overall};
    final available = categories.requireValue.where((c) => !taken.contains(c.id)).toList();
    final overallTaken = taken.contains(_overall);

    if (overallTaken && available.isEmpty) {
      return Text(l10n.allCategoriesBudgeted);
    }
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        if (!overallTaken)
          _TargetChip(
            label: l10n.overallBudgetSubtitle,
            icon: Icons.account_balance_wallet_rounded,
            color: Theme.of(context).colorScheme.primary,
            selected: _target == _overall,
            onSelected: () => _select(_overall),
          ),
        for (final c in available)
          _TargetChip(
            label: c.label(l10n),
            icon: c.icon,
            color: c.color,
            selected: _target == c.id,
            onSelected: () => _select(c.id),
          ),
      ],
    );
  }

  void _select(int target) => setState(() {
    _target = target;
    _targetError = false;
  });
}

class _TargetChip extends StatelessWidget {
  const _TargetChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      avatar: Icon(icon, size: 18, color: selected ? Colors.white : color),
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: color,
      labelStyle: TextStyle(
        fontFamily: AppTheme.fontFamily,
        fontWeight: FontWeight.w600,
        color: selected ? Colors.white : Theme.of(context).colorScheme.onSurface,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: (_) => onSelected(),
    );
  }
}

class _FixedTarget extends StatelessWidget {
  const _FixedTarget({required this.budget});

  final Budget budget;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final Category? category = budget.category;
    return Row(
      children: [
        if (category != null)
          CategoryAvatar(category: category, size: 40)
        else
          Icon(Icons.account_balance_wallet_rounded, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Text(budget.title(l10n), style: Theme.of(context).textTheme.titleMedium),
      ],
    );
  }
}

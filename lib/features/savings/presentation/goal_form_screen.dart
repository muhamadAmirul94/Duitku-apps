import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../settings/application/settings_controller.dart';
import '../../wallets/application/wallet_providers.dart';
import '../../wallets/domain/wallet.dart';
import '../../wallets/presentation/wallet_visuals.dart';
import '../application/savings_providers.dart';
import '../domain/goal.dart';
import 'savings_visuals.dart';

/// Add a savings goal, or edit one when [goalId] is set.
class GoalFormScreen extends ConsumerWidget {
  const GoalFormScreen({super.key, this.goalId});

  final int? goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (goalId == null) return const _GoalForm();
    final goal = ref.watch(goalByIdProvider(goalId!));
    return goal.when(
      skipLoadingOnReload: true,
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(onRetry: () => ref.invalidate(goalByIdProvider(goalId!))),
      ),
      data: (g) => g == null
          ? Scaffold(
              appBar: AppBar(),
              body: ErrorState(onRetry: () => context.pop()),
            )
          : _GoalForm(existing: g),
    );
  }
}

class _GoalForm extends ConsumerStatefulWidget {
  const _GoalForm({this.existing});

  final Goal? existing;

  @override
  ConsumerState<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends ConsumerState<_GoalForm> {
  final _formKey = GlobalKey<FormState>();
  late GoalKind _kind = widget.existing?.kind ?? GoalKind.emergency;
  late final TextEditingController _name = TextEditingController(text: widget.existing?.name ?? '');
  late final TextEditingController _target = TextEditingController(
    text: widget.existing == null ? '' : Money.toInputText(widget.existing!.targetSen),
  );
  final _saved = TextEditingController();
  late int? _targetDate = widget.existing?.targetDate;
  late int? _walletId = widget.existing?.walletId;
  bool _saving = false;

  // The name follows the chosen kind until the user types their own.
  bool _autoName = true;

  Goal? get _existing => widget.existing;

  @override
  void initState() {
    super.initState();
    _autoName = _existing == null;
    _target.addListener(() => setState(() {}));
    _saved.addListener(() => setState(() {}));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_autoName && _name.text.isEmpty) _name.text = _kind.label(AppLocalizations.of(context));
  }

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _saved.dispose();
    super.dispose();
  }

  void _setKind(GoalKind kind) {
    setState(() {
      _kind = kind;
      if (_autoName) _name.text = kind.label(AppLocalizations.of(context));
    });
  }

  Future<void> _pickDate() async {
    final now = ref.read(clockProvider)();
    final current = _targetDate == null ? null : AppDates.fromDateKey(_targetDate!);
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime(now.year + 1, now.month, now.day),
      firstDate: AppDates.startOfDay(now),
      lastDate: DateTime(now.year + 40, 12, 31),
    );
    if (picked != null) setState(() => _targetDate = AppDates.dateKey(picked));
  }

  /// "Save RM X a month" for the figures typed so far.
  GoalStatus? get _preview {
    final target = Money.parseToSen(_target.text);
    final date = _targetDate;
    if (target == null || target <= 0 || date == null) return null;
    final saved = _existing == null ? (Money.parseToSen(_saved.text) ?? 0) : null;
    if (saved == null) return null;
    final now = ref.read(clockProvider)();
    final status = GoalStatus(
      goal: Goal(
        id: 0,
        kind: _kind,
        name: '',
        targetSen: target,
        targetDate: date,
        walletId: null,
        archivedAt: null,
        createdAt: now,
      ),
      savedSen: saved,
      savedBeforeMonthSen: saved,
      today: AppDates.startOfDay(now),
    );
    return status.monthlyNeedSen == null ? null : status;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final draft = GoalDraft(
      kind: _kind,
      name: _name.text,
      targetSen: Money.parseToSen(_target.text)!,
      targetDate: _targetDate,
      walletId: _walletId,
    );
    setState(() => _saving = true);
    try {
      final actions = ref.read(savingsActionsProvider);
      if (_existing == null) {
        final saved = _saved.text.trim().isEmpty ? 0 : Money.parseToSen(_saved.text)!;
        final id = await actions.createGoal(draft, alreadySavedSen: saved);
        if (!mounted) return;
        context.pushReplacement(Routes.goal(id));
      } else {
        await actions.updateGoal(_existing!.id, draft);
        if (!mounted) return;
        context.pop();
      }
      messenger.showMessage(l10n.goalSaved);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showMessage(l10n.saveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final wallets = ref.watch(walletsProvider).value ?? const <Wallet>[];
    final preview = _preview;

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Text(text, style: theme.textTheme.titleSmall),
    );

    Widget walletChip(Wallet? w) {
      final selected = (w?.id) == _walletId;
      return ChoiceChip(
        key: Key('goalWallet_${w?.id ?? 'none'}'),
        avatar: w == null ? null : Icon(w.icon, size: 18, color: selected ? Colors.white : w.color),
        label: Text(w == null ? l10n.goalNoWallet : w.label(l10n)),
        selected: selected,
        showCheckmark: false,
        selectedColor: w?.color ?? theme.colorScheme.primary,
        labelStyle: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : theme.colorScheme.onSurface,
        ),
        onSelected: (_) => setState(() => _walletId = w?.id),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(_existing == null ? l10n.newGoal : l10n.editGoal)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            label(l10n.goalKindLabel),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in GoalKind.offered(
                  islamic: ref.watch(settingsControllerProvider).value?.islamicOptions ?? false,
                  keep: _existing?.kind,
                ))
                  ChoiceChip(
                    key: Key('goalKind_${k.dbValue}'),
                    avatar: Icon(k.icon, size: 18, color: k == _kind ? Colors.white : k.color),
                    label: Text(k.label(l10n)),
                    selected: k == _kind,
                    showCheckmark: false,
                    selectedColor: k.color,
                    labelStyle: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontWeight: FontWeight.w600,
                      color: k == _kind ? Colors.white : theme.colorScheme.onSurface,
                    ),
                    onSelected: (_) => _setKind(k),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            TextFormField(
              key: const Key('goalNameField'),
              controller: _name,
              maxLength: Goal.maxNameLength,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.goalNameLabel),
              onChanged: (_) => _autoName = false,
              validator: (v) => (v == null || v.trim().isEmpty) ? l10n.goalNameRequired : null,
            ),
            const SizedBox(height: 4),
            TextFormField(
              key: const Key('goalTargetField'),
              controller: _target,
              keyboardType: TextInputType.numberWithOptions(decimal: Money.currency.hasDecimals),
              inputFormatters: [AmountInputFormatter()],
              style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
              decoration: InputDecoration(labelText: l10n.goalTargetLabel, prefixText: '${Money.symbol} '),
              validator: (v) {
                final sen = Money.parseToSen(v ?? '');
                return (sen == null || sen <= 0) ? l10n.amountInvalid : null;
              },
            ),
            if (_existing == null) ...[
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('goalSavedField'),
                controller: _saved,
                keyboardType: TextInputType.numberWithOptions(decimal: Money.currency.hasDecimals),
                inputFormatters: [AmountInputFormatter()],
                style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
                decoration: InputDecoration(
                  labelText: l10n.goalAlreadySaved,
                  helperText: l10n.goalAlreadySavedHelp,
                  helperMaxLines: 2,
                  prefixText: '${Money.symbol} ',
                ),
                validator: (v) => (v == null || v.trim().isEmpty || Money.parseToSen(v) != null)
                    ? null
                    : l10n.amountInvalid,
              ),
            ],
            const SizedBox(height: 8),
            SwitchListTile(
              key: const Key('goalDateSwitch'),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.goalHasDate),
              value: _targetDate != null,
              onChanged: (v) async {
                if (v) {
                  await _pickDate();
                } else {
                  setState(() => _targetDate = null);
                }
              },
            ),
            if (_targetDate != null)
              Material(
                color: theme.inputDecorationTheme.fillColor,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  key: const Key('goalDateField'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: _pickDate,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    child: Row(
                      children: [
                        Icon(Icons.event_rounded, color: theme.colorScheme.onSurfaceVariant),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l10n.goalByDate(dayLabel(context, _targetDate!)),
                            style: theme.textTheme.bodyLarge,
                          ),
                        ),
                        Icon(Icons.edit_calendar_rounded, color: theme.colorScheme.onSurfaceVariant),
                      ],
                    ),
                  ),
                ),
              ),
            if (preview != null)
              Container(
                key: const Key('goalPreview'),
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Icon(Icons.lightbulb_outline_rounded, color: theme.colorScheme.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        preview.isReached
                            ? l10n.goalReached
                            : l10n.goalMonthlyPreview(
                                Money.format(preview.monthlyNeedSen!),
                                preview.monthsLeft!,
                              ),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            label(l10n.goalWalletLabel),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                walletChip(null),
                for (final w in wallets) walletChip(w),
                // An archived wallet already chosen stays visible.
                if (_walletId != null && !wallets.any((w) => w.id == _walletId))
                  ChoiceChip(label: Text(l10n.goalArchivedWallet), selected: true, onSelected: (_) {}),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.goalWalletHelp,
              style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
            ),
            const SizedBox(height: 28),
            FilledButton(
              key: const Key('saveGoalButton'),
              onPressed: _saving ? null : _save,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }
}

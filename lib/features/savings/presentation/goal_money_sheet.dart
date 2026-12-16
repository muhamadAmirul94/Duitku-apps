import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../wallets/application/wallet_providers.dart';
import '../../wallets/domain/wallet.dart';
import '../../wallets/presentation/wallet_visuals.dart';
import '../../wallets/presentation/widgets/wallet_picker.dart';
import '../application/savings_providers.dart';
import '../data/goal_repository.dart';
import '../domain/goal.dart';

/// Adds money to a goal, or takes it out with [withdraw]. When the goal is
/// kept in a wallet, the money can also be moved from or to another wallet.
Future<void> showGoalMoneySheet(BuildContext context, GoalStatus status, {bool withdraw = false}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _GoalMoneySheet(status: status, withdraw: withdraw),
  );
}

class _GoalMoneySheet extends ConsumerStatefulWidget {
  const _GoalMoneySheet({required this.status, required this.withdraw});

  final GoalStatus status;
  final bool withdraw;

  @override
  ConsumerState<_GoalMoneySheet> createState() => _GoalMoneySheetState();
}

class _GoalMoneySheetState extends ConsumerState<_GoalMoneySheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount = TextEditingController(text: _suggested());
  DateTime _date = DateTime.now();
  bool? _move;
  Wallet? _other;
  bool _saving = false;

  Goal get _goal => widget.status.goal;

  String _suggested() {
    final sen = widget.withdraw ? widget.status.savedSen : widget.status.leftThisMonthSen;
    return sen == null || sen <= 0 ? '' : Money.toInputText(sen);
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save(Wallet? other) async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final amount = Money.parseToSen(_amount.text)!;
    final wasReached = widget.status.isReached;
    setState(() => _saving = true);
    try {
      final actions = ref.read(savingsActionsProvider);
      if (widget.withdraw) {
        await actions.withdraw(_goal.id, amountSen: amount, at: _date, toWalletId: other?.id);
      } else {
        await actions.deposit(_goal.id, amountSen: amount, at: _date, fromWalletId: other?.id);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      final reached = !widget.withdraw && !wasReached && widget.status.savedSen + amount >= _goal.targetSen;
      messenger.showMessage(
        reached
            ? l10n.goalReachedMessage(_goal.name)
            : widget.withdraw
            ? l10n.goalMoneyTakenOut
            : l10n.goalMoneyAdded,
      );
    } on GoalWithdrawalTooHighException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showMessage(l10n.goalWithdrawTooHigh(Money.format(e.savedSen)));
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
    final goalWallet = wallets.where((w) => w.id == _goal.walletId).firstOrNull;
    final others = goalWallet == null ? const <Wallet>[] : wallets.where((w) => w != goalWallet).toList();
    final canMove = others.isNotEmpty;
    final move = canMove && (_move ?? true);
    final other = move ? (_other ?? others.first) : null;
    final accent = widget.withdraw ? context.finance.expense : context.finance.income;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.withdraw ? l10n.withdrawFromGoal : l10n.addToGoal,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  '${_goal.name} · ${l10n.goalSavedOf(Money.format(widget.status.savedSen), Money.format(_goal.targetSen))}',
                  style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  key: const Key('goalAmountField'),
                  controller: _amount,
                  keyboardType: TextInputType.numberWithOptions(decimal: Money.currency.hasDecimals),
                  inputFormatters: [AmountInputFormatter()],
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: accent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(
                    labelText: l10n.amountLabel,
                    prefixIcon: Padding(
                      padding: const EdgeInsets.only(left: 18, right: 8),
                      child: Text(Money.symbol, style: theme.textTheme.titleLarge?.copyWith(color: accent)),
                    ),
                    prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
                  ),
                  validator: (v) {
                    final sen = Money.parseToSen(v ?? '');
                    if (sen == null || sen <= 0) return l10n.amountInvalid;
                    if (widget.withdraw && sen > widget.status.savedSen) {
                      return l10n.goalWithdrawTooHigh(Money.format(widget.status.savedSen));
                    }
                    return null;
                  },
                ),
                if (canMove) ...[
                  const SizedBox(height: 8),
                  SwitchListTile(
                    key: const Key('goalMoveSwitch'),
                    contentPadding: EdgeInsets.zero,
                    value: move,
                    title: Text(widget.withdraw ? l10n.goalMoveTo : l10n.goalMoveFrom),
                    onChanged: (v) => setState(() => _move = v),
                  ),
                  if (move) ...[
                    WalletPicker(
                      wallets: others,
                      selected: other,
                      onSelected: (w) => setState(() => _other = w),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
                Text(
                  move
                      ? (widget.withdraw
                            ? l10n.goalTransferHelp(goalWallet!.label(l10n), other!.label(l10n))
                            : l10n.goalTransferHelp(other!.label(l10n), goalWallet!.label(l10n)))
                      : l10n.goalNotMovedHelp,
                  style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                ),
                const SizedBox(height: 20),
                Text(l10n.dateLabel, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                DateField(value: _date, onChanged: (d) => setState(() => _date = d)),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('confirmGoalMoney'),
                    onPressed: _saving ? null : () => _save(other),
                    child: Text(l10n.save),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

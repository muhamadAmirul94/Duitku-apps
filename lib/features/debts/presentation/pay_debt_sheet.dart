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
import '../../wallets/presentation/widgets/wallet_picker.dart';
import '../application/debt_providers.dart';
import '../data/debt_repository.dart';
import '../domain/debt.dart';

/// Records a repayment of [status]'s debt, or a repayment received for money
/// lent. Shows the outcome in a snackbar.
///
/// [amountSen] pre-fills the amount (e.g. a recommended payment); otherwise the
/// usual payment, or what is left if that is less.
Future<void> showPayDebtSheet(BuildContext context, DebtStatus status, {int? amountSen}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _PayDebtSheet(status: status, amountSen: amountSen),
  );
}

class _PayDebtSheet extends ConsumerStatefulWidget {
  const _PayDebtSheet({required this.status, this.amountSen});

  final DebtStatus status;
  final int? amountSen;

  @override
  ConsumerState<_PayDebtSheet> createState() => _PayDebtSheetState();
}

class _PayDebtSheetState extends ConsumerState<_PayDebtSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount = TextEditingController(text: _suggested());
  late Wallet _wallet = widget.status.debt.wallet;
  DateTime _date = DateTime.now();
  bool _saving = false;

  Debt get _debt => widget.status.debt;

  int get _owed => widget.status.outstandingSen;

  String _suggested() {
    final given = widget.amountSen;
    if (given != null && given > 0) return Money.toInputText(given);
    final payment = widget.status.debt.paymentSen;
    final owed = widget.status.outstandingSen;
    final sen = payment == null ? owed : (widget.status.debt.followsCard || payment < owed ? payment : owed);
    return sen > 0 ? Money.toInputText(sen) : '';
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final amount = Money.parseToSen(_amount.text)!;
    setState(() => _saving = true);
    try {
      await ref
          .read(debtActionsProvider)
          .pay(_debt.id, amountSen: amount, walletId: _wallet.id, paidAt: _date);
      if (!mounted) return;
      Navigator.of(context).pop();
      final left = _owed - amount;
      messenger.showMessage(
        _debt.followsCard
            ? l10n.cardPaymentRecorded
            : left <= 0
            ? (_debt.isLent ? l10n.loanFullyReceived : l10n.debtFullyRepaid)
            : l10n.debtPaymentRecorded(Money.format(left)),
      );
    } on DebtOverpaymentException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showMessage(l10n.debtAmountTooHigh(Money.format(e.outstandingSen)));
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
    final wallets = (ref.watch(walletsProvider).value ?? const <Wallet>[])
        .where((w) => w != _debt.cardWallet)
        .toList();
    final accent = _debt.isLent ? context.finance.income : context.finance.expense;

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
                  _debt.isLent ? l10n.recordRepaymentReceived : l10n.recordDebtPayment,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  '${_debt.name} · ${l10n.stillOwed(Money.format(_owed))}',
                  style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
                ),
                const SizedBox(height: 20),
                TextFormField(
                  key: const Key('debtPayAmountField'),
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
                    if (!_debt.followsCard && sen > _owed) return l10n.debtAmountTooHigh(Money.format(_owed));
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                Text(
                  _debt.isLent ? l10n.receiveIntoLabel : l10n.payFromLabel,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 10),
                WalletPicker(
                  wallets: [...wallets, if (!wallets.contains(_wallet)) _wallet],
                  selected: _wallet,
                  onSelected: (w) => setState(() => _wallet = w),
                ),
                const SizedBox(height: 20),
                Text(l10n.dateLabel, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                DateField(value: _date, onChanged: (d) => setState(() => _date = d)),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('confirmDebtPayment'),
                    onPressed: _saving ? null : _save,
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

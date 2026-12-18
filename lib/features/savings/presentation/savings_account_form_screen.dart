import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/region/country.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../application/savings_providers.dart';
import '../domain/savings_account.dart';
import 'savings_visuals.dart';

/// Start tracking ASB, Tabung Haji, EPF or other savings, or rename one when
/// [accountId] is set.
class SavingsAccountFormScreen extends ConsumerWidget {
  const SavingsAccountFormScreen({super.key, this.accountId});

  final int? accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (accountId == null) return const _AccountForm();
    final account = ref.watch(savingsAccountByIdProvider(accountId!));
    return account.when(
      skipLoadingOnReload: true,
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(onRetry: () => ref.invalidate(savingsAccountByIdProvider(accountId!))),
      ),
      data: (a) => a == null
          ? Scaffold(
              appBar: AppBar(),
              body: ErrorState(onRetry: () => context.pop()),
            )
          : _AccountForm(existing: a),
    );
  }
}

class _AccountForm extends ConsumerStatefulWidget {
  const _AccountForm({this.existing});

  final SavingsAccount? existing;

  @override
  ConsumerState<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends ConsumerState<_AccountForm> {
  final _formKey = GlobalKey<FormState>();
  late SavingsAccountKind _kind =
      widget.existing?.kind ?? (Region.isMalaysia ? SavingsAccountKind.asb : SavingsAccountKind.retirement);
  late final TextEditingController _name = TextEditingController(text: widget.existing?.name ?? '');
  final _balance = TextEditingController();
  DateTime _date = DateTime.now();
  bool _saving = false;

  SavingsAccount? get _existing => widget.existing;

  @override
  void dispose() {
    _name.dispose();
    _balance.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final actions = ref.read(savingsActionsProvider);
      if (_existing == null) {
        final id = await actions.createAccount(
          _kind,
          name: _name.text,
          balanceSen: Money.parseToSen(_balance.text)!,
          recordedOn: AppDates.dateKey(_date),
        );
        if (!mounted) return;
        context.pushReplacement(Routes.savingsAccount(id));
      } else {
        await actions.updateAccount(_existing!.id, _kind, name: _name.text);
        if (!mounted) return;
        context.pop();
      }
      messenger.showMessage(l10n.savingsAccountSaved);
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
    final nameRequired = _kind == SavingsAccountKind.other;

    return Scaffold(
      appBar: AppBar(title: Text(_existing == null ? l10n.newSavingsAccount : l10n.editSavingsAccount)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 20, bottom: 10),
              child: Text(l10n.accountKindLabel, style: theme.textTheme.titleSmall),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in SavingsAccountKind.offered(
                  malaysia: Region.isMalaysia,
                  keep: _existing?.kind,
                ))
                  ChoiceChip(
                    key: Key('accountKind_${k.dbValue}'),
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
                    onSelected: (_) => setState(() => _kind = k),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            TextFormField(
              key: const Key('accountNameField'),
              controller: _name,
              maxLength: SavingsAccount.maxNameLength,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: nameRequired ? l10n.accountNameLabel : l10n.accountNameOptionalLabel,
                hintText: Region.isMalaysia ? l10n.accountNameHint : l10n.accountNameHintUniversal,
              ),
              validator: (v) =>
                  nameRequired && (v == null || v.trim().isEmpty) ? l10n.accountNameRequired : null,
            ),
            if (_existing == null) ...[
              const SizedBox(height: 4),
              TextFormField(
                key: const Key('accountBalanceField'),
                controller: _balance,
                keyboardType: TextInputType.numberWithOptions(decimal: Money.currency.hasDecimals),
                inputFormatters: [AmountInputFormatter()],
                style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
                decoration: InputDecoration(
                  labelText: l10n.accountBalanceLabel,
                  prefixText: '${Money.symbol} ',
                ),
                validator: (v) => Money.parseToSen(v ?? '') == null ? l10n.balanceInvalid : null,
              ),
              const SizedBox(height: 20),
              Text(l10n.accountBalanceDate, style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              DateField(value: _date, onChanged: (d) => setState(() => _date = d)),
            ],
            const SizedBox(height: 16),
            Text(
              l10n.longTermSavingsNote,
              style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
            ),
            const SizedBox(height: 28),
            FilledButton(
              key: const Key('saveAccountButton'),
              onPressed: _saving ? null : _save,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }
}

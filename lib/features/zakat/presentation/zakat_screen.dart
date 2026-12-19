import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../settings/application/settings_controller.dart';
import '../../wallets/application/wallet_providers.dart';
import '../../wallets/domain/wallet.dart';
import '../../wallets/presentation/widgets/wallet_picker.dart';
import '../application/zakat_providers.dart';
import '../domain/zakat.dart';

/// Amount the user is asked to pay: 2.5%, rounded up to the currency's smallest unit.
int zakatToPay(int dueSen) => Money.roundUpToUnit(dueSen);

String zakatLineLabel(AppLocalizations l10n, ZakatLineKind kind) => switch (kind) {
  ZakatLineKind.wallets => l10n.zakatLineWallets,
  ZakatLineKind.savingsAccounts => l10n.zakatLineSavings,
  ZakatLineKind.gold => l10n.zakatLineGold,
  ZakatLineKind.investments => l10n.zakatLineInvestments,
  ZakatLineKind.owedToYou => l10n.zakatLineOwed,
  ZakatLineKind.business => l10n.zakatLineBusiness,
  ZakatLineKind.other => l10n.zakatLineOther,
};

String zakatDaysText(AppLocalizations l10n, int days) =>
    days >= 0 ? l10n.zakatDaysLeft(days) : l10n.zakatDatePassed(-days);

/// The optional zakat calculator: the user's own nisab, zakat date and choice of what counts.
class ZakatScreen extends ConsumerWidget {
  const ZakatScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final zakat = ref.watch(zakatProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.zakatTitle)),
      body: zakat.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => ErrorState(onRetry: () => ref.invalidate(zakatProvider)),
        data: (z) => _ZakatBody(z: z),
      ),
    );
  }
}

class _ZakatBody extends ConsumerWidget {
  const _ZakatBody({required this.z});

  final ZakatOverview z;

  Future<void> _update(
    BuildContext context,
    WidgetRef ref,
    ZakatSettings Function(ZakatSettings) change,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context).saveFailed;
    try {
      await ref.read(zakatActionsProvider).update(change);
    } catch (_) {
      messenger.showMessage(failed);
    }
  }

  Future<void> _editAmount(
    BuildContext context,
    WidgetRef ref, {
    required String title,
    String? help,
    required int current,
    required ZakatSettings Function(ZakatSettings, int) apply,
  }) async {
    final sen = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _AmountSheet(title: title, help: help, initialSen: current),
    );
    if (sen == null || !context.mounted) return;
    await _update(context, ref, (s) => apply(s, sen));
  }

  Future<void> _pickDate(BuildContext context, WidgetRef ref) async {
    final initial = z.settings.haul ?? z.today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(z.today.year - 2),
      lastDate: DateTime(z.today.year + 3, 12, 31),
    );
    if (picked == null || !context.mounted) return;
    await _update(context, ref, (s) => s.copyWith(haulDate: () => AppDates.dateKey(picked)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final hidden = ref.watch(hideBalancesProvider);
    String money(int sen) => hidden ? Money.hidden : Money.format(sen);
    final s = z.settings;
    final r = z.result;
    final locale = Localizations.localeOf(context).toString();
    final days = z.daysToHaul;

    final status = !r.hasNisab
        ? l10n.zakatNoNisab
        : r.meetsNisab
        ? l10n.zakatAboveNisab
        : l10n.zakatBelowNisab;

    Widget autoLine(ZakatLine line, Key key, ZakatSettings Function(ZakatSettings, bool) set) =>
        SwitchListTile(
          key: key,
          value: line.included,
          title: Text(zakatLineLabel(l10n, line.kind)),
          subtitle: Text(money(line.amountSen)),
          onChanged: (v) => _update(context, ref, (st) => set(st, v)),
        );

    Widget typedLine({
      required Key key,
      required String title,
      String? help,
      required int sen,
      required ZakatSettings Function(ZakatSettings, int) apply,
      bool deduct = false,
    }) => ListTile(
      key: key,
      title: Text(title),
      subtitle: help == null ? null : Text(help),
      trailing: Text(
        sen == 0 ? '—' : (deduct ? '−${money(sen)}' : money(sen)),
        style: theme.textTheme.titleSmall?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
      ),
      onTap: () => _editAmount(context, ref, title: title, help: help, current: sen, apply: apply),
    );

    final lines = {for (final l in r.lines) l.kind: l};

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Container(
          key: const Key('zakatSummary'),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: AppColors.brandGradient,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.zakatWealth, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.navy200)),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  money(r.wealthSen),
                  key: const Key('zakatWealth'),
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.zakatNisab,
                      style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.navy200),
                    ),
                  ),
                  Text(
                    r.nisabSen == null ? '—' : money(r.nisabSen!),
                    style: theme.textTheme.titleSmall?.copyWith(color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.zakatDue,
                      style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.navy200),
                    ),
                  ),
                  Text(
                    money(zakatToPay(r.dueSen)),
                    key: const Key('zakatDueAmount'),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: r.dueSen > 0 ? AppColors.emerald300 : Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                status,
                key: const Key('zakatStatus'),
                style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('zakatPayButton'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.emerald400,
                    foregroundColor: AppColors.navy900,
                  ),
                  onPressed: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    builder: (_) => _PaySheet(z: z),
                  ),
                  icon: const Icon(Icons.volunteer_activism_rounded),
                  label: Text(l10n.zakatRecordPayment),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(l10n.zakatIntro, style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText)),
        const SizedBox(height: 20),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ListTile(
                key: const Key('zakatNisabTile'),
                leading: const Icon(Icons.balance_rounded),
                title: Text(
                  r.nisabSen == null ? l10n.zakatSetNisab : '${l10n.zakatNisab}: ${money(r.nisabSen!)}',
                ),
                subtitle: r.nisabSen == null
                    ? null
                    : Text(
                        s.nisabSen != null
                            ? l10n.zakatNisabTyped
                            : l10n.zakatNisabFromGold(
                                ZakatEngine.nisabGoldGrams,
                                money(s.goldPricePerGramSen!),
                              ),
                      ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  showDragHandle: true,
                  builder: (_) => _NisabSheet(settings: s),
                ),
              ),
              const Divider(),
              ListTile(
                key: const Key('zakatDateTile'),
                leading: const Icon(Icons.event_rounded),
                title: Text(
                  s.haul == null
                      ? l10n.zakatSetDate
                      : '${l10n.zakatDate}: ${DateFormat.yMMMd(locale).format(s.haul!)}',
                ),
                subtitle: Text(days == null ? l10n.zakatDateHelp : zakatDaysText(l10n, days)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _pickDate(context, ref),
              ),
              if (s.haul != null)
                SwitchListTile(
                  key: const Key('zakatRemindSwitch'),
                  secondary: const Icon(Icons.notifications_none_rounded),
                  value: s.remind,
                  title: Text(l10n.zakatRemind),
                  subtitle: Text(l10n.zakatRemindHelp),
                  onChanged: (v) => _update(context, ref, (st) => st.copyWith(remind: v)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SectionHeader(title: l10n.zakatWhatCounts),
        Text(
          l10n.zakatWhatCountsHelp,
          style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
        ),
        const SizedBox(height: 8),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              autoLine(
                lines[ZakatLineKind.wallets]!,
                const Key('zakatLine_wallets'),
                (st, v) => st.copyWith(includeWallets: v),
              ),
              autoLine(
                lines[ZakatLineKind.savingsAccounts]!,
                const Key('zakatLine_savings'),
                (st, v) => st.copyWith(includeSavingsAccounts: v),
              ),
              autoLine(
                lines[ZakatLineKind.gold]!,
                const Key('zakatLine_gold'),
                (st, v) => st.copyWith(includeGold: v),
              ),
              autoLine(
                lines[ZakatLineKind.investments]!,
                const Key('zakatLine_investments'),
                (st, v) => st.copyWith(includeInvestments: v),
              ),
              autoLine(
                lines[ZakatLineKind.owedToYou]!,
                const Key('zakatLine_owed'),
                (st, v) => st.copyWith(includeOwedToYou: v),
              ),
              const Divider(),
              typedLine(
                key: const Key('zakatLine_business'),
                title: l10n.zakatLineBusiness,
                help: l10n.zakatLineBusinessHelp,
                sen: s.businessSen,
                apply: (st, v) => st.copyWith(businessSen: v),
              ),
              typedLine(
                key: const Key('zakatLine_other'),
                title: l10n.zakatLineOther,
                sen: s.otherSen,
                apply: (st, v) => st.copyWith(otherSen: v),
              ),
              typedLine(
                key: const Key('zakatLine_deduct'),
                title: l10n.zakatLineDeduct,
                help: l10n.zakatLineDeductHelp,
                sen: s.deductSen,
                deduct: true,
                apply: (st, v) => st.copyWith(deductSen: v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SectionHeader(title: l10n.zakatPayments),
        if (z.payments.isEmpty)
          Text(
            l10n.zakatNoPayments,
            style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
          )
        else
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final p in z.payments)
                  ListTile(
                    key: Key('zakatPayment_${p.transactionId}'),
                    leading: const Icon(Icons.volunteer_activism_rounded),
                    title: Text(money(p.amountSen)),
                    subtitle: Text([DateFormat.yMMMd(locale).format(p.at), ?p.note].join(' · ')),
                    onTap: () => context.push(Routes.editTransaction(p.transactionId)),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        Text(
          l10n.zakatEstimateNote,
          style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
        ),
      ],
    );
  }
}

/// Types in one amount (0 clears it).
class _AmountSheet extends StatefulWidget {
  const _AmountSheet({required this.title, required this.initialSen, this.help});

  final String title;
  final String? help;
  final int initialSen;

  @override
  State<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<_AmountSheet> {
  late final TextEditingController _amount = TextEditingController(
    text: widget.initialSen == 0 ? '' : Money.toInputText(widget.initialSen),
  );

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _save() {
    final text = _amount.text.trim();
    final sen = text.isEmpty ? 0 : Money.parseToSen(text);
    if (sen == null) return;
    Navigator.of(context).pop(sen);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.title, style: theme.textTheme.titleLarge),
              if (widget.help != null) ...[
                const SizedBox(height: 4),
                Text(
                  widget.help!,
                  style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
                ),
              ],
              const SizedBox(height: 20),
              TextField(
                key: const Key('zakatAmountField'),
                controller: _amount,
                autofocus: true,
                keyboardType: TextInputType.numberWithOptions(decimal: Money.currency.hasDecimals),
                inputFormatters: [AmountInputFormatter()],
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: InputDecoration(prefixText: '${Money.symbol} '),
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('zakatAmountSave'),
                  onPressed: _save,
                  child: Text(l10n.save),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sets the nisab: an amount, or a gold price per gram (× 85 g).
class _NisabSheet extends ConsumerStatefulWidget {
  const _NisabSheet({required this.settings});

  final ZakatSettings settings;

  @override
  ConsumerState<_NisabSheet> createState() => _NisabSheetState();
}

class _NisabSheetState extends ConsumerState<_NisabSheet> {
  late bool _byGold = widget.settings.nisabSen == null && widget.settings.goldPricePerGramSen != null;
  late final TextEditingController _nisab = TextEditingController(
    text: widget.settings.nisabSen == null ? '' : Money.toInputText(widget.settings.nisabSen!),
  );
  late final TextEditingController _gold = TextEditingController(
    text: widget.settings.goldPricePerGramSen == null
        ? ''
        : Money.toInputText(widget.settings.goldPricePerGramSen!),
  );
  bool _saving = false;

  @override
  void dispose() {
    _nisab.dispose();
    _gold.dispose();
    super.dispose();
  }

  int? get _value {
    final sen = Money.parseToSen((_byGold ? _gold : _nisab).text.trim());
    return sen == null || sen == 0 ? null : sen;
  }

  Future<void> _save({bool clear = false}) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final v = clear ? null : _value;
    if (!clear && v == null) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(zakatActionsProvider)
          .update(
            (s) =>
                s.copyWith(nisabSen: () => _byGold ? null : v, goldPricePerGramSen: () => _byGold ? v : null),
          );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      messenger.showMessage(l10n.saveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final v = _value;
    final preview = v == null ? null : (_byGold ? v * ZakatEngine.nisabGoldGrams : v);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.zakatNisab, style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                l10n.zakatNisabSheetHelp(ZakatEngine.nisabGoldGrams),
                style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
              ),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                key: const Key('zakatNisabMode'),
                segments: [
                  ButtonSegment(value: false, label: Text(l10n.zakatNisabByAmount)),
                  ButtonSegment(value: true, label: Text(l10n.zakatNisabByGold)),
                ],
                selected: {_byGold},
                onSelectionChanged: (s) => setState(() => _byGold = s.first),
              ),
              const SizedBox(height: 16),
              TextField(
                key: Key(_byGold ? 'zakatGoldPriceField' : 'zakatNisabField'),
                controller: _byGold ? _gold : _nisab,
                autofocus: true,
                keyboardType: TextInputType.numberWithOptions(decimal: Money.currency.hasDecimals),
                inputFormatters: [AmountInputFormatter()],
                decoration: InputDecoration(
                  labelText: _byGold ? l10n.zakatGoldPrice : l10n.zakatNisabAmount,
                  prefixText: '${Money.symbol} ',
                ),
                onChanged: (_) => setState(() {}),
              ),
              if (preview != null) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.zakatNisabResult(Money.format(preview)),
                  key: const Key('zakatNisabPreview'),
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: 24),
              Row(
                children: [
                  if (widget.settings.nisabSen != null || widget.settings.goldPricePerGramSen != null) ...[
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('zakatNisabClear'),
                        onPressed: _saving ? null : () => _save(clear: true),
                        child: Text(l10n.zakatClearNisab),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: FilledButton(
                      key: const Key('zakatNisabSave'),
                      onPressed: _saving || v == null ? null : _save,
                      child: Text(l10n.save),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Records a zakat payment as an expense, and optionally moves the zakat date a lunar year on.
class _PaySheet extends ConsumerStatefulWidget {
  const _PaySheet({required this.z});

  final ZakatOverview z;

  @override
  ConsumerState<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends ConsumerState<_PaySheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount = TextEditingController(
    text: widget.z.result.dueSen == 0 ? '' : Money.toInputText(zakatToPay(widget.z.result.dueSen)),
  );
  late DateTime _date = AppDates.startOfDay(ref.read(clockProvider)());
  Wallet? _wallet;
  late bool _moveDate = widget.z.settings.haul != null;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  DateTime? get _nextHaul {
    final haul = widget.z.settings.haul;
    return haul == null ? null : ZakatEngine.nextHaul(haul);
  }

  Future<void> _save(Wallet wallet) async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ref
          .read(zakatActionsProvider)
          .pay(
            amountSen: Money.parseToSen(_amount.text)!,
            walletId: wallet.id,
            at: DateTime(_date.year, _date.month, _date.day, 12),
            note: l10n.zakatNote('${_date.year}'),
            nextHaul: _moveDate ? _nextHaul : null,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showMessage(l10n.zakatPaymentSaved);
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
    final usable = [
      for (final w in wallets)
        if (w.kind != WalletKind.creditCard) w,
      for (final w in wallets)
        if (w.kind == WalletKind.creditCard) w,
    ];
    final wallet = _wallet ?? (usable.isEmpty ? null : usable.first);
    final next = _nextHaul;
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
                Text(l10n.zakatRecordPayment, style: theme.textTheme.titleLarge),
                const SizedBox(height: 20),
                TextFormField(
                  key: const Key('zakatPayAmountField'),
                  controller: _amount,
                  keyboardType: TextInputType.numberWithOptions(decimal: Money.currency.hasDecimals),
                  inputFormatters: [AmountInputFormatter()],
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: InputDecoration(labelText: l10n.zakatPayAmount, prefixText: '${Money.symbol} '),
                  validator: (v) {
                    final sen = Money.parseToSen(v ?? '');
                    return sen == null || sen <= 0 ? l10n.amountInvalid : null;
                  },
                ),
                const SizedBox(height: 20),
                Text(l10n.walletLabel, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                WalletPicker(
                  wallets: usable,
                  selected: wallet,
                  onSelected: (w) => setState(() => _wallet = w),
                ),
                const SizedBox(height: 20),
                Text(l10n.zakatPayDate, style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                DateField(value: _date, onChanged: (d) => setState(() => _date = d)),
                if (next != null)
                  CheckboxListTile(
                    key: const Key('zakatMoveDate'),
                    contentPadding: const EdgeInsets.only(top: 8),
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _moveDate,
                    title: Text(
                      l10n.zakatMoveDate(
                        DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(next),
                      ),
                    ),
                    onChanged: (v) => setState(() => _moveDate = v ?? false),
                  ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('zakatPayConfirm'),
                    onPressed: _saving || wallet == null ? null : () => _save(wallet),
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

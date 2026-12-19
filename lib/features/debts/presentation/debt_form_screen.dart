import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/amount_input_formatter.dart';
import '../../../core/money/money.dart';
import '../../../core/money/rate.dart';
import '../../../core/region/country.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/date_field.dart';
import '../../../core/widgets/feedback.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../bills/domain/recurrence.dart';
import '../../categories/application/category_providers.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../settings/application/settings_controller.dart';
import '../../transactions/domain/category.dart';
import '../../transactions/presentation/category_visuals.dart';
import '../../wallets/application/wallet_providers.dart';
import '../../wallets/domain/wallet.dart';
import '../../wallets/presentation/wallet_visuals.dart';
import '../../wallets/presentation/widgets/wallet_picker.dart';
import '../application/debt_providers.dart';
import '../domain/debt.dart';
import '../domain/payoff.dart';
import 'debt_visuals.dart';

/// How often a debt is paid, as offered in the form.
enum PaymentFrequencyChoice {
  monthly(Frequency.monthly, 1),
  fortnightly(Frequency.weekly, 2),
  weekly(Frequency.weekly, 1),
  quarterly(Frequency.monthly, 3),
  yearly(Frequency.yearly, 1);

  const PaymentFrequencyChoice(this.frequency, this.interval);

  final Frequency frequency;
  final int interval;

  static PaymentFrequencyChoice of(Frequency f, int interval) =>
      values.firstWhere((c) => c.frequency == f && c.interval == interval, orElse: () => monthly);

  String label(AppLocalizations l10n) => switch (this) {
    monthly => l10n.frequencyMonthlyDebt,
    fortnightly => l10n.frequencyFortnightly,
    weekly => l10n.frequencyWeeklyDebt,
    quarterly => l10n.frequencyQuarterly,
    yearly => l10n.frequencyYearlyDebt,
  };
}

/// Whether the optional Islamic finance module is on (Settings).
final _islamicModuleProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(settingsControllerProvider.select((s) => s.value?.islamicOptions ?? false)),
);

/// Add a debt (or money lent), or edit one when [debtId] is set.
class DebtFormScreen extends ConsumerWidget {
  const DebtFormScreen({super.key, this.initialDirection = DebtDirection.borrowed, this.debtId});

  final DebtDirection initialDirection;
  final int? debtId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (debtId == null) return _DebtForm(initialDirection: initialDirection);
    final debt = ref.watch(debtByIdProvider(debtId!));
    return debt.when(
      skipLoadingOnReload: true,
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorState(onRetry: () => ref.invalidate(debtByIdProvider(debtId!))),
      ),
      data: (d) => d == null
          ? Scaffold(
              appBar: AppBar(),
              body: ErrorState(onRetry: () => context.pop()),
            )
          : _DebtForm(initialDirection: d.direction, existing: d),
    );
  }
}

class _DebtForm extends ConsumerStatefulWidget {
  const _DebtForm({required this.initialDirection, this.existing});

  final DebtDirection initialDirection;
  final Debt? existing;

  @override
  ConsumerState<_DebtForm> createState() => _DebtFormState();
}

class _DebtFormState extends ConsumerState<_DebtForm> {
  static const _borrowedKinds = DebtKind.values;

  final _formKey = GlobalKey<FormState>();
  final _scroll = ScrollController();
  late DebtDirection _direction = widget.initialDirection;
  late DebtKind _kind = widget.existing?.kind ?? (_isLent ? DebtKind.person : DebtKind.car);
  late DebtPlan _plan = widget.existing?.plan ?? _kind.defaultPlan;
  late final TextEditingController _name = TextEditingController(text: widget.existing?.name ?? '');
  final _principal = TextEditingController();
  final _term = TextEditingController();
  final _paid = TextEditingController(text: '0');
  final _balance = TextEditingController();
  late final TextEditingController _rate = TextEditingController(
    text: widget.existing == null || widget.existing!.rateBp == 0
        ? ''
        : Rate.toInputText(widget.existing!.rateBp),
  );
  late final TextEditingController _payment = TextEditingController(
    text: widget.existing?.paymentSen == null ? '' : Money.toInputText(widget.existing!.paymentSen!),
  );
  late final TextEditingController _limit = TextEditingController(
    text: widget.existing?.creditLimitSen == null ? '' : Money.toInputText(widget.existing!.creditLimitSen!),
  );
  late int? _dueDay = widget.existing?.dueDay;
  late final TextEditingController _creditor = TextEditingController(text: widget.existing?.creditor ?? '');
  late final TextEditingController _typeLabel = TextEditingController(text: widget.existing?.typeLabel ?? '');
  late final TextEditingController _note = TextEditingController(text: widget.existing?.note ?? '');
  final _original = TextEditingController();
  late PaymentFrequencyChoice _frequency = widget.existing == null
      ? PaymentFrequencyChoice.monthly
      : PaymentFrequencyChoice.of(widget.existing!.frequency, widget.existing!.interval);
  late DateTime? _firstDue = widget.existing?.firstDue;
  late bool _extraAllowed = widget.existing?.extraAllowed ?? true;
  late bool _islamic = widget.existing?.isIslamic ?? false;
  late Category? _category = widget.existing?.category;
  late Wallet? _wallet = widget.existing?.wallet;
  Wallet? _cardWallet;
  bool _followCard = false;
  bool? _record;
  bool _categoryError = false;
  bool _saving = false;

  Debt? get _existing => widget.existing;

  bool get _isLent => _direction == DebtDirection.lent;

  bool get _followsCard => _existing?.followsCard ?? _followCard;

  /// Whether the money changing hands can be recorded now.
  bool get _canRecord =>
      _existing == null &&
      !_followsCard &&
      (_plan != DebtPlan.instalment || (int.tryParse(_paid.text) ?? 0) == 0);

  bool get _recordDefault => _isLent || _kind.isPersonal;

  @override
  void initState() {
    super.initState();
    for (final c in [_principal, _term, _paid, _rate]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _principal,
      _term,
      _paid,
      _balance,
      _rate,
      _payment,
      _limit,
      _creditor,
      _typeLabel,
      _note,
      _original,
    ]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  void _setDirection(DebtDirection direction) {
    if (direction == _direction) return;
    setState(() {
      _direction = direction;
      _kind = _isLent ? DebtKind.person : DebtKind.car;
      _plan = _isLent ? DebtPlan.flexible : _kind.defaultPlan;
      _category = null;
      _followCard = false;
      _record = null;
    });
  }

  void _setKind(DebtKind kind) {
    setState(() {
      _kind = kind;
      if (_existing == null) {
        _plan = _isLent ? DebtPlan.flexible : kind.defaultPlan;
        if (kind != DebtKind.creditCard) _followCard = false;
      }
    });
  }

  Category? _defaultCategory(List<Category> active) {
    final key = _isLent ? 'debt_in' : 'debt_out';
    return active.where((c) => c.systemKey == key).firstOrNull ?? active.firstOrNull;
  }

  int? _sen(TextEditingController c) => Money.parseToSen(c.text);

  /// Instalment figures from the fields, when they are complete.
  ({int instalment, int interest, int total, int left})? get _instalmentPreview {
    final principal = _sen(_principal);
    final term = int.tryParse(_term.text);
    final rate = _rate.text.trim().isEmpty ? 0 : Rate.parseBp(_rate.text);
    final paid = int.tryParse(_paid.text) ?? 0;
    if (principal == null || principal <= 0 || term == null || term < 1 || term > Debt.maxTermMonths) {
      return null;
    }
    if (rate == null || rate > Debt.maxRateBp || paid < 0 || paid >= term) return null;
    return (
      instalment: FlatLoan.instalment(principalSen: principal, rateBp: rate, months: term),
      interest: FlatLoan.totalInterest(principalSen: principal, rateBp: rate, months: term),
      total: FlatLoan.totalPayable(principalSen: principal, rateBp: rate, months: term),
      left: FlatLoan.remaining(principalSen: principal, rateBp: rate, months: term, paid: paid),
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final type = _direction.repaymentType;
    final category = _category ?? _defaultCategory(ref.read(categoriesProvider(type)).value ?? const []);
    final wallets = ref.read(walletsProvider).value ?? const <Wallet>[];
    final wallet = _wallet ?? wallets.where((w) => w != _cardWallet).firstOrNull;
    final valid = _formKey.currentState!.validate();
    setState(() => _categoryError = category == null);
    if (!valid || category == null || wallet == null || (_followCard && _cardWallet == null)) {
      await _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      return;
    }
    final draft = DebtDraft(
      direction: _direction,
      kind: _kind,
      name: _name.text,
      plan: _plan,
      categoryId: category.id,
      walletId: wallet.id,
      balanceSen: _sen(_balance),
      rateBp: _rate.text.trim().isEmpty ? 0 : Rate.parseBp(_rate.text)!,
      principalSen: _sen(_principal),
      termMonths: int.tryParse(_term.text),
      paidInstalments: int.tryParse(_paid.text) ?? 0,
      paymentSen: _payment.text.trim().isEmpty ? null : _sen(_payment),
      dueDay: _isLent ? null : _dueDay,
      cardWalletId: _followCard ? _cardWallet?.id : null,
      creditLimitSen: _kind == DebtKind.creditCard && _limit.text.trim().isNotEmpty ? _sen(_limit) : null,
      originalSen: _original.text.trim().isEmpty ? null : _sen(_original),
      creditor: _isLent ? null : _creditor.text,
      typeLabel: _kind == DebtKind.other ? _typeLabel.text : null,
      note: _note.text,
      frequency: _monthlyOnly ? Frequency.monthly : _frequency.frequency,
      interval: _monthlyOnly ? 1 : _frequency.interval,
      firstDue: _byDay ? null : (_firstDue ?? _defaultFirstDue),
      extraAllowed: _extraAllowed,
      islamic: !_isLent && _islamic,
    );
    final record = _canRecord && (_record ?? _recordDefault)
        ? LoanRecord(walletId: wallet.id, occurredAt: DateTime.now())
        : null;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final actions = ref.read(debtActionsProvider);
      if (_existing == null) {
        final id = await actions.create(draft, record: record);
        if (!mounted) return;
        context.pushReplacement(Routes.debt(id));
      } else {
        await actions.update(_existing!.id, draft);
        if (!mounted) return;
        context.pop();
      }
      messenger.showMessage(l10n.debtSaved);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showMessage(l10n.saveFailed);
    }
  }

  /// Instalment loans are paid monthly; money lent has no schedule.
  bool get _monthlyOnly => _isLent || _plan == DebtPlan.instalment;

  /// Due every month on a day of the month (the due-day field), not from a first date.
  bool get _byDay => _monthlyOnly || _frequency == PaymentFrequencyChoice.monthly;

  DateTime get _defaultFirstDue {
    final now = ref.read(clockProvider)();
    return DateTime(now.year, now.month, now.day + 7);
  }

  String? _requiredAmount(String? v, AppLocalizations l10n) {
    final sen = Money.parseToSen(v ?? '');
    return (sen == null || sen <= 0) ? l10n.amountInvalid : null;
  }

  String? _optionalAmount(String? v, AppLocalizations l10n) =>
      (v == null || v.trim().isEmpty) ? null : _requiredAmount(v, l10n);

  String? _validRate(String? v, AppLocalizations l10n) {
    if (v == null || v.trim().isEmpty) return null;
    final bp = Rate.parseBp(v);
    return (bp == null || bp > Debt.maxRateBp) ? l10n.rateInvalid : null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final d = _existing;
    final type = _direction.repaymentType;
    final categories = ref.watch(categoriesProvider(type));
    final wallets = ref.watch(walletsProvider);
    final takenCards = {
      for (final s in ref.watch(debtOverviewProvider).value?.all ?? const <DebtStatus>[])
        if (s.debt.cardWallet case final w?) w.id,
    };
    final freeCards = (wallets.value ?? const <Wallet>[])
        .where((w) => w.kind == WalletKind.creditCard && !takenCards.contains(w.id))
        .toList();
    final kinds = _isLent
        ? DebtKind.lentKinds
        : (d?.followsCard ?? false ? [DebtKind.creditCard] : _borrowedKinds);
    final title = d == null ? (_isLent ? l10n.newMoneyLent : l10n.newDebt) : l10n.editDebt;

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 10),
      child: Text(text, style: theme.textTheme.titleSmall),
    );

    Widget amountField({
      required Key key,
      required TextEditingController controller,
      required String labelText,
      String? helper,
      bool optional = false,
    }) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        key: key,
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [AmountInputFormatter()],
        style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
        decoration: InputDecoration(
          labelText: labelText,
          helperText: helper,
          helperMaxLines: 2,
          prefixText: '${Money.symbol} ',
        ),
        validator: (v) => optional ? _optionalAmount(v, l10n) : _requiredAmount(v, l10n),
      ),
    );

    Widget rateField(String labelText, {String? helper}) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        key: const Key('debtRateField'),
        controller: _rate,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [RateInputFormatter()],
        decoration: InputDecoration(
          labelText: labelText,
          helperText: helper,
          helperMaxLines: 2,
          suffixText: '%',
        ),
        validator: (v) => _validRate(v, l10n),
      ),
    );

    final preview = _plan == DebtPlan.instalment && d == null ? _instalmentPreview : null;

    Widget originalField() => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        key: const Key('debtOriginalField'),
        controller: _original,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [AmountInputFormatter()],
        style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
        decoration: InputDecoration(
          labelText: l10n.debtOriginalLabel,
          helperText: l10n.debtOriginalHelp,
          helperMaxLines: 2,
          prefixText: '${Money.symbol} ',
        ),
        validator: (v) {
          if (v == null || v.trim().isEmpty) return null;
          final sen = Money.parseToSen(v);
          final balance = _sen(_balance);
          if (sen == null || sen <= 0) return l10n.amountInvalid;
          return balance != null && sen < balance ? l10n.debtOriginalTooSmall : null;
        },
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Form(
        key: _formKey,
        child: ListView(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            if (d == null) ...[
              SegmentedButton<DebtDirection>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: DebtDirection.borrowed, label: Text(l10n.debtIOwe)),
                  ButtonSegment(value: DebtDirection.lent, label: Text(l10n.debtOwedToMe)),
                ],
                selected: {_direction},
                onSelectionChanged: (s) => _setDirection(s.first),
              ),
              const SizedBox(height: 8),
            ],
            label(l10n.debtKindLabel),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in kinds)
                  ChoiceChip(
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
              key: const Key('debtNameField'),
              controller: _name,
              maxLength: Debt.maxNameLength,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: _isLent ? l10n.debtNameLentLabel : l10n.debtNameLabel,
                hintText: _isLent ? l10n.debtNameLentHint : l10n.debtNameHint,
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? l10n.debtNameRequired : null,
            ),
            if (_kind == DebtKind.other)
              TextFormField(
                key: const Key('debtTypeLabelField'),
                controller: _typeLabel,
                maxLength: Debt.maxTypeLabelLength,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.debtTypeLabelLabel,
                  hintText: l10n.debtTypeLabelHint,
                ),
              ),
            if (!_isLent)
              TextFormField(
                key: const Key('debtCreditorField'),
                controller: _creditor,
                maxLength: Debt.maxCreditorLength,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: l10n.debtCreditorLabel,
                  hintText: l10n.debtCreditorHint,
                ),
              ),
            if (d == null && _kind == DebtKind.creditCard && !_isLent && freeCards.isNotEmpty) ...[
              SwitchListTile(
                key: const Key('followCardSwitch'),
                contentPadding: EdgeInsets.zero,
                value: _followCard,
                title: Text(l10n.followCardWallet),
                subtitle: Text(l10n.followCardWalletHelp),
                onChanged: (v) => setState(() {
                  _followCard = v;
                  _cardWallet ??= freeCards.first;
                  if (v) _plan = DebtPlan.reducing;
                }),
              ),
              if (_followCard)
                WalletPicker(
                  wallets: freeCards,
                  selected: _cardWallet,
                  onSelected: (w) => setState(() => _cardWallet = w),
                ),
            ],
            if (d == null && !_isLent && !_followCard) ...[
              label(l10n.debtPlanLabel),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<DebtPlan>(
                  showSelectedIcon: false,
                  segments: [
                    for (final p in DebtPlan.values) ButtonSegment(value: p, label: Text(p.label(l10n))),
                  ],
                  selected: {_plan},
                  onSelectionChanged: (s) => setState(() => _plan = s.first),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(switch (_plan) {
                  DebtPlan.instalment =>
                    Region.isMalaysia ? l10n.debtPlanInstalmentHelp : l10n.debtPlanInstalmentHelpUniversal,
                  DebtPlan.reducing => l10n.debtPlanReducingHelp,
                  DebtPlan.flexible => l10n.debtPlanFlexibleHelp,
                }, style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText)),
              ),
            ],
            if (!_isLent && (_islamic || ref.watch(_islamicModuleProvider)))
              SwitchListTile(
                key: const Key('debtIslamicSwitch'),
                contentPadding: const EdgeInsets.only(top: 12),
                value: _islamic,
                title: Text(l10n.debtIslamic),
                subtitle: Text(l10n.debtIslamicHelp),
                onChanged: (v) => setState(() => _islamic = v),
              ),
            const SizedBox(height: 16),
            // Amounts: set when the debt is created.
            if (d == null && !_followCard)
              ...switch (_plan) {
                DebtPlan.instalment => [
                  amountField(
                    key: const Key('debtPrincipalField'),
                    controller: _principal,
                    labelText: l10n.debtPrincipalLabel,
                  ),
                  rateField(
                    _islamic ? l10n.debtFlatProfitRateLabel : l10n.debtFlatRateLabel,
                    helper: _islamic ? l10n.debtProfitZeroHelp : l10n.debtRateZeroHelp,
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          key: const Key('debtTermField'),
                          controller: _term,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: InputDecoration(labelText: l10n.debtTermLabel),
                          validator: (v) {
                            final n = int.tryParse(v ?? '');
                            return (n == null || n < 1 || n > Debt.maxTermMonths)
                                ? l10n.debtTermInvalid
                                : null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          key: const Key('debtPaidField'),
                          controller: _paid,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: InputDecoration(labelText: l10n.debtPaidLabel),
                          validator: (v) {
                            final n = int.tryParse(v ?? '') ?? 0;
                            final term = int.tryParse(_term.text);
                            return (term != null && n >= term) ? l10n.debtPaidInvalid : null;
                          },
                        ),
                      ),
                    ],
                  ),
                  if (preview != null) _InstalmentPreview(preview: preview),
                ],
                DebtPlan.reducing => [
                  amountField(
                    key: const Key('debtBalanceField'),
                    controller: _balance,
                    labelText: l10n.debtBalanceLabel,
                  ),
                  originalField(),
                  rateField(_islamic ? l10n.debtProfitRateLabel : l10n.debtRateLabel),
                ],
                DebtPlan.flexible => [
                  amountField(
                    key: const Key('debtBalanceField'),
                    controller: _balance,
                    labelText: _isLent ? l10n.debtLentAmountLabel : l10n.debtBalanceLabel,
                  ),
                  if (!_isLent) originalField(),
                ],
              },
            if (_followCard || (d != null && d.plan == DebtPlan.reducing))
              rateField(_islamic ? l10n.debtProfitRateLabel : l10n.debtRateLabel),
            if (!_isLent && _plan != DebtPlan.instalment)
              amountField(
                key: const Key('debtPaymentField'),
                controller: _payment,
                labelText: l10n.debtPaymentLabel,
                helper: l10n.debtPaymentHelp,
                optional: true,
              ),
            if (d != null && d.plan == DebtPlan.instalment && d.paymentSen != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  l10n.instalmentFixed(Money.format(d.paymentSen!)),
                  style: theme.textTheme.bodyMedium?.copyWith(color: context.finance.subtleText),
                ),
              ),
            if (_kind == DebtKind.creditCard && !_isLent)
              amountField(
                key: const Key('debtLimitField'),
                controller: _limit,
                labelText: l10n.creditLimitLabel,
                optional: true,
              ),
            if (!_monthlyOnly && !_followsCard)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: DropdownButtonFormField<PaymentFrequencyChoice>(
                  key: const Key('debtFrequencyField'),
                  isExpanded: true,
                  initialValue: _frequency,
                  style: theme.textTheme.bodyLarge,
                  decoration: InputDecoration(labelText: l10n.debtFrequencyLabel),
                  items: [
                    for (final c in PaymentFrequencyChoice.values)
                      DropdownMenuItem(value: c, child: Text(c.label(l10n))),
                  ],
                  onChanged: (v) => setState(() => _frequency = v ?? PaymentFrequencyChoice.monthly),
                ),
              ),
            if (!_isLent && !_byDay) ...[
              Text(l10n.debtFirstDueLabel, style: theme.textTheme.bodySmall),
              const SizedBox(height: 6),
              DateField(
                key: const Key('debtFirstDueField'),
                value: _firstDue ?? _defaultFirstDue,
                allowFuture: true,
                onChanged: (v) => setState(() => _firstDue = v),
              ),
            ],
            if (!_isLent && _byDay)
              DropdownButtonFormField<int?>(
                key: const Key('debtDueDayField'),
                isExpanded: true,
                initialValue: _dueDay,
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(labelText: l10n.dueDayLabel),
                items: [
                  DropdownMenuItem(value: null, child: Text(l10n.dueDayNone)),
                  for (var day = 1; day <= 31; day++)
                    DropdownMenuItem(value: day, child: Text(l10n.dueDayOption(day))),
                ],
                onChanged: (v) => setState(() => _dueDay = v),
              ),
            if (d != null && !d.followsCard)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  l10n.debtBalanceEditHint,
                  style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
                ),
              ),
            if (!_isLent)
              SwitchListTile(
                key: const Key('extraAllowedSwitch'),
                contentPadding: const EdgeInsets.only(top: 12),
                value: _extraAllowed,
                title: Text(l10n.debtExtraAllowedTitle),
                subtitle: Text(l10n.debtExtraAllowedHelp),
                onChanged: (v) => setState(() => _extraAllowed = v),
              ),
            if (_canRecord)
              SwitchListTile(
                key: const Key('recordLoanSwitch'),
                contentPadding: const EdgeInsets.only(top: 12),
                value: _record ?? _recordDefault,
                title: Text(_isLent ? l10n.recordLentTitle : l10n.recordBorrowedTitle),
                subtitle: Text(_isLent ? l10n.recordLentHelp : l10n.recordBorrowedHelp),
                onChanged: (v) => setState(() => _record = v),
              ),
            label(l10n.walletLabel),
            wallets.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => ErrorState(onRetry: () => ref.invalidate(walletsProvider)),
              data: (active) {
                final options = [
                  for (final w in active)
                    if (!_followCard || w != _cardWallet) w,
                  if (_wallet != null && !active.contains(_wallet)) _wallet!,
                ];
                return WalletPicker(
                  wallets: options,
                  selected: _wallet ?? options.firstOrNull,
                  onSelected: (w) => setState(() => _wallet = w),
                );
              },
            ),
            label(l10n.repaymentCategoryLabel),
            categories.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => ErrorState(onRetry: () => ref.invalidate(categoriesProvider(type))),
              data: (active) {
                final selected = _category ?? _defaultCategory(active);
                final items = [...active, if (selected != null && !active.contains(selected)) selected];
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final c in items)
                      ChoiceChip(
                        avatar: Icon(c.icon, size: 18, color: c == selected ? Colors.white : c.color),
                        label: Text(c.label(l10n)),
                        selected: c == selected,
                        showCheckmark: false,
                        selectedColor: c.color,
                        labelStyle: TextStyle(
                          fontFamily: AppTheme.fontFamily,
                          fontWeight: FontWeight.w600,
                          color: c == selected ? Colors.white : theme.colorScheme.onSurface,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        onSelected: (_) => setState(() {
                          _category = c;
                          _categoryError = false;
                        }),
                      ),
                  ],
                );
              },
            ),
            if (_categoryError)
              Padding(
                padding: const EdgeInsets.only(top: 8, left: 4),
                child: Text(
                  l10n.categoryRequired,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                ),
              ),
            const SizedBox(height: 20),
            TextFormField(
              key: const Key('debtNoteField'),
              controller: _note,
              maxLength: Debt.maxNoteLength,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.debtNoteLabel,
                prefixIcon: const Icon(Icons.notes_rounded),
              ),
            ),
            if (_followCard && _cardWallet != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  l10n.cardPaymentsAreTransfers(_cardWallet!.label(l10n)),
                  style: theme.textTheme.bodySmall?.copyWith(color: context.finance.subtleText),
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
}

class _InstalmentPreview extends StatelessWidget {
  const _InstalmentPreview({required this.preview});

  final ({int instalment, int interest, int total, int left}) preview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    Widget row(String label, int sen, {bool strong = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          Text(
            Money.format(sen),
            style: (strong ? theme.textTheme.titleSmall : theme.textTheme.bodyMedium)?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );

    return Container(
      key: const Key('instalmentPreview'),
      margin: const EdgeInsets.only(top: 16, bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          row(l10n.monthlyInstalment, preview.instalment, strong: true),
          row(l10n.totalInterest, preview.interest),
          row(l10n.totalPayable, preview.total),
          row(l10n.leftToPay, preview.left, strong: true),
        ],
      ),
    );
  }
}

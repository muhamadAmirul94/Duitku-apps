import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/money/money.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../dashboard/application/dashboard_providers.dart';
import '../../transactions/domain/category.dart';
import '../../transactions/domain/transaction_query.dart';
import '../../transactions/domain/transaction_type.dart';
import '../../transactions/presentation/category_visuals.dart';
import '../../transactions/presentation/widgets/transaction_tile.dart';
import '../../wallets/application/wallet_providers.dart';
import '../../wallets/domain/wallet.dart';
import '../../wallets/presentation/wallet_visuals.dart';
import '../application/report_providers.dart';
import '../domain/report.dart';
import 'report_labels.dart';
import 'reports_screen.dart';

/// Finds transactions by note, category, wallet or exact amount, narrowed by
/// type, wallet, category and dates.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _text = '';
  TransactionType? _type;
  int? _walletId;
  int? _categoryId;
  DateRange? _range;

  bool get _hasFilters => _type != null || _walletId != null || _categoryId != null || _range != null;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onText(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _text = value.trim());
    });
  }

  Future<void> _pickDates() async {
    final now = ref.read(clockProvider)();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _range == null ? null : DateTimeRange(start: _range!.start, end: _range!.lastDay),
    );
    if (picked != null) setState(() => _range = DateRange.days(picked.start, picked.end));
  }

  Future<void> _pickCategory(List<Category> categories) async {
    final l10n = AppLocalizations.of(context);
    final shown = [
      for (final c in categories)
        if (_type == null || c.type == _type) c,
    ];
    final picked = await showModalBottomSheet<(int?,)>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.75),
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(
                leading: const Icon(Icons.category_outlined),
                title: Text(l10n.searchAllCategories),
                trailing: _categoryId == null ? const Icon(Icons.check_rounded) : null,
                onTap: () => Navigator.pop(context, (null,)),
              ),
              for (final c in shown)
                ListTile(
                  key: Key('categoryOption_${c.id}'),
                  leading: CategoryAvatar(category: c, size: 36),
                  title: Text(c.label(l10n)),
                  subtitle: Text(
                    [
                      c.type == TransactionType.income ? l10n.income : l10n.expense,
                      if (c.isArchived) l10n.archivedLabel,
                    ].join(' · '),
                  ),
                  trailing: _categoryId == c.id ? const Icon(Icons.check_rounded) : null,
                  onTap: () => Navigator.pop(context, (c.id,)),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) setState(() => _categoryId = picked.$1);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final categories = ref.watch(allCategoriesProvider).value ?? const <Category>[];
    final wallets =
        ref.watch(walletBalancesProvider).value?.map((b) => b.wallet).toList() ?? const <Wallet>[];
    final selectedWallet = wallets.where((w) => w.id == _walletId).firstOrNull;
    final selectedCategory = categories.where((c) => c.id == _categoryId).firstOrNull;

    // Built-in names are translated in the app, so name matches are found
    // here and passed to the query as ids.
    final needle = _text.toLowerCase();
    final query = TransactionQuery(
      start: _range?.start,
      end: _range?.end,
      walletId: _walletId,
      type: _type,
      categoryId: _categoryId,
      text: _text,
      textCategoryIds: needle.isEmpty
          ? const {}
          : {
              for (final c in categories)
                if (c.label(l10n).toLowerCase().contains(needle)) c.id,
            },
      textWalletIds: needle.isEmpty
          ? const {}
          : {
              for (final w in wallets)
                if (w.label(l10n).toLowerCase().contains(needle)) w.id,
            },
      limit: kSearchLimit,
    );
    final active = _text.isNotEmpty || _hasFilters;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          key: const Key('searchField'),
          controller: _controller,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onChanged: _onText,
          decoration: InputDecoration(
            hintText: l10n.searchHint,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            suffixIcon: _controller.text.isEmpty
                ? null
                : IconButton(
                    tooltip: l10n.searchClear,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _controller.clear();
                      _debounce?.cancel();
                      setState(() => _text = '');
                    },
                  ),
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Wrap(
              spacing: 0,
              runSpacing: 4,
              children: [
                for (final (value, label) in [
                  (TransactionType.expense, l10n.expense),
                  (TransactionType.income, l10n.income),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      key: Key('searchType_${value.name}'),
                      label: Text(label),
                      selected: _type == value,
                      onSelected: (on) => setState(() {
                        _type = on ? value : null;
                        // A category of the other type would match nothing.
                        if (on && selectedCategory != null && selectedCategory.type != value) {
                          _categoryId = null;
                        }
                      }),
                    ),
                  ),
                if (wallets.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: WalletFilterChip(
                      wallets: wallets,
                      selected: selectedWallet,
                      onChanged: (id) => setState(() => _walletId = id),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: InputChip(
                    key: const Key('searchCategoryChip'),
                    avatar: Icon(
                      selectedCategory?.icon ?? Icons.category_outlined,
                      size: 16,
                      color: selectedCategory?.color,
                    ),
                    label: Text(selectedCategory?.label(l10n) ?? l10n.searchAllCategories),
                    selected: selectedCategory != null,
                    showCheckmark: false,
                    onPressed: () => _pickCategory(categories),
                    onDeleted: selectedCategory == null ? null : () => setState(() => _categoryId = null),
                  ),
                ),
                InputChip(
                  key: const Key('searchDateChip'),
                  avatar: const Icon(Icons.date_range_rounded, size: 16),
                  label: Text(_range?.label(locale) ?? l10n.searchAnyTime),
                  selected: _range != null,
                  showCheckmark: false,
                  onPressed: _pickDates,
                  onDeleted: _range == null ? null : () => setState(() => _range = null),
                ),
              ],
            ),
          ),
          Expanded(
            child: !active
                ? Center(
                    child: EmptyState(
                      icon: Icons.manage_search_rounded,
                      title: l10n.searchIntroTitle,
                      message: l10n.searchIntroBody,
                    ),
                  )
                : ref
                      .watch(transactionSearchProvider(query))
                      .when(
                        skipLoadingOnReload: true,
                        loading: () => const Center(child: CircularProgressIndicator()),
                        error: (_, _) =>
                            ErrorState(onRetry: () => ref.invalidate(transactionSearchProvider(query))),
                        data: (results) {
                          if (results.isEmpty) {
                            return Center(
                              child: EmptyState(
                                icon: Icons.search_off_rounded,
                                title: l10n.searchNoResults,
                                message: l10n.searchNoResultsBody,
                              ),
                            );
                          }
                          final totals = totalsOf(results);
                          return ListView(
                            key: const Key('searchResults'),
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(6, 4, 6, 10),
                                child: Text(
                                  [
                                    l10n.searchResultCount(results.length),
                                    if (totals.incomeSen > 0)
                                      '${l10n.income} ${Money.format(totals.incomeSen)}',
                                    if (totals.expenseSen > 0)
                                      '${l10n.expense} ${Money.format(totals.expenseSen)}',
                                  ].join(' · '),
                                  key: const Key('searchSummary'),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: context.finance.subtleText,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                  child: Column(
                                    children: [
                                      for (final t in results)
                                        TransactionTile(
                                          transaction: t,
                                          showWallet: wallets.length > 1,
                                          onTap: () => context.push(Routes.editTransaction(t.id)),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              if (results.length >= kSearchLimit)
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(
                                    l10n.searchLimited(kSearchLimit),
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: context.finance.subtleText,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

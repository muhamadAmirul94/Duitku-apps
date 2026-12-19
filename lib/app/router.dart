import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/backup/presentation/backup_screen.dart';
import '../features/bills/presentation/bill_form_screen.dart';
import '../features/bills/presentation/bills_screen.dart';
import '../features/budgets/presentation/budget_form_screen.dart';
import '../features/budgets/presentation/budgets_screen.dart';
import '../features/categories/presentation/categories_screen.dart';
import '../features/categories/presentation/category_form_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/debts/domain/debt.dart';
import '../features/debts/presentation/debt_detail_screen.dart';
import '../features/debts/presentation/debt_form_screen.dart';
import '../features/debts/presentation/debt_reminder_settings_screen.dart';
import '../features/debts/presentation/debts_screen.dart';
import '../features/debts/presentation/payoff_planner_screen.dart';
import '../features/forecast/presentation/forecast_screen.dart';
import '../features/forecast/presentation/health_screen.dart';
import '../features/insights/presentation/insights_screen.dart';
import '../features/networth/presentation/asset_detail_screen.dart';
import '../features/networth/presentation/asset_form_screen.dart';
import '../features/networth/presentation/net_worth_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/premium/presentation/premium_screen.dart';
import '../features/profile/presentation/profile_form_screen.dart';
import '../features/receipts/presentation/receipt_storage_screen.dart';
import '../features/reports/presentation/category_report_screen.dart';
import '../features/reports/presentation/reports_screen.dart';
import '../features/reports/presentation/search_screen.dart';
import '../features/savings/presentation/goal_detail_screen.dart';
import '../features/savings/presentation/goal_form_screen.dart';
import '../features/savings/presentation/savings_account_detail_screen.dart';
import '../features/savings/presentation/savings_account_form_screen.dart';
import '../features/savings/presentation/savings_screen.dart';
import '../features/security/presentation/pin_setup_screen.dart';
import '../features/security/presentation/security_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/shell/presentation/home_shell.dart';
import '../features/splash/presentation/splash_screen.dart';
import '../features/transactions/domain/transaction_type.dart';
import '../features/transactions/presentation/transaction_form_screen.dart';
import '../features/transactions/presentation/transactions_screen.dart';
import '../features/wallets/presentation/transfer_form_screen.dart';
import '../features/wallets/presentation/wallet_form_screen.dart';
import '../features/wallets/presentation/wallets_screen.dart';
import '../features/zakat/presentation/zakat_screen.dart';
import 'routes.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.splash,
    routes: [
      GoRoute(path: Routes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: Routes.onboarding, builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: Routes.profileSetup, builder: (_, _) => const ProfileFormScreen(isFirstRun: true)),
      GoRoute(
        path: Routes.profileEdit,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const ProfileFormScreen(isFirstRun: false),
      ),
      GoRoute(
        path: Routes.newTransaction,
        parentNavigatorKey: _rootKey,
        builder: (_, state) => TransactionFormScreen(
          initialType: state.uri.queryParameters['type'] == 'income'
              ? TransactionType.income
              : TransactionType.expense,
        ),
      ),
      GoRoute(
        path: '/transaction/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) =>
            TransactionFormScreen(transactionId: int.tryParse(state.pathParameters['id'] ?? '')),
      ),
      GoRoute(
        path: Routes.newBudget,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const BudgetFormScreen(),
      ),
      GoRoute(
        path: '/budget/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => BudgetFormScreen(budgetId: int.tryParse(state.pathParameters['id'] ?? '')),
      ),
      GoRoute(
        path: Routes.categories,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const CategoriesScreen(),
      ),
      GoRoute(
        path: '/category/new',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => CategoryFormScreen(
          type: state.uri.queryParameters['type'] == 'income'
              ? TransactionType.income
              : TransactionType.expense,
        ),
      ),
      GoRoute(
        path: '/category/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => CategoryFormScreen(categoryId: int.tryParse(state.pathParameters['id'] ?? '')),
      ),
      GoRoute(path: Routes.wallets, parentNavigatorKey: _rootKey, builder: (_, _) => const WalletsScreen()),
      GoRoute(
        path: Routes.newWallet,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const WalletFormScreen(),
      ),
      GoRoute(
        path: '/wallet/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => WalletFormScreen(walletId: int.tryParse(state.pathParameters['id'] ?? '')),
      ),
      GoRoute(
        path: Routes.newTransfer,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const TransferFormScreen(),
      ),
      GoRoute(
        path: '/transfer/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => TransferFormScreen(transferId: int.tryParse(state.pathParameters['id'] ?? '')),
      ),
      GoRoute(path: Routes.bills, parentNavigatorKey: _rootKey, builder: (_, _) => const BillsScreen()),
      GoRoute(
        path: '/bill/new',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => BillFormScreen(
          initialType: state.uri.queryParameters['type'] == 'income'
              ? TransactionType.income
              : TransactionType.expense,
        ),
      ),
      GoRoute(
        path: '/bill/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => BillFormScreen(billId: int.tryParse(state.pathParameters['id'] ?? '')),
      ),
      GoRoute(path: Routes.debts, parentNavigatorKey: _rootKey, builder: (_, _) => const DebtsScreen()),
      GoRoute(
        path: Routes.payoffPlanner,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const PayoffPlannerScreen(),
      ),
      GoRoute(
        path: Routes.debtReminders,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const DebtReminderSettingsScreen(),
      ),
      GoRoute(
        path: '/debt/new',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => DebtFormScreen(
          initialDirection: state.uri.queryParameters['direction'] == DebtDirection.lent.dbValue
              ? DebtDirection.lent
              : DebtDirection.borrowed,
        ),
      ),
      GoRoute(
        path: '/debt/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => _debtScreen(state, (id) => DebtDetailScreen(debtId: id)),
      ),
      GoRoute(
        path: '/debt/:id/edit',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => _debtScreen(state, (id) => DebtFormScreen(debtId: id)),
      ),
      GoRoute(path: Routes.savings, parentNavigatorKey: _rootKey, builder: (_, _) => const SavingsScreen()),
      GoRoute(path: Routes.insights, parentNavigatorKey: _rootKey, builder: (_, _) => const InsightsScreen()),
      GoRoute(path: Routes.forecast, parentNavigatorKey: _rootKey, builder: (_, _) => const ForecastScreen()),
      GoRoute(path: Routes.health, parentNavigatorKey: _rootKey, builder: (_, _) => const HealthScreen()),
      GoRoute(path: Routes.netWorth, parentNavigatorKey: _rootKey, builder: (_, _) => const NetWorthScreen()),
      GoRoute(path: Routes.zakat, parentNavigatorKey: _rootKey, builder: (_, _) => const ZakatScreen()),
      GoRoute(
        path: '/asset/new',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => AssetFormScreen(liability: state.uri.queryParameters['side'] == 'liability'),
      ),
      GoRoute(
        path: '/asset/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => _assetScreen(state, (id) => AssetDetailScreen(assetId: id)),
      ),
      GoRoute(
        path: '/asset/:id/edit',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => _assetScreen(state, (id) => AssetFormScreen(assetId: id)),
      ),
      GoRoute(path: Routes.newGoal, parentNavigatorKey: _rootKey, builder: (_, _) => const GoalFormScreen()),
      GoRoute(
        path: '/goal/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => _savingsScreen(state, (id) => GoalDetailScreen(goalId: id)),
      ),
      GoRoute(
        path: '/goal/:id/edit',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => _savingsScreen(state, (id) => GoalFormScreen(goalId: id)),
      ),
      GoRoute(
        path: Routes.newSavingsAccount,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const SavingsAccountFormScreen(),
      ),
      GoRoute(
        path: '/savings-account/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => _savingsScreen(state, (id) => SavingsAccountDetailScreen(accountId: id)),
      ),
      GoRoute(
        path: '/savings-account/:id/edit',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => _savingsScreen(state, (id) => SavingsAccountFormScreen(accountId: id)),
      ),
      GoRoute(path: Routes.search, parentNavigatorKey: _rootKey, builder: (_, _) => const SearchScreen()),
      GoRoute(path: Routes.security, parentNavigatorKey: _rootKey, builder: (_, _) => const SecurityScreen()),
      GoRoute(
        path: '/security/pin',
        parentNavigatorKey: _rootKey,
        builder: (_, state) => PinSetupScreen(flow: PinFlow.fromName(state.uri.queryParameters['flow'])),
      ),
      GoRoute(path: Routes.backup, parentNavigatorKey: _rootKey, builder: (_, _) => const BackupScreen()),
      GoRoute(path: Routes.premium, parentNavigatorKey: _rootKey, builder: (_, _) => const PremiumScreen()),
      GoRoute(
        path: Routes.receiptStorage,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const ReceiptStorageScreen(),
      ),
      GoRoute(
        path: '/category-report/:id',
        parentNavigatorKey: _rootKey,
        builder: (_, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          return id == null ? const ReportsScreen() : CategoryReportScreen(categoryId: id);
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => HomeShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.home, builder: (_, _) => const DashboardScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.transactions, builder: (_, _) => const TransactionsScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.budgets, builder: (_, _) => const BudgetsScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.reports, builder: (_, _) => const ReportsScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen())],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Debt routes need a numeric id; anything else shows the debts list.
Widget _debtScreen(GoRouterState state, Widget Function(int id) build) {
  final id = int.tryParse(state.pathParameters['id'] ?? '');
  return id == null ? const DebtsScreen() : build(id);
}

/// Goal and savings account routes need a numeric id; anything else shows the
/// savings screen.
Widget _savingsScreen(GoRouterState state, Widget Function(int id) build) {
  final id = int.tryParse(state.pathParameters['id'] ?? '');
  return id == null ? const SavingsScreen() : build(id);
}

Widget _assetScreen(GoRouterState state, Widget Function(int id) build) {
  final id = int.tryParse(state.pathParameters['id'] ?? '');
  return id == null ? const NetWorthScreen() : build(id);
}

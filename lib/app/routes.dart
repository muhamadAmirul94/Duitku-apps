/// Route paths used across the app.
abstract final class Routes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const profileSetup = '/profile-setup';
  static const home = '/home';
  static const transactions = '/transactions';
  static const settings = '/settings';
  static const profileEdit = '/profile';
  static const newTransaction = '/transaction/new';
  static const budgets = '/budgets';
  static const newBudget = '/budget/new';
  static const categories = '/categories';
  static const wallets = '/wallets';
  static const newWallet = '/wallet/new';
  static const newTransfer = '/transfer/new';
  static const bills = '/bills';
  static const debts = '/debts';
  static const payoffPlanner = '/debts/planner';
  static const debtReminders = '/debts/reminders';
  static const savings = '/savings';
  static const newGoal = '/goal/new';
  static const newSavingsAccount = '/savings-account/new';
  static const reports = '/reports';
  static const search = '/search';
  static const receiptStorage = '/receipts';
  static const security = '/security';
  static const backup = '/backup';
  static const premium = '/premium';
  static const insights = '/insights';
  static const forecast = '/forecast';
  static const health = '/health';
  static const netWorth = '/net-worth';
  static const zakat = '/zakat';

  /// The PIN screen; `flow` is a `PinFlow` name.
  static String pin(Enum flow) => '/security/pin?flow=${flow.name}';

  static String categoryReport(int id) => '/category-report/$id';

  static String editTransaction(int id) => '/transaction/$id';

  static String editBudget(int id) => '/budget/$id';

  static String newCategory(String type) => '/category/new?type=$type';

  static String editCategory(int id) => '/category/$id';

  static String editWallet(int id) => '/wallet/$id';

  static String editTransfer(int id) => '/transfer/$id';

  static String newBill({String type = 'expense'}) => '/bill/new?type=$type';

  static String editBill(int id) => '/bill/$id';

  static String newDebt({String direction = 'borrowed'}) => '/debt/new?direction=$direction';

  static String debt(int id) => '/debt/$id';

  static String editDebt(int id) => '/debt/$id/edit';

  static String goal(int id) => '/goal/$id';

  static String editGoal(int id) => '/goal/$id/edit';

  static String savingsAccount(int id) => '/savings-account/$id';

  /// [liability] picks the side of a new item.
  static String newAsset({bool liability = false}) => '/asset/new?side=${liability ? 'liability' : 'asset'}';

  static String asset(int id) => '/asset/$id';

  static String editAsset(int id) => '/asset/$id/edit';

  static String editSavingsAccount(int id) => '/savings-account/$id/edit';
}

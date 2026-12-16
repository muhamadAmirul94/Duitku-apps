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

  static String editTransaction(int id) => '/transaction/$id';

  static String editBudget(int id) => '/budget/$id';

  static String newCategory(String type) => '/category/new?type=$type';

  static String editCategory(int id) => '/category/$id';
}

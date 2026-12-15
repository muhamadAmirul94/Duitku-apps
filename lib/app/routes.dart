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

  static String editTransaction(int id) => '/transaction/$id';
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/database/default_categories.dart';
import '../../../core/database/default_wallets.dart';
import '../../profile/application/profile_controller.dart';
import '../../receipts/application/receipt_providers.dart';
import '../../security/application/app_lock.dart';
import 'settings_controller.dart';

final dataResetServiceProvider = Provider<DataResetService>((ref) => DataResetService(ref));

/// Permanently erases the user's data from this device: transactions,
/// transfers, bills, debts, savings goals and accounts, budgets, custom categories and wallets, profile and
/// settings, receipt photos and the app lock. Scheduled bill reminders are cancelled by the next reminder sync.
/// Built-in categories and the Cash wallet are kept but restored to their
/// defaults.
class DataResetService {
  DataResetService(this._ref);

  final Ref _ref;

  Future<void> deleteAllData() async {
    final db = _ref.read(databaseProvider);
    await db.transaction((txn) async {
      await txn.delete('receipts');
      await txn.delete('goal_entries');
      await txn.delete('goals');
      await txn.delete('savings_balances');
      await txn.delete('savings_accounts');
      await txn.delete('transfers');
      await txn.delete('transactions');
      await txn.delete('bills');
      await txn.delete('debts');
      await txn.delete('budgets');
      // Keep only the built-in Cash wallet, restored to its defaults.
      await txn.delete('wallets', where: 'system_key IS NULL');
      await txn.update('wallets', {
        'kind': 'cash',
        'name': null,
        'color': DefaultWallets.cashColor,
        'opening_balance_sen': 0,
        'sort_order': 0,
        'is_archived': 0,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      }, where: "system_key = 'cash'");
      await txn.delete('categories', where: 'system_key IS NULL');
      // Restore built-in categories to their original state.
      for (var i = 0; i < DefaultCategories.all.length; i++) {
        final (_, key, icon, color) = DefaultCategories.all[i];
        await txn.update(
          'categories',
          {'name': null, 'icon': icon, 'color': color, 'sort_order': i, 'is_archived': 0},
          where: 'system_key = ?',
          whereArgs: [key],
        );
      }
      await txn.delete('profile');
      await txn.delete('settings');
    });
    _ref.read(receiptFilesProvider).clear();
    // A fresh start: the app lock goes too (it is not in the database).
    await _ref.read(appLockProvider.notifier).disable();
    // Rebuild the file so deleted rows do not linger in free pages.
    await db.execute('VACUUM');
    _ref.invalidate(settingsControllerProvider);
    _ref.invalidate(profileControllerProvider);
    _ref.read(dataRevisionProvider.notifier).bump();
  }
}

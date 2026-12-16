import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/database/default_categories.dart';
import '../../profile/application/profile_controller.dart';
import 'settings_controller.dart';

final dataResetServiceProvider = Provider<DataResetService>((ref) => DataResetService(ref));

/// Permanently erases the user's data from this device: transactions,
/// budgets, custom categories, profile and settings. Built-in categories are
/// kept but restored to their defaults.
class DataResetService {
  DataResetService(this._ref);

  final Ref _ref;

  Future<void> deleteAllData() async {
    final db = _ref.read(databaseProvider);
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('budgets');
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
    // Rebuild the file so deleted rows do not linger in free pages.
    await db.execute('VACUUM');
    _ref.invalidate(settingsControllerProvider);
    _ref.invalidate(profileControllerProvider);
    _ref.read(dataRevisionProvider.notifier).bump();
  }
}

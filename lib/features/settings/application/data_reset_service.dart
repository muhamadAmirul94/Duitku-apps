import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../profile/application/profile_controller.dart';
import 'settings_controller.dart';

final dataResetServiceProvider = Provider<DataResetService>((ref) => DataResetService(ref));

/// Permanently erases the user's data from this device. Built-in
/// categories are kept because they are app data, not user data.
class DataResetService {
  DataResetService(this._ref);

  final Ref _ref;

  Future<void> deleteAllData() async {
    final db = _ref.read(databaseProvider);
    await db.transaction((txn) async {
      await txn.delete('transactions');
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

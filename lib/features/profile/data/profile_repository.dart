import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../domain/user_profile.dart';

/// Stores the single local user profile (row id = 1). No account, no server.
class ProfileRepository {
  ProfileRepository(this._db);

  final Database _db;

  Future<UserProfile?> load() async {
    final rows = await _db.query('profile', where: 'id = 1');
    if (rows.isEmpty) return null;
    final row = rows.first;
    return UserProfile(name: row['name'] as String, avatarColor: Color(row['avatar_color'] as int));
  }

  Future<void> save(UserProfile profile) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final values = {
      'name': profile.name.trim(),
      'avatar_color': profile.avatarColor.toARGB32(),
      'updated_at': now,
    };
    final updated = await _db.update('profile', values, where: 'id = 1');
    if (updated == 0) {
      await _db.insert('profile', {...values, 'id': 1, 'created_at': now});
    }
  }
}

import 'package:material_ui/material_ui.dart';

import 'transaction_type.dart';

@immutable
class Category {
  const Category({
    required this.id,
    required this.type,
    required this.systemKey,
    required this.customName,
    required this.iconKey,
    required this.color,
  });

  final int id;
  final TransactionType type;

  /// Set for built-in categories; the display name is translated from it.
  final String? systemKey;

  /// Set for user-created categories (planned for a later phase).
  final String? customName;
  final String iconKey;
  final Color color;

  factory Category.fromRow(Map<String, Object?> row) => Category(
    id: row['id'] as int,
    type: TransactionType.fromDb(row['type'] as String),
    systemKey: row['system_key'] as String?,
    customName: row['name'] as String?,
    iconKey: row['icon'] as String,
    color: Color(row['color'] as int),
  );

  @override
  bool operator ==(Object other) => other is Category && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

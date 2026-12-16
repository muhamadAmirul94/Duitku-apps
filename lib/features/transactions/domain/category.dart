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
    this.sortOrder = 0,
    this.isArchived = false,
  });

  static const int maxNameLength = 30;

  final int id;
  final TransactionType type;

  /// Set for built-in categories; the display name is translated from it.
  final String? systemKey;

  /// Set for user-created categories (planned for a later phase).
  final String? customName;
  final String iconKey;
  final Color color;
  final int sortOrder;
  final bool isArchived;

  bool get isSystem => systemKey != null;

  /// True when a built-in category has been given a custom name.
  bool get isRenamed => isSystem && customName != null;

  factory Category.fromRow(Map<String, Object?> row) => Category(
    id: row['id'] as int,
    type: TransactionType.fromDb(row['type'] as String),
    systemKey: row['system_key'] as String?,
    customName: row['name'] as String?,
    iconKey: row['icon'] as String,
    color: Color(row['color'] as int),
    sortOrder: (row['sort_order'] as int?) ?? 0,
    isArchived: (row['is_archived'] as int?) == 1,
  );

  @override
  bool operator ==(Object other) => other is Category && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

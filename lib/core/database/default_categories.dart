/// The built-in categories as seeded by schema v1.
///
/// Used to restore system categories when the user deletes all data (names,
/// colours, order and archive state may have been customised). Must stay
/// identical to the seed in `Migrations._v1`; a test enforces this.
abstract final class DefaultCategories {
  /// (type, system_key, icon, color) in sort order.
  static const List<(String, String, String, int)> all = [
    ('income', 'salary', 'salary', 0xFF10B981),
    ('income', 'business', 'business', 0xFF0EA5E9),
    ('income', 'investment', 'investment', 0xFF8B5CF6),
    ('income', 'gift', 'gift', 0xFFF59E0B),
    ('income', 'other_income', 'other', 0xFF64748B),
    ('expense', 'food', 'food', 0xFFF97316),
    ('expense', 'transport', 'transport', 0xFF3B82F6),
    ('expense', 'bills', 'bills', 0xFFEF4444),
    ('expense', 'shopping', 'shopping', 0xFFEC4899),
    ('expense', 'groceries', 'groceries', 0xFF22C55E),
    ('expense', 'health', 'health', 0xFF14B8A6),
    ('expense', 'entertainment', 'entertainment', 0xFFA855F7),
    ('expense', 'education', 'education', 0xFF6366F1),
    ('expense', 'family', 'family', 0xFFF43F5E),
    ('expense', 'other_expense', 'other', 0xFF64748B),
  ];
}

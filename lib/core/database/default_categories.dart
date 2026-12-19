/// The built-in categories as seeded by schema v1, followed by those added
/// by schema v5 (debts) and v11 (zakat).
///
/// Used to restore system categories when the user deletes all data (names,
/// colours, order and archive state may have been customised). Must stay
/// identical to the seeds in `Migrations._v1`, `_v5` and `_v11`; a test enforces this.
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
    ('expense', 'debt_out', 'debt_out', 0xFF78716C),
    ('income', 'debt_in', 'debt_in', 0xFF84CC16),
    ('expense', 'zakat', 'charity', 0xFF0D9488),
  ];
}

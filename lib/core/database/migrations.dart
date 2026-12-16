import 'package:sqflite/sqflite.dart';

/// Versioned schema migrations.
///
/// Rules:
/// * Never edit a migration that has shipped. Add a new version instead.
/// * Money columns are INTEGER sen, never REAL.
/// * Timestamps are INTEGER milliseconds since epoch (local time on input).
abstract final class Migrations {
  static int get latestVersion => _steps.length;

  static final List<Future<void> Function(Transaction txn)> _steps = [_v1, _v2];

  /// Applies every migration after [from] up to and including [to].
  static Future<void> run(Database db, {required int from, required int to}) {
    return db.transaction((txn) async {
      for (var version = from + 1; version <= to; version++) {
        await _steps[version - 1](txn);
      }
    });
  }

  static Future<void> _v1(Transaction txn) async {
    await txn.execute('''
      CREATE TABLE settings (
        key   TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )''');

    await txn.execute('''
      CREATE TABLE profile (
        id           INTEGER PRIMARY KEY CHECK (id = 1),
        name         TEXT    NOT NULL,
        avatar_color INTEGER NOT NULL,
        created_at   INTEGER NOT NULL,
        updated_at   INTEGER NOT NULL
      )''');

    await txn.execute('''
      CREATE TABLE categories (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        type        TEXT    NOT NULL CHECK (type IN ('income', 'expense')),
        system_key  TEXT    UNIQUE,
        name        TEXT,
        icon        TEXT    NOT NULL,
        color       INTEGER NOT NULL,
        sort_order  INTEGER NOT NULL DEFAULT 0,
        is_archived INTEGER NOT NULL DEFAULT 0,
        CHECK (system_key IS NOT NULL OR name IS NOT NULL)
      )''');

    await txn.execute('''
      CREATE TABLE transactions (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        type        TEXT    NOT NULL CHECK (type IN ('income', 'expense')),
        amount_sen  INTEGER NOT NULL CHECK (amount_sen > 0),
        category_id INTEGER NOT NULL REFERENCES categories (id),
        note        TEXT,
        occurred_at INTEGER NOT NULL,
        created_at  INTEGER NOT NULL,
        updated_at  INTEGER NOT NULL
      )''');
    await txn.execute('CREATE INDEX idx_transactions_occurred_at ON transactions (occurred_at)');
    await txn.execute('CREATE INDEX idx_transactions_category ON transactions (category_id)');

    // Built-in categories. Names are translated in the UI via system_key.
    const defaults = [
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
    for (var i = 0; i < defaults.length; i++) {
      final (type, key, icon, color) = defaults[i];
      await txn.insert('categories', {
        'type': type,
        'system_key': key,
        'icon': icon,
        'color': color,
        'sort_order': i,
      });
    }
  }

  /// v2 (Phase 2): monthly budgets.
  ///
  /// `category_id` NULL is the overall budget (all expenses). The unique
  /// expression index allows one budget per category and one overall budget.
  /// `start_month` is `year * 100 + month`, the first month the budget applies.
  static Future<void> _v2(Transaction txn) async {
    await txn.execute('''
      CREATE TABLE budgets (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER REFERENCES categories (id) ON DELETE CASCADE,
        amount_sen  INTEGER NOT NULL CHECK (amount_sen > 0),
        rollover    INTEGER NOT NULL DEFAULT 0 CHECK (rollover IN (0, 1)),
        start_month INTEGER NOT NULL CHECK (start_month BETWEEN 190001 AND 999912),
        created_at  INTEGER NOT NULL,
        updated_at  INTEGER NOT NULL
      )''');
    await txn.execute('CREATE UNIQUE INDEX idx_budgets_target ON budgets (IFNULL(category_id, 0))');
  }
}

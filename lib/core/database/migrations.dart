import 'package:sqflite/sqflite.dart';

/// Versioned schema migrations.
///
/// Rules:
/// * Never edit a migration that has shipped. Add a new version instead.
/// * Money columns are INTEGER sen, never REAL.
/// * Timestamps are INTEGER milliseconds since epoch (local time on input).
abstract final class Migrations {
  static int get latestVersion => _steps.length;

  static final List<Future<void> Function(Transaction txn)> _steps = [
    _v1,
    _v2,
    _v3,
    _v4,
    _v5,
    _v6,
    _v7,
    _v8,
    _v9,
    _v10,
    _v11,
  ];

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

  /// v3 (Phase 3): wallets and transfers.
  ///
  /// Every transaction now belongs to a wallet. Existing transactions move to
  /// a built-in "Cash" wallet (`system_key = 'cash'`, translated in the UI)
  /// with an opening balance of 0, so balances are unchanged. The
  /// transactions table is rebuilt because SQLite cannot add a NOT NULL
  /// foreign key column in place.
  static Future<void> _v3(Transaction txn) async {
    await txn.execute('''
      CREATE TABLE wallets (
        id                  INTEGER PRIMARY KEY AUTOINCREMENT,
        kind                TEXT    NOT NULL
                            CHECK (kind IN ('cash', 'bank', 'ewallet', 'credit_card', 'other')),
        system_key          TEXT    UNIQUE,
        name                TEXT,
        opening_balance_sen INTEGER NOT NULL DEFAULT 0,
        color               INTEGER NOT NULL,
        sort_order          INTEGER NOT NULL DEFAULT 0,
        is_archived         INTEGER NOT NULL DEFAULT 0,
        created_at          INTEGER NOT NULL,
        updated_at          INTEGER NOT NULL,
        CHECK (system_key IS NOT NULL OR name IS NOT NULL)
      )''');
    final now = DateTime.now().millisecondsSinceEpoch;
    final cashId = await txn.insert('wallets', {
      'kind': 'cash',
      'system_key': 'cash',
      'color': 0xFF10B981,
      'sort_order': 0,
      'created_at': now,
      'updated_at': now,
    });

    await txn.execute('''
      CREATE TABLE transactions_v3 (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        type        TEXT    NOT NULL CHECK (type IN ('income', 'expense')),
        amount_sen  INTEGER NOT NULL CHECK (amount_sen > 0),
        category_id INTEGER NOT NULL REFERENCES categories (id),
        wallet_id   INTEGER NOT NULL REFERENCES wallets (id),
        note        TEXT,
        occurred_at INTEGER NOT NULL,
        created_at  INTEGER NOT NULL,
        updated_at  INTEGER NOT NULL
      )''');
    await txn.rawInsert(
      '''INSERT INTO transactions_v3
           (id, type, amount_sen, category_id, wallet_id, note, occurred_at, created_at, updated_at)
         SELECT id, type, amount_sen, category_id, ?, note, occurred_at, created_at, updated_at
         FROM transactions''',
      [cashId],
    );
    await txn.execute('DROP TABLE transactions');
    await txn.execute('ALTER TABLE transactions_v3 RENAME TO transactions');
    await txn.execute('CREATE INDEX idx_transactions_occurred_at ON transactions (occurred_at)');
    await txn.execute('CREATE INDEX idx_transactions_category ON transactions (category_id)');
    await txn.execute('CREATE INDEX idx_transactions_wallet ON transactions (wallet_id)');

    await txn.execute('''
      CREATE TABLE transfers (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        from_wallet_id INTEGER NOT NULL REFERENCES wallets (id),
        to_wallet_id   INTEGER NOT NULL REFERENCES wallets (id),
        amount_sen     INTEGER NOT NULL CHECK (amount_sen > 0),
        note           TEXT,
        occurred_at    INTEGER NOT NULL,
        created_at     INTEGER NOT NULL,
        updated_at     INTEGER NOT NULL,
        CHECK (from_wallet_id <> to_wallet_id)
      )''');
    await txn.execute('CREATE INDEX idx_transfers_occurred_at ON transfers (occurred_at)');
    await txn.execute('CREATE INDEX idx_transfers_from ON transfers (from_wallet_id)');
    await txn.execute('CREATE INDEX idx_transfers_to ON transfers (to_wallet_id)');
  }

  /// v4 (Phase 4): bills and recurring income.
  ///
  /// A bill repeats every `interval_count` weeks, months or years from
  /// `start_date` (a `yyyymmdd` calendar date, so no time zone is involved).
  /// `next_index` counts the occurrences already paid or skipped; the next
  /// due date is computed in Dart. Payments are ordinary transactions linked
  /// by `transactions.bill_id`, which is cleared if the bill is deleted.
  static Future<void> _v4(Transaction txn) async {
    await txn.execute('''
      CREATE TABLE bills (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        type           TEXT    NOT NULL CHECK (type IN ('income', 'expense')),
        name           TEXT    NOT NULL CHECK (length(trim(name)) > 0),
        amount_sen     INTEGER NOT NULL CHECK (amount_sen > 0),
        category_id    INTEGER NOT NULL REFERENCES categories (id),
        wallet_id      INTEGER NOT NULL REFERENCES wallets (id),
        frequency      TEXT    NOT NULL CHECK (frequency IN ('weekly', 'monthly', 'yearly')),
        interval_count INTEGER NOT NULL DEFAULT 1 CHECK (interval_count BETWEEN 1 AND 12),
        start_date     INTEGER NOT NULL CHECK (start_date BETWEEN 19000101 AND 99991231),
        next_index     INTEGER NOT NULL DEFAULT 0 CHECK (next_index >= 0),
        remind_days    INTEGER CHECK (remind_days IS NULL OR remind_days BETWEEN 0 AND 30),
        is_active      INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0, 1)),
        created_at     INTEGER NOT NULL,
        updated_at     INTEGER NOT NULL
      )''');
    await txn.execute(
      'ALTER TABLE transactions ADD COLUMN bill_id INTEGER REFERENCES bills (id) ON DELETE SET NULL',
    );
    await txn.execute('CREATE INDEX idx_transactions_bill ON transactions (bill_id)');
  }

  /// v5 (Phase 5): debts and loans.
  ///
  /// `direction` is 'borrowed' (the user owes) or 'lent' (owed to the user).
  /// For a standalone debt, `balance_sen` is what was owed when it was last
  /// set (`balance_at`, ms); repayments recorded after that (transactions
  /// with `debt_id` and an id above `balance_after_id`) reduce it. A credit
  /// card can instead follow a credit-card wallet (`card_wallet_id`), whose
  /// negative balance is the amount owed; then
  /// `balance_sen` and `original_sen` are NULL. `rate_bp` is an annual rate in
  /// basis points (350 = 3.50%). Bills can be linked to a debt as monthly
  /// reminders. Two built-in categories record repayments and loans.
  static Future<void> _v5(Transaction txn) async {
    await txn.execute('''
      CREATE TABLE debts (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        direction        TEXT    NOT NULL CHECK (direction IN ('borrowed', 'lent')),
        kind             TEXT    NOT NULL CHECK (kind IN ('ptptn', 'car', 'home', 'personal',
                                 'credit_card', 'bnpl', 'person', 'other')),
        name             TEXT    NOT NULL CHECK (length(trim(name)) > 0),
        plan             TEXT    NOT NULL CHECK (plan IN ('instalment', 'reducing', 'flexible')),
        balance_sen      INTEGER CHECK (balance_sen IS NULL OR balance_sen >= 0),
        original_sen     INTEGER CHECK (original_sen IS NULL OR original_sen > 0),
        balance_at       INTEGER NOT NULL,
        balance_after_id INTEGER NOT NULL DEFAULT 0,
        rate_bp          INTEGER NOT NULL DEFAULT 0 CHECK (rate_bp BETWEEN 0 AND 10000),
        principal_sen    INTEGER CHECK (principal_sen IS NULL OR principal_sen > 0),
        term_months      INTEGER CHECK (term_months IS NULL OR term_months BETWEEN 1 AND 600),
        payment_sen      INTEGER CHECK (payment_sen IS NULL OR payment_sen > 0),
        due_day          INTEGER CHECK (due_day IS NULL OR due_day BETWEEN 1 AND 31),
        category_id      INTEGER NOT NULL REFERENCES categories (id),
        wallet_id        INTEGER NOT NULL REFERENCES wallets (id),
        card_wallet_id   INTEGER UNIQUE REFERENCES wallets (id),
        credit_limit_sen INTEGER CHECK (credit_limit_sen IS NULL OR credit_limit_sen > 0),
        created_at       INTEGER NOT NULL,
        updated_at       INTEGER NOT NULL,
        CHECK ((card_wallet_id IS NULL) = (balance_sen IS NOT NULL)),
        CHECK ((balance_sen IS NULL) = (original_sen IS NULL))
      )''');
    await txn.execute(
      'ALTER TABLE transactions ADD COLUMN debt_id INTEGER REFERENCES debts (id) ON DELETE SET NULL',
    );
    await txn.execute('CREATE INDEX idx_transactions_debt ON transactions (debt_id)');
    await txn.execute(
      'ALTER TABLE bills ADD COLUMN debt_id INTEGER REFERENCES debts (id) ON DELETE SET NULL',
    );

    final rows = await txn.rawQuery('SELECT COALESCE(MAX(sort_order), -1) + 1 AS next FROM categories');
    final next = rows.first['next']! as int;
    const added = [
      ('expense', 'debt_out', 'debt_out', 0xFF78716C),
      ('income', 'debt_in', 'debt_in', 0xFF84CC16),
    ];
    for (var i = 0; i < added.length; i++) {
      final (type, key, icon, color) = added[i];
      await txn.insert('categories', {
        'type': type,
        'system_key': key,
        'icon': icon,
        'color': color,
        'sort_order': next + i,
      });
    }
  }

  /// v6 (Phase 6): savings goals and manually tracked long-term savings.
  ///
  /// A goal's saved amount is the sum of its `goal_entries` (positive: money
  /// added, negative: money taken out). An entry that moved money between
  /// wallets points at its transfer, whose amount and date win, so editing
  /// the transfer keeps the goal in step; deleting the transfer removes the
  /// entry. `target_date` and `recorded_on` are `yyyymmdd` calendar days.
  /// Savings accounts (ASB, Tabung Haji, EPF...) are balances typed in by the
  /// user: never wallets, never in any total balance.
  static Future<void> _v6(Transaction txn) async {
    await txn.execute('''
      CREATE TABLE goals (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        kind        TEXT    NOT NULL CHECK (kind IN ('emergency', 'hari_raya', 'wedding', 'hajj', 'house',
                                                     'education', 'travel', 'vehicle', 'gadget', 'other')),
        name        TEXT    NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 40),
        target_sen  INTEGER NOT NULL CHECK (target_sen > 0),
        target_date INTEGER CHECK (target_date IS NULL OR target_date BETWEEN 19000101 AND 99991231),
        wallet_id   INTEGER REFERENCES wallets (id) ON DELETE SET NULL,
        archived_at INTEGER,
        created_at  INTEGER NOT NULL,
        updated_at  INTEGER NOT NULL
      )''');
    await txn.execute('''
      CREATE TABLE goal_entries (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        goal_id     INTEGER NOT NULL REFERENCES goals (id) ON DELETE CASCADE,
        amount_sen  INTEGER NOT NULL CHECK (amount_sen <> 0),
        transfer_id INTEGER UNIQUE REFERENCES transfers (id) ON DELETE CASCADE,
        occurred_at INTEGER NOT NULL,
        created_at  INTEGER NOT NULL
      )''');
    await txn.execute('CREATE INDEX idx_goal_entries_goal ON goal_entries (goal_id)');
    await txn.execute('''
      CREATE TABLE savings_accounts (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        kind       TEXT    NOT NULL CHECK (kind IN ('asb', 'tabung_haji', 'epf', 'sspn', 'prs', 'other')),
        name       TEXT    CHECK (name IS NULL OR length(trim(name)) BETWEEN 1 AND 40),
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        CHECK (kind <> 'other' OR name IS NOT NULL)
      )''');
    await txn.execute('''
      CREATE TABLE savings_balances (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        account_id  INTEGER NOT NULL REFERENCES savings_accounts (id) ON DELETE CASCADE,
        balance_sen INTEGER NOT NULL CHECK (balance_sen >= 0),
        recorded_on INTEGER NOT NULL CHECK (recorded_on BETWEEN 19000101 AND 99991231),
        created_at  INTEGER NOT NULL,
        UNIQUE (account_id, recorded_on)
      )''');
  }

  /// Phase 8: receipt photos attached to transactions. The images are files
  /// in the app's private storage; a row records the file name and size.
  /// Rows go with their transaction; files without a row are swept.
  static Future<void> _v7(Transaction txn) async {
    await txn.execute('''
      CREATE TABLE receipts (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_id INTEGER NOT NULL REFERENCES transactions (id) ON DELETE CASCADE,
        file_name      TEXT    NOT NULL UNIQUE CHECK (length(file_name) BETWEEN 5 AND 80),
        size_bytes     INTEGER NOT NULL CHECK (size_bytes >= 0),
        created_at     INTEGER NOT NULL
      )''');
    await txn.execute('CREATE INDEX idx_receipts_transaction ON receipts (transaction_id)');
  }

  /// Phase 11 debts: business debts, creditor, notes, payment frequency, first due date, whether
  /// extra payments are allowed, manual priority and archiving.
  ///
  /// SQLite cannot change a CHECK constraint, so the table is rebuilt. Dropping `debts` with
  /// foreign keys on would clear `debt_id` on transactions and bills (ON DELETE SET NULL), so the
  /// links are saved first and written back afterwards.
  static Future<void> _v8(Transaction txn) async {
    await txn.execute(
      'CREATE TEMP TABLE v8_tx_links AS SELECT id, debt_id FROM transactions WHERE debt_id IS NOT NULL',
    );
    await txn.execute(
      'CREATE TEMP TABLE v8_bill_links AS SELECT id, debt_id FROM bills WHERE debt_id IS NOT NULL',
    );
    await txn.execute('''
      CREATE TABLE debts_v8 (
        id               INTEGER PRIMARY KEY AUTOINCREMENT,
        direction        TEXT    NOT NULL CHECK (direction IN ('borrowed', 'lent')),
        kind             TEXT    NOT NULL CHECK (kind IN ('ptptn', 'car', 'home', 'personal',
                                 'credit_card', 'bnpl', 'person', 'business', 'other')),
        name             TEXT    NOT NULL CHECK (length(trim(name)) > 0),
        plan             TEXT    NOT NULL CHECK (plan IN ('instalment', 'reducing', 'flexible')),
        balance_sen      INTEGER CHECK (balance_sen IS NULL OR balance_sen >= 0),
        original_sen     INTEGER CHECK (original_sen IS NULL OR original_sen > 0),
        balance_at       INTEGER NOT NULL,
        balance_after_id INTEGER NOT NULL DEFAULT 0,
        rate_bp          INTEGER NOT NULL DEFAULT 0 CHECK (rate_bp BETWEEN 0 AND 10000),
        principal_sen    INTEGER CHECK (principal_sen IS NULL OR principal_sen > 0),
        term_months      INTEGER CHECK (term_months IS NULL OR term_months BETWEEN 1 AND 600),
        payment_sen      INTEGER CHECK (payment_sen IS NULL OR payment_sen > 0),
        due_day          INTEGER CHECK (due_day IS NULL OR due_day BETWEEN 1 AND 31),
        category_id      INTEGER NOT NULL REFERENCES categories (id),
        wallet_id        INTEGER NOT NULL REFERENCES wallets (id),
        card_wallet_id   INTEGER UNIQUE REFERENCES wallets (id),
        credit_limit_sen INTEGER CHECK (credit_limit_sen IS NULL OR credit_limit_sen > 0),
        creditor         TEXT    CHECK (creditor IS NULL OR length(creditor) BETWEEN 1 AND 60),
        type_label       TEXT    CHECK (type_label IS NULL OR length(type_label) BETWEEN 1 AND 30),
        note             TEXT    CHECK (note IS NULL OR length(note) <= 500),
        frequency        TEXT    NOT NULL DEFAULT 'monthly' CHECK (frequency IN ('weekly', 'monthly', 'yearly')),
        interval_count   INTEGER NOT NULL DEFAULT 1 CHECK (interval_count BETWEEN 1 AND 12),
        first_due        INTEGER CHECK (first_due IS NULL OR first_due BETWEEN 19000101 AND 29991231),
        extra_allowed    INTEGER NOT NULL DEFAULT 1 CHECK (extra_allowed IN (0, 1)),
        priority         INTEGER CHECK (priority IS NULL OR priority >= 0),
        is_archived      INTEGER NOT NULL DEFAULT 0 CHECK (is_archived IN (0, 1)),
        created_at       INTEGER NOT NULL,
        updated_at       INTEGER NOT NULL,
        CHECK ((card_wallet_id IS NULL) = (balance_sen IS NOT NULL)),
        CHECK ((balance_sen IS NULL) = (original_sen IS NULL))
      )''');
    const columns =
        'id, direction, kind, name, plan, balance_sen, original_sen, balance_at, balance_after_id, '
        'rate_bp, principal_sen, term_months, payment_sen, due_day, category_id, wallet_id, '
        'card_wallet_id, credit_limit_sen, created_at, updated_at';
    await txn.execute('INSERT INTO debts_v8 ($columns) SELECT $columns FROM debts');
    // Keep the id counter, so ids of deleted debts are never handed out again.
    final seq = await txn.rawQuery("SELECT seq FROM sqlite_sequence WHERE name = 'debts'");
    await txn.execute('DROP TABLE debts');
    await txn.execute('ALTER TABLE debts_v8 RENAME TO debts');
    if (seq.isNotEmpty) {
      final old = seq.first['seq']! as int;
      await txn.rawUpdate("UPDATE sqlite_sequence SET seq = MAX(seq, ?) WHERE name = 'debts'", [old]);
      await txn.rawInsert(
        "INSERT INTO sqlite_sequence (name, seq) SELECT 'debts', ? "
        "WHERE NOT EXISTS (SELECT 1 FROM sqlite_sequence WHERE name = 'debts')",
        [old],
      );
    }
    await txn.execute(
      'UPDATE transactions SET debt_id = (SELECT l.debt_id FROM v8_tx_links l WHERE l.id = transactions.id) '
      'WHERE id IN (SELECT id FROM v8_tx_links)',
    );
    await txn.execute(
      'UPDATE bills SET debt_id = (SELECT l.debt_id FROM v8_bill_links l WHERE l.id = bills.id) '
      'WHERE id IN (SELECT id FROM v8_bill_links)',
    );
    await txn.execute('DROP TABLE v8_tx_links');
    await txn.execute('DROP TABLE v8_bill_links');
    if ((await txn.rawQuery('PRAGMA foreign_key_check')).isNotEmpty) {
      throw StateError('v8: foreign keys broken after rebuilding debts');
    }
  }

  /// Phase 12: universal savings account kinds (retirement, investment, fixed deposit, education)
  /// next to the Malaysian schemes, and region settings for existing installs.
  ///
  /// `savings_accounts` is rebuilt for its CHECK; `savings_balances` (which cascades from it) is
  /// copied aside and rebuilt too, so no balance is lost. Existing installs that use ringgit get
  /// country Malaysia, so their ASB / Tabung Haji / EPF options stay; anyone who already has a
  /// Hajj goal keeps that goal type offered (Islamic options on). Nothing else changes.
  static Future<void> _v9(Transaction txn) async {
    Future<int?> seq(String table) async {
      final r = await txn.rawQuery('SELECT seq FROM sqlite_sequence WHERE name = ?', [table]);
      return r.isEmpty ? null : r.first['seq']! as int;
    }

    Future<void> restoreSeq(String table, int? value) async {
      if (value == null) return;
      await txn.rawUpdate('UPDATE sqlite_sequence SET seq = MAX(seq, ?) WHERE name = ?', [value, table]);
      await txn.rawInsert(
        'INSERT INTO sqlite_sequence (name, seq) SELECT ?, ? '
        'WHERE NOT EXISTS (SELECT 1 FROM sqlite_sequence WHERE name = ?)',
        [table, value, table],
      );
    }

    final accountSeq = await seq('savings_accounts');
    final balanceSeq = await seq('savings_balances');
    await txn.execute('CREATE TEMP TABLE v9_balances AS SELECT * FROM savings_balances');
    await txn.execute('''
      CREATE TABLE savings_accounts_v9 (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        kind       TEXT    NOT NULL CHECK (kind IN ('asb', 'tabung_haji', 'epf', 'sspn', 'prs', 'retirement',
                                                    'investment', 'fixed_deposit', 'education', 'other')),
        name       TEXT    CHECK (name IS NULL OR length(trim(name)) BETWEEN 1 AND 40),
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        CHECK (kind <> 'other' OR name IS NOT NULL)
      )''');
    await txn.execute(
      'INSERT INTO savings_accounts_v9 (id, kind, name, created_at, updated_at) '
      'SELECT id, kind, name, created_at, updated_at FROM savings_accounts',
    );
    await txn.execute('DROP TABLE savings_balances');
    await txn.execute('DROP TABLE savings_accounts');
    await txn.execute('ALTER TABLE savings_accounts_v9 RENAME TO savings_accounts');
    await txn.execute('''
      CREATE TABLE savings_balances (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        account_id  INTEGER NOT NULL REFERENCES savings_accounts (id) ON DELETE CASCADE,
        balance_sen INTEGER NOT NULL CHECK (balance_sen >= 0),
        recorded_on INTEGER NOT NULL CHECK (recorded_on BETWEEN 19000101 AND 99991231),
        created_at  INTEGER NOT NULL,
        UNIQUE (account_id, recorded_on)
      )''');
    await txn.execute(
      'INSERT INTO savings_balances (id, account_id, balance_sen, recorded_on, created_at) '
      'SELECT id, account_id, balance_sen, recorded_on, created_at FROM v9_balances',
    );
    await txn.execute('DROP TABLE v9_balances');
    await restoreSeq('savings_accounts', accountSeq);
    await restoreSeq('savings_balances', balanceSeq);

    Future<String?> setting(String key) async {
      final r = await txn.query('settings', where: 'key = ?', whereArgs: [key]);
      return r.isEmpty ? null : r.first['value'] as String?;
    }

    if (await setting('country') == null &&
        await setting('onboarding_complete') == 'true' &&
        (await setting('currency') ?? 'MYR') == 'MYR') {
      await txn.insert('settings', {'key': 'country', 'value': 'MY'});
    }
    final hajj = await txn.rawQuery("SELECT 1 FROM goals WHERE kind = 'hajj' LIMIT 1");
    if (hajj.isNotEmpty && await setting('islamic_options') == null) {
      await txn.insert('settings', {'key': 'islamic_options', 'value': 'true'});
    }
    if ((await txn.rawQuery('PRAGMA foreign_key_check')).isNotEmpty) {
      throw StateError('v9: foreign keys broken after rebuilding savings accounts');
    }
  }

  /// Phase 15: assets and liabilities the user values by hand (property, vehicles, investments,
  /// gold, other loans), each with a value history, for net worth. Values are typed in; nothing
  /// is fetched. Adds tables only; no existing data changes.
  static Future<void> _v10(Transaction txn) async {
    await txn.execute('''
      CREATE TABLE assets (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        kind        TEXT    NOT NULL CHECK (kind IN ('property', 'vehicle', 'investment', 'gold', 'business',
                                                     'valuables', 'other_asset', 'loan', 'other_liability')),
        name        TEXT    NOT NULL CHECK (length(trim(name)) BETWEEN 1 AND 40),
        note        TEXT    CHECK (note IS NULL OR length(note) <= 200),
        is_archived INTEGER NOT NULL DEFAULT 0 CHECK (is_archived IN (0, 1)),
        created_at  INTEGER NOT NULL,
        updated_at  INTEGER NOT NULL
      )''');
    await txn.execute('''
      CREATE TABLE asset_values (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        asset_id    INTEGER NOT NULL REFERENCES assets (id) ON DELETE CASCADE,
        value_sen   INTEGER NOT NULL CHECK (value_sen >= 0),
        recorded_on INTEGER NOT NULL CHECK (recorded_on BETWEEN 19000101 AND 99991231),
        created_at  INTEGER NOT NULL,
        UNIQUE (asset_id, recorded_on)
      )''');
    await txn.execute('CREATE INDEX idx_asset_values_asset ON asset_values (asset_id, recorded_on)');
  }

  /// Phase 16: the optional Islamic finance module.
  ///
  /// - `debts.is_islamic`: Islamic financing, shown with profit-rate wording. Labels only; the
  ///   maths is the same.
  /// - A built-in expense category `zakat` for zakat payments. The app hides it from category
  ///   lists unless Islamic finance is turned on in Settings.
  static Future<void> _v11(Transaction txn) async {
    await txn.execute(
      'ALTER TABLE debts ADD COLUMN is_islamic INTEGER NOT NULL DEFAULT 0 CHECK (is_islamic IN (0, 1))',
    );
    final rows = await txn.rawQuery('SELECT COALESCE(MAX(sort_order), -1) + 1 AS next FROM categories');
    await txn.insert('categories', {
      'type': 'expense',
      'system_key': 'zakat',
      'icon': 'charity',
      'color': 0xFF0D9488,
      'sort_order': rows.first['next']! as int,
    });
  }
}

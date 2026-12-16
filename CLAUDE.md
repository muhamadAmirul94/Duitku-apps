# CLAUDE.md

Guidance for AI assistants (and humans) working on **MyBudgetly**, a premium, offline-first
personal finance app for Android (iOS later) by **Owns Creative Studio**.
The app was called **DuitKu** until Phase 10; that code name survives only in the repository name
and the backup file signature (`DUITKUBK`).

## Working agreement

- Work **one roadmap phase at a time** (see `ROADMAP.md`). Do not start the next phase until the
  owner approves the current one. Track work in `TASKS.md` and record changes in `CHANGELOG.md`.
- **No fake functionality.** Every button must do something real or not be shown. No placeholder
  data, no mock balances, no "coming soon" features dressed up as working ones.
- **Never expose financial data or credentials.** Do not add logging of amounts, notes or names;
  do not add analytics, crash reporters or network calls without an approved phase that covers
  them. Never commit keystores, `key.properties`, `.env` files or API keys.
- Keep the app working offline. Since Phase 10 the app has INTERNET, used **only** by Google AdMob
  (free users) and Google Play Billing; MyBudgetly's own code makes no network calls and financial
  data, receipts and notes never leave the device. Any other network use needs an approved phase
  and an update to `docs/SECURITY.md`, `docs/PRIVACY_POLICY.md` and the Data safety answers in
  `docs/PLAY_STORE.md`. Phase 4 added local notifications; Phase 9 USE_BIOMETRIC /
  USE_FINGERPRINT; Phase 10 INTERNET, ACCESS_NETWORK_STATE, AD_ID, ad services and BILLING. Check
  every new plugin's merged permissions with `aapt2 dump permissions`.
- Never commit `android/admob.properties` (AdMob IDs) or `android/key.properties`.

## Commands

```bash
flutter pub get                 # also regenerates lib/l10n/generated
flutter gen-l10n                # regenerate translations after editing ARB files
flutter analyze                 # must report "No issues found!"
flutter test                    # unit + widget tests (SQLite via sqflite_common_ffi)
dart format -l 110 lib test     # formatting (line length 110)
flutter run                     # on a connected device or emulator
flutter build apk --release     # release APK
flutter build appbundle         # Play Store bundle (needs android/key.properties; see docs/PLAY_STORE.md)
python3 tool/generate_icons.py  # icons and store graphics from assets/branding/logo_source.png (Pillow, numpy)
```

## Architecture

Feature-first, layered inside each feature:

```
lib/
  main.dart                 opens SQLite, overrides databaseProvider, runs the app
  app/                      MyBudgetlyApp (MaterialApp.router), GoRouter config, route paths
  core/
    database/               AppDatabase (open), Migrations (versioned schema), providers
    money/money.dart        parse/format integer sen (never doubles)
    theme/                  AppColors (navy + emerald), AppTheme (light/dark), FinancePalette
    utils/date_utils.dart   MonthKey, month/day ranges (local time)
    widgets/                shared widgets (BrandMark, EmptyState, ErrorState, feedback)
  features/<feature>/
    domain/                 immutable models, no Flutter/DB dependencies where possible
    data/                   repositories: all SQL lives here
    application/            Riverpod providers / notifiers
    presentation/           screens and widgets
  l10n/                     app_en.arb (template), app_ms.arb, generated/ (do not edit)
```

Features: `splash`, `onboarding`, `profile`, `shell` (bottom navigation), `dashboard`,
`transactions`, `categories`, `budgets`, `wallets` (wallets and transfers), `bills` (bills,
recurring income, reminders), `debts` (debts, loans, payoff planner), `savings` (goals, ASB / Tabung
Haji / EPF tracking), `reports` (reports, category drill-down, search, CSV/PDF export), `receipts`
(receipt photos, on-device OCR, storage), `security` (app lock, PIN, biometrics, window flags),
`backup` (encrypted backup file and restore), `premium` (lifetime purchase, free-tier limits),
`ads` (AdMob consent, banners, rewarded ads), `settings`. The `Category` model lives in
`transactions/domain`; category management (repository, providers, screens) lives in `categories`.

### State management (Riverpod 3)

- `databaseProvider` is overridden in `main()` and in tests. Repositories are plain `Provider`s.
- Settings and profile are `AsyncNotifier`s (`settingsControllerProvider`,
  `profileControllerProvider`).
- Financial reads are `FutureProvider.autoDispose` and **watch `dataRevisionProvider`**. Every
  write goes through an actions/service class that calls `dataRevisionProvider.notifier.bump()`,
  so all screens refresh. Follow this pattern for new data types.
- Time-dependent providers read `clockProvider` so tests can pin "now".

### Navigation

`go_router` with a `StatefulShellRoute.indexedStack` for the five tabs (Home, Transactions
(labelled "History" in English so five labels fit), Budget, Reports, Settings). Full-screen routes (transaction, budget and category forms, categories list,
profile edit) use the root navigator. "By id" providers used to load a form are deliberately not
refreshed on writes, so deleting an item does not flash an error while the form closes. The splash
screen decides between onboarding, profile setup and home.

## Conventions

- **Money is integer sen.** `amount_sen INTEGER` in SQLite, `int` in Dart. Parse with
  `Money.parseToSen`, display with `Money.format`. Never store or sum money as `double`. Charts may
  convert to `double` for geometry only, never for labels or totals.
- **Currency:** one app currency (`core/money/currency.dart`, 24 choices) held in the static
  `Money.currency`, set by `SettingsController` when settings load or change; changing it bumps
  `dataRevisionProvider` so every screen redraws. "Sen" always means 1/100 of the major unit.
  Currencies with `decimals: 0` (IDR, VND, JPY, KRW) only accept whole amounts (stored as multiples
  of 100) and round computed values for display; use `Money.roundUpToUnit` for amounts the user
  must pay or save. Never hard-code "RM" in text; use `Money.symbol`. Changing the currency never
  converts stored amounts. Tests that change it must reset `Money.currency = Currency.myr`.
- **Amounts are positive;** direction comes from `type` (`income` / `expense`).
- **Dates** are stored as `INTEGER` milliseconds since epoch, created from local `DateTime`s. Group
  by calendar day in Dart, not SQLite (SQLite does not know the device timezone).
- **Material import:** Flutter 3.50 moved Material out of the SDK. Import
  `package:material_ui/material_ui.dart`, **not** `package:flutter/material.dart`. Localization
  delegates come from `GlobalMaterialLocalizations.delegates` in `material_ui`.
- **All user-facing text** goes in `lib/l10n/app_en.arb` and `lib/l10n/app_ms.arb` (both, always).
  Malay is the default for non-English devices.
- Built-in categories are identified by `system_key` and translated in
  `category_visuals.dart`. Icons are stored by key, never as code points.
- Colours come from `Theme.of(context).colorScheme` or `context.finance` (`FinancePalette`), not
  hard-coded per widget, except brand surfaces (splash, balance card).
- Snackbars: use `ScaffoldMessenger.of(context).showMessage(...)` so messages replace each other.
- **Categories:** built-in categories can be renamed (the `name` column overrides the translation;
  `NULL` restores it), restyled, reordered and archived, but never deleted. Custom categories can be
  deleted only when no transaction uses them. Icon keys in `categoryIcons` are stored in the
  database: add new keys, never rename or remove one.
- **Budgets:** `category_id NULL` is the overall budget. A budget's amount applies to every month
  from `start_month` (`year * 100 + month`). Status maths (levels, carry-over, daily allowance) is
  pure Dart in `budgets/domain/budget.dart` and uses integer sen only; the 80% check is
  `spent * 100 >= limit * 80`, never a division.
- **Wallets:** every transaction has a `wallet_id`. Balance = `opening_balance_sen` + income −
  expenses + transfers in − transfers out, computed in SQLite (`WalletRepository`). The total
  balance includes archived wallets. Opening balances may be negative (money owed). The built-in
  Cash wallet (`system_key = 'cash'`, id 1 in a fresh database, `kCashWalletId` in tests) can be
  renamed and archived but not deleted; the last active wallet cannot be archived or deleted.
- **Bills:** due dates are calendar days stored as `yyyymmdd` (`AppDates.dateKey`). A bill's next
  due date is `Recurrence.occurrence(start_date, frequency, interval, next_index)`, computed in Dart.
  Paying records a normal transaction with `bill_id` and increments `next_index` in one DB
  transaction; nothing is ever paid automatically. Payments count everywhere a transaction does.
- **Reminders:** `ReminderPlanner` (pure Dart) decides what to schedule; `reminderSyncProvider`
  replaces all scheduled notifications after every data change, on settings changes and on app
  resume. Tests override `reminderSchedulerProvider` (`pumpApp` uses `FakeReminderScheduler`).
  Notification text must never include amounts.
- **Debts:** `direction` is borrowed or lent; repayments are transactions with `debt_id` of the
  repayment type (expense when borrowed, income when lent) in the built-in `debt_out` / `debt_in`
  categories. Outstanding = `balance_sen` − repayments with `id > balance_after_id` ("Update
  balance" moves that mark). A credit card with `card_wallet_id` owes −(card wallet balance) and is
  paid by transfer. Flat-rate and payoff maths are pure Dart in integer sen (`debts/domain/
  payoff.dart`); rates are basis points. Interest is never added to a stored balance. A debt's
  monthly reminder is a bill with `debt_id`; paying either records the repayment.
- **Savings:** a goal's saved amount is the sum of `goal_entries` (signed). An entry with
  `transfer_id` takes its amount and date from that transfer (edits follow; deleting the transfer
  deletes the entry); deleting an entry deletes its transfer; deleting a goal keeps transfers.
  Withdrawals never exceed what is saved. Goal maths (months left, monthly need from the balance at
  the start of the month) is pure Dart in `savings/domain/goal.dart`. ASB / Tabung Haji / EPF are
  `savings_accounts` with typed-in `savings_balances` (one per day); they are never wallets and
  never part of any balance or total.
- **Reports:** `TransactionRepository.search(TransactionQuery)` returns the transactions; all
  report maths (totals, buckets, cash flow, categories, previous period) is pure Dart in
  `reports/domain/report.dart`. Built-in category and wallet names are translated, so search
  matches names in Dart and passes ids to the query. The Reports selection
  (`reportSelectionProvider`) is app-lifetime state.
- **Export:** CSV and PDF are built in `reports/application/`; files reach the user only through
  `exportDeliveryProvider` (share sheet or system save dialog; tests use `FakeExportDelivery`). No
  storage permission. PDFs print amounts without symbols ("Amounts in MYR") so the bundled font
  covers every currency. CSV text that starts with `= + - @` is prefixed with `'`.
- **Receipts:** photo files live in `<app documents>/receipts` (`ReceiptFiles`, overridden by
  `receiptDirectoryProvider`), each encrypted by `ReceiptCipher` (AES-256-GCM, key `receipt_key_v1`
  in `SecureStore`). Never write or read an image file directly: use `ReceiptFiles.write/read`,
  show images with `ReceiptImage` (decrypts in memory) and give ML Kit only a
  `decryptToScratch` copy that is deleted in `finally`. Backups carry decrypted images; the `receipts` table holds `file_name` and `size_bytes` and cascades
  with its transaction. Files are written by `ReceiptActions.capture` before the transaction is
  saved; the form calls `ReceiptActions.change` after saving and `discard` when it closes. Unknown
  files are swept at start-up, so a file without a row is never kept. OCR goes through
  `ReceiptScanner` (ML Kit, Latin only; `proguard-rules.pro` covers the other scripts) and the pure
  Dart `ReceiptParser`; suggestions are applied only after the user confirms them. Tests override
  the picker and scanner (`pumpApp`: `FakeReceiptPicker`, `FakeReceiptScanner`, `receiptDir`).
  Never log OCR text.
- **Database encryption:** `main()` opens the database with `AppDatabase.openEncrypted()`
  (sqflite_sqlcipher). `EncryptedDatabase` keeps a random 256-bit key under `db_key_v1` in
  `SecureStore` (flutter_secure_storage with `resetOnError: false`, so a key is never silently
  wiped) and converts a plaintext database once with `sqlcipher_export`. A missing key for an
  encrypted file throws `DatabaseKeyUnavailable` and shows `DatabaseErrorApp`; never delete data
  without the user confirming. `databaseEncryptedProvider` is overridden in `main()` only (tests
  use plain SQLite, so the Encryption card is hidden).
- **App lock:** `appLockProvider` (`AppLockController`) holds the lock state; `AppLockGate` in
  `MaterialApp.builder` covers the app only while `locked`, and the splash awaits
  `appLockProvider.notifier.ready`. The PIN is stored only as a `PinHash` (PBKDF2-HMAC-SHA256) via
  `LockStore` in `SecureStore`, never in SQLite or settings. Anything that opens another app or a
  system screen (camera, picker, share sheet, save dialog, biometric prompt) must run inside
  `ref.read(awayGuardProvider).run(...)`, or the app locks behind the user. Biometrics use
  `local_auth`, which needs `MainActivity` to be a `FlutterFragmentActivity` and AppCompat themes.
  Screenshot blocking and the recents preview go through `WindowSecurity` (method channel
  `com.ownscreative.mybudgetly/window`). Hidden balances show `Money.hidden`. Tests: `pumpApp` uses
  `MemorySecureStore`, `FakeBiometricAuth`, `FakeWindowSecurity` and `kTestKdfIterations`.
- **Backup:** `BackupCodec` (`backup/domain`) is the file format: `DUITKUBK` (the old code name; never change it), version, PBKDF2
  iterations, salt, nonce, AES-256-GCM ciphertext and tag; the header is the associated data. The
  plaintext is gzip JSON of every table plus optional receipt files. `BackupRepository.replaceAll`
  validates a backup in a scratch database (known tables and columns, foreign keys, migrated to the
  current version) before replacing everything in one transaction. New tables are included
  automatically; a BLOB column must not be added without updating the codec. Files reach the user
  only through the system save dialog or share sheet (`BackupActions`; tests use
  `FakeBackupFilePicker`). No internet: Google Drive is reached through those Android screens.
  The threat model is in `docs/SECURITY.md`; update it when security behaviour changes.
- **Premium:** one lifetime non-consumable product, `kPremiumProductId` in `premium/domain`.
  `premiumProvider` (`PremiumController`) asks the store (`PremiumStore`; `PlayPremiumStore` uses
  `in_app_purchase`) and caches the answer under `premium_v1` in `SecureStore`; it removes Premium
  only when the store answers "not owned". Gate features with `isPremiumProvider`. Premium-only:
  receipt scanning beyond `kFreeScansPerMonth`, PDF export, the payoff planner, no ads. Everything
  else stays free; never lock a feature without the owner's approval. Free users see the feature
  with a `PremiumBadge` and an explanation, never a dead button. Free-tier counters
  (`usageProvider`) live in `SecureStore`, not the database. Prices are never hard-coded: show
  `StoreProduct.price` from the store.
- **Ads:** `adsProvider` starts AdMob from `HomeShell` for free users only: consent (UMP) first,
  then the SDK. `AdBanner` goes only at the end of read-only screens (Home, Reports), never where
  data is entered, and is labelled "Ad". Rewarded ads only when the user taps "Watch an ad"; the
  reward is given only for `RewardOutcome.earned`. Full-screen ads, the consent form and the
  purchase sheet run inside `AwayGuard`. Ad unit IDs come from `android/admob.properties` through
  manifest meta-data and the `com.ownscreative.mybudgetly/ads` channel. Tests: `pumpApp` uses
  `FakePremiumStore` (Premium by default) and `FakeAdsPlatform` (ads off by default); pass free
  ones to test the free tier.
- **Transfers** live in their own table and are never income, expenses or budget spending. Any new
  report or total must keep them out unless it is a per-wallet balance.

## Database migrations

`lib/core/database/migrations.dart` holds an ordered list of steps; the DB version is the list
length. **Never edit a shipped migration.** Add `_v2`, `_v3`, ... and append it. Each migration runs
inside a transaction. Add a test in `test/core/database_test.dart` for every new migration,
including upgrade from the previous version.

## Testing

- `test/helpers/test_app.dart`: `openTestDatabase()` (in-memory SQLite with the real migrations)
  and `pumpApp()` (full app at a 360x780 dp phone size).
- `test/flutter_test_config.dart` loads the real Plus Jakarta Sans font for every test, so text has
  phone-accurate widths. Do not remove it: the default test font is far wider and hides or
  invents layout problems.
- Migration upgrades are tested against a temporary file database opened with
  `AppDatabase.openAt(path, version: n)` and then reopened at the latest version.
- Every feature needs repository tests (SQL correctness, edge cases, month/day boundaries) and a
  widget test for its main user flow. Assert on the database, not just the UI.
- Widgets in a lazy `ListView` may be off-screen: scroll with `dragUntilVisible` or use
  `skipOffstage: false` for visibility-independent assertions.

## Android

- `compileSdk` is at least 37 and core library desugaring is on (required by
  flutter_local_notifications). The notification icon is `res/drawable/ic_stat_mybudgetly.xml`, kept
  from resource shrinking by `res/raw/keep.xml`.
- Package ID `com.ownscreative.mybudgetly` (final; it cannot change after the first Play upload).
  Label `MyBudgetly`. `minSdk` follows Flutter's default (24), `targetSdk` 36.
- `MainActivity` is a `FlutterFragmentActivity` (local_auth) and every `styles.xml` uses
  `Theme.AppCompat.DayNight.NoActionBar`; `androidx.appcompat` is a direct dependency.
- `allowBackup="false"` plus `data_extraction_rules.xml` keep financial data out of Android cloud
  backup and device transfer.
- Release builds are shrunk by R8 (full mode). Old libraries' keep rules may not keep
  constructors (WorkManager 2.7 / Room 2.2.5 from AdMob crashed every release build at start-up);
  `proguard-rules.pro` adds them. Tests do not cover R8: after adding or upgrading a plugin, start a
  release APK on a phone or emulator before handing it over.
- Release signing reads `android/key.properties` (gitignored). Without it, release builds are
  debug-signed and cannot be uploaded to Play.

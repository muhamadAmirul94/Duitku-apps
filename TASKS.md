# Tasks

Status: `[x]` done · `[ ]` to do · `[~]` blocked / needs owner

## Phase 1 — Foundation (approved 2026-12-16)

### Environment
- [x] Flutter 3.50.3 (Dart 3.14.3), Android SDK 36, JDK 21 set up in the cloud build environment
- [x] `flutter doctor`: Android toolchain OK, all licences accepted
- [~] **Owner:** set up Windows 11 machine (Git, Flutter, Android Studio, SDK, emulator) — steps in README
- [~] **Owner:** run on an Android emulator or phone and confirm Phase 1 (cloud container has no
  emulator: no KVM/GPU). Checklist below.

### Project & architecture
- [x] Flutter project `duitku`, package `com.ownscreative.duitku`, label "DuitKu" (renamed to
  MyBudgetly, `com.ownscreative.mybudgetly`, in Phase 10)
- [x] Feature-first structure, Riverpod 3, go_router, material_ui (Flutter 3.50 Material package)
- [x] SQLite foundation, versioned migrations, schema v1, seeded categories
- [x] Money as integer sen (`Money` helper) with tests
- [x] Bahasa Melayu + English (ARB, gen-l10n), device-based default
- [x] Strict analyzer settings, `flutter analyze` clean

### UI/UX
- [x] Navy + emerald design system, light and dark themes, Plus Jakarta Sans bundled
- [x] Bottom navigation (Home, Transactions, Settings)
- [x] Animations: splash, onboarding, staggered dashboard entrance, balance count-up, charts
- [x] Interactive charts: 7-day spending bars (tap for tooltip), category donut (tap to highlight)
- [x] Launcher icon (adaptive + themed), Android 12+ splash, Play Store 512 px icon

### Features
- [x] Splash screen (loads data, then routes)
- [x] Onboarding (3 pages, skip, language switch)
- [x] Profile setup and edit
- [x] Home dashboard
- [x] Record income and expense; edit; delete
- [x] Transactions list by month
- [x] Settings: theme, language, currency info, privacy note, delete all data, about

### Quality
- [x] 28 automated tests passing
- [x] Release APK builds; release manifest verified (no INTERNET permission, backup disabled)
- [x] Visual review via rendered screenshots (light, dark, BM) — fixed splash layout, BM label
  wrapping, FAB covering chart, Settings row overflow, stale snackbars

### Owner device checklist (Phase 1 sign-off)
- [ ] App installs and the launcher shows the MyBudgetly icon and name
- [ ] Splash → onboarding → profile → dashboard on first launch
- [ ] Add income and expense; dashboard and charts update; tap bars and donut slices
- [ ] Edit and delete a transaction
- [ ] Switch theme and language; restart the app and confirm they persist
- [ ] Delete all data returns to onboarding
- [ ] Data persists after closing and reopening the app

## Phase 2 — Budgeting & custom categories (approved 2026-12-16, 0.2.0)

### Data
- [x] Schema v2: `budgets` table (overall + one per category, cascade on category delete)
- [x] Migration upgrade test v1 → v2 on a real file database
- [x] Category repository: create, rename/restyle, reset name, reorder, archive/restore, delete unused
- [x] Budget repository: CRUD, duplicate and income-category guards, monthly statuses
- [x] Budget maths in pure Dart: levels (80% / over), carry-over, daily allowance — integer sen only
- [x] "Delete all data" clears budgets and custom categories, restores built-in categories

### UI
- [x] Budget tab (4th bottom-nav tab) with month navigation, overall ring card, category list
- [x] Budget form: target, monthly limit, carry-over; edit and delete
- [x] Dashboard "Budget this month" card / set-a-budget prompt
- [x] Alert snackbar when an expense takes a budget to 80% or over
- [x] Settings → Categories: reorder by drag handle, archived section with restore
- [x] Category form: name, 16 colours, 38 icons, archive / delete menu, use default name
- [x] Archived category stays selectable on its existing transactions
- [x] Visual review (light, dark, BM): fixed truncated budget rows and BM category names,
  replaced spinner-like tab icon, scroll to errors in the budget form

### Quality
- [x] 61 automated tests passing (33 new), analyzer clean
- [x] Tests now render with the real font for accurate layouts
- [x] Release APK builds, still no INTERNET permission

### Owner device checklist (Phase 2 sign-off)
- [ ] Create an overall budget and two category budgets; Budget tab and dashboard show them
- [ ] Add expenses until a category passes 80% and then 100%; alerts and colours change
- [ ] Turn carry-over on, check the "carried over" line next month (or after changing the date)
- [ ] Edit and delete a budget
- [ ] Create a custom category, use it on a transaction, rename/recolour it
- [ ] Reorder categories by dragging; the transaction form follows the new order
- [ ] Archive a category: it disappears from the form; restore it
- [ ] Try to delete a custom category that has transactions: you are told to archive it
- [ ] Switch to Bahasa Melayu and dark mode and look over the Budget tab
- [ ] Upgrade test: install over the Phase 1 build and confirm existing transactions remain

## Phase 3 — Wallets & accounts (approved 2026-12-16, 0.3.0)

### Data
- [x] Schema v3: `wallets` and `transfers` tables; `transactions.wallet_id` (NOT NULL, foreign key)
- [x] Existing transactions move to a built-in Cash wallet (opening balance 0, so balances are unchanged)
- [x] Migration upgrade test v2 → v3 on a real file database (ids, notes, dates, budgets, indexes kept)
- [x] Wallet repository: create, rename/reset name, reorder, archive/restore, delete unused,
  balances computed in SQLite on integer sen
- [x] Transfer repository: create, edit, delete, month list with wallet filter; same-wallet and
  unknown-wallet guards
- [x] Transfers excluded from income/expense totals, category totals and budget spending (tested)
- [x] The last active wallet cannot be archived or deleted; the Cash wallet can be archived, not deleted
- [x] "Delete all data" clears transfers and custom wallets, restores the Cash wallet

### UI
- [x] Settings → Wallets and dashboard "Wallets" strip with balances
- [x] Wallets screen: total, per-wallet balance, drag to reorder, archived section with restore
- [x] Wallet form: name, type (cash, bank, e-wallet, credit card, other), starting balance,
  "money owed" switch (on by default for credit cards), colour
- [x] Transfer form (dashboard quick action and Wallets screen): amount, from, to, date, note
- [x] Transaction form: wallet picker (archived wallet stays selectable on its own transaction)
- [x] Transactions tab: wallet filter chips; transfers listed with signed amounts per wallet
- [x] Visual review (light, dark, BM): equal-height quick actions, wallet strip hints at scrolling,
  no duplicate "Cash / Cash" labels

### Quality
- [x] 86 automated tests passing (25 new), analyzer clean
- [x] Release APK builds, still no INTERNET permission

### Owner device checklist (Phase 3 sign-off)
- [ ] Upgrade: install over the Phase 2 build; existing transactions appear under Cash and the total
  balance is unchanged
- [ ] Add a bank account, an e-wallet and a credit card with starting balances
- [ ] Record an expense from the e-wallet; its balance drops and the dashboard total matches
- [ ] Transfer from the bank to Cash; both balances change, income/expense and budgets do not
- [ ] Filter the Transactions tab by each wallet; edit and delete a transfer
- [ ] Reorder wallets; archive one and restore it; try to archive the last active wallet
- [ ] Switch to Bahasa Melayu and dark mode and look over the wallet screens

## Phase 4 — Bills & recurring payments (approved 2026-12-16, 0.4.0)

### Data
- [x] Schema v4: `bills` table (weekly / monthly / yearly, every 1–12, yyyymmdd start date, reminder
  days, paused flag) and `transactions.bill_id` (cleared when a bill is deleted)
- [x] Migration upgrade test v3 → v4 on a real file database
- [x] Due dates in pure Dart: monthly bills keep their day and clamp short months (31 Jan → 28 Feb
  → 31 Mar), 29 Feb yearly bills, weekly across year ends
- [x] Bill repository: create, edit (schedule restarts only when the date, frequency or interval
  changes), pause/resume, delete (payments kept), pay (transaction + advance, atomic), skip
- [x] Payments are ordinary transactions: they count in wallet balances, totals and budgets
- [x] Categories and wallets used by a bill cannot be deleted
- [x] "Delete all data" removes bills; their reminders are cancelled

### Reminders
- [x] Local notifications via flutter_local_notifications: 9:00 on the chosen day (on the day,
  1, 3 or 7 days before), inexact alarms (no exact-alarm permission), survive reboot
- [x] Planned in pure Dart (`ReminderPlanner`), re-planned after every change and when the app
  returns to the foreground; missed reminder days fall back to the next 9:00 before the due date
- [x] Notification text in BM/EN without amounts; hidden on the lock screen
- [x] Permission asked on Android 13+ when a reminder is first needed; Settings switch to turn
  reminders off (cancels them)

### UI
- [x] Bills & recurring screen (Settings, dashboard): still to pay this month, overdue & due soon
  with Pay / Receive buttons, later, paused
- [x] Bill form: bill or income, name, usual amount, repeats + every N, first/next due date,
  reminder, category, wallet, active switch, payment history, pause/delete menu
- [x] Pay sheet: amount (editable), wallet, date, mark as paid / received, skip this time
- [x] Dashboard "Upcoming bills" card, or a "Track your bills" prompt
- [x] Visual review (light, dark, BM): fixed truncated BM due labels and helper text, income
  shown in green rather than amber

### Quality
- [x] 116 automated tests passing (30 new), analyzer clean
- [x] Release APK builds; manifest adds only POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED and VIBRATE
  (no INTERNET)
- [~] Notifications cannot be checked in the cloud container (no emulator); owner checklist below

### Owner device checklist (Phase 4 sign-off)
- [ ] Upgrade over the Phase 3 build; transactions and wallets are unchanged
- [ ] Add TNB (monthly) with a reminder; Android asks for notification permission; allow it
- [ ] Add a bill due tomorrow with "1 day before": a notification arrives at 9:00 (or set the phone
  clock forward); the lock screen hides the bill name
- [ ] Pay a bill from the dashboard with a different amount; the transaction, wallet balance,
  budget and next due date update
- [ ] Add salary as recurring income and mark it received
- [ ] Skip an occurrence; pause and resume a bill; delete one and check its payments remain
- [ ] Turn Bill reminders off in Settings and on again
- [ ] Restart the phone: reminders still arrive
- [ ] Look over the Bills screens in Bahasa Melayu and dark mode

## Phase 5 — Debt management (approved 2026-12-16)

### Data
- [x] Schema v5: `debts` table (owed / lent, kind, plan, balance and when it was set, rate in basis
  points, flat-loan terms, monthly payment, due day, credit-card wallet link, credit limit),
  `transactions.debt_id`, `bills.debt_id`, built-in "Debts & loans" categories (expense and income)
- [x] Migration upgrade test v4 → v5 (new categories after custom ones), constraint tests
- [x] Flat-rate maths in integer sen (Malaysian hire purchase / personal loans): total interest,
  instalment rounded up, what is left after N instalments
- [x] Repository: create (optionally recording the money lent or borrowed in a wallet), edit,
  update balance (earlier repayments no longer count), delete (reminder removed, payments kept),
  pay (cannot exceed what is owed), settled debts stop their reminders
- [x] Credit card following a card wallet: owes the negative wallet balance, paid by transfer so
  card spending is not counted twice
- [x] Wallets and categories used by a debt cannot be deleted; "Delete all data" removes debts

### Planning
- [x] Payoff simulation (pure Dart, integer sen): monthly interest on balance-based debts, minimum
  payments, extra money and freed payments rolled over in snowball or avalanche order, 50-year cap
- [x] Per-debt payment plan and payoff date; planner with savings versus paying each debt alone;
  strategy and extra amount saved
- [x] "This month already paid" from a recorded repayment or a balance entered after the due day

### UI
- [x] Debts & loans screen (Settings, dashboard card): you owe / owed to you, debt-free date,
  monthly payments, sections for owing, owed to you and settled
- [x] Debt form: I owe / owed to me, type, instalments / balance / flexible with a live instalment
  preview, rate, term, instalments already paid, monthly payment, due day, credit limit, card
  wallet link, record the money now, wallet, repayment category
- [x] Debt detail: left to pay, progress, facts, payment plan (full list in a sheet), history,
  record payment, update balance, delete, "Remind me each month" (creates a linked bill)
- [x] Paying the debt moves its reminder bill on (once a month); paying the bill repays the debt
- [x] Payoff planner screen
- [x] Visual review (light, dark, BM): wrapped tile subtitles, shorter detail labels, form spacing

### Quality
- [x] 159 automated tests passing (43 new), analyzer clean
- [x] Release APK builds; no new permissions

### Owner device checklist (Phase 5 sign-off)
- [ ] Upgrade over the Phase 4 build; transactions, wallets and bills are unchanged
- [ ] Add your car loan (amount, flat rate, term, instalments already paid) and compare the
  instalment with your bank's
- [ ] Record a payment; check the wallet balance, the transaction and what is left
- [ ] Turn on "Remind me each month"; the bill appears in Bills & recurring and on the dashboard
- [ ] Add a credit card that follows your card wallet; spend on the card, then pay it
- [ ] Add money you lent to someone; record their repayment until it shows Settled
- [ ] Open the payoff planner, try Snowball and Avalanche with an extra amount, save
- [ ] Look over the debt screens in Bahasa Melayu and dark mode

## Phase 6 — Savings goals & currencies (approved 2026-12-16, 0.6.0)

### Currencies (owner request, 2026-12-16)
- [x] 24 currencies (`Currency`): MYR, SGD, BND, IDR, THB, PHP, VND, CNY, HKD, TWD, JPY, KRW, INR,
  PKR, BDT, SAR, AED, USD, EUR, GBP, AUD, NZD, CAD, CHF; names in BM and EN
- [x] Amounts stay integer hundredths for every currency; IDR, VND, JPY and KRW take and show whole
  amounts only and allow up to 11 digits; symbols like `$`, `€` sit next to the amount
- [x] Currency picker with search in Settings (warns that amounts are relabelled, not converted)
  and at first-run profile setup; every screen redraws on change
- [x] Flat-rate interest computed without 64-bit overflow for large amounts; instalments rounded up
  to whole units where there are no decimals
- [x] No exchange rates and no network access (decision recorded in ROADMAP)

### Savings goals
- [x] Schema v6: `goals` (kind, name, target, target date, wallet kept in, archived),
  `goal_entries` (signed amounts, optional link to the transfer that moved the money),
  `savings_accounts` and `savings_balances` (one balance per account per day)
- [x] Migration upgrade test v5 → v6, constraint and cascade tests
- [x] Goal maths (pure Dart): progress, months left, monthly saving needed (from the balance at the
  start of the month, rounded up), still to save this month, reached, overdue
- [x] Add money / take out (never more than saved), optionally moved between wallets as a transfer;
  an entry follows edits to its transfer and disappears with it; deleting an entry undoes its
  transfer; deleting a goal keeps its transfers
- [x] Mark as done / reopen, edit, delete
- [x] Savings screen (Settings → Savings, dashboard card): totals, open goals, long-term savings,
  completed goals; goal form with a live "save X a month" preview; goal detail with plan and history

### ASB, Tabung Haji, EPF (manual)
- [x] Track ASB, Tabung Haji, EPF/KWSP, SSPN, PRS or other savings by balance and date; change since
  the last balance and this year; history; never part of wallet balances or totals
- [x] "Delete all data" removes goals, entries, tracked savings and the currency setting

### Quality
- [x] 195 automated tests passing (36 new), analyzer clean
- [x] Visual review (light, dark, BM): goal buttons on one line, account dates beside balances,
  emergency fund colour no longer reads as an alert
- [x] Release APK builds; no new permissions

### Owner device checklist (Phase 6 sign-off)
- [ ] Upgrade over the Phase 5 build; everything is unchanged and the currency is still RM
- [ ] Create a goal (e.g. Hari Raya) with a target date; check the monthly amount
- [ ] Set "Kept in" to your savings account, add money from your main account, and check both
  wallet balances and the transfer in Transactions
- [ ] Take some out, delete an entry, mark a reached goal as done
- [ ] Add your ASB, Tabung Haji or EPF balance; update it later and see the change
- [ ] Settings → Currency: switch to another currency and back; nothing is converted
- [ ] Look over the savings screens in Bahasa Melayu and dark mode

## Phase 7 — Analytics & reports (approved, 0.7.0)

### Reports tab
- [x] Fifth tab "Reports" (the Transactions tab is labelled "History" in English so five labels fit
  a 360 dp phone)
- [x] Periods: this month, last month, last 3 and 6 months, this year, last year, or any custom
  range; the choice is kept while the app runs
- [x] Filters: wallet (archived wallets included) and type (all, income, expense)
- [x] Summary: net, income and spending, share of income kept, average spending a day (days so far
  in the current period), change against the previous period of the same length, largest expense
- [x] Income vs spending bar chart (by day up to 31 days, otherwise by month) and a cash-flow line
  of the running net; tap for exact amounts
- [x] Spending and income by category with shares; tap a category for its drill-down: total, share
  of the period, count and average, change on the previous period, chart and transactions
- [x] All maths in pure Dart and integer sen (`reports/domain/report.dart`); transfers never count

### Search
- [x] Search from History (and Reports): notes (case-insensitive, `%` and `_` literal), category
  and wallet names as shown in the app language, or an exact amount
- [x] Filters: income / expense, wallet, category (archived included) and dates; result count and
  totals; newest 300 shown with a note to narrow the search

### Export
- [x] CSV of the period's transactions: date, time, type, category, wallet, signed plain amount,
  currency code, note; UTF-8 with BOM, quoted text, formula-like text neutralised, headers in the
  app language
- [x] PDF report (A4, the app's own font): summary, categories, by day or month, every transaction;
  amounts without symbols and "Amounts in MYR" in the header so every currency prints
- [x] Share through the Android share sheet or save with the system "save as" dialog. No storage
  permission and no network; shared copies are kept in the app's private cache and replaced on the
  next export

### Quality
- [x] 214 automated tests passing (19 new: report maths, search SQL, CSV/PDF, five widget flows
  including Bahasa Melayu), analyzer clean
- [x] Visual review (light, dark, BM) and PDF review; fixed the wrapped tab label, chart axis
  labels and the export button text
- [x] Release APK builds; no new permissions

### Owner device checklist (Phase 7 sign-off)
- [ ] Upgrade over the Phase 6 build; everything is unchanged
- [ ] Open Reports: check this month's totals against your own records
- [ ] Try Last 6 months, This year and a custom range; filter by a wallet and by Expense
- [ ] Tap a category to see its transactions
- [ ] Search History for a note, a category name and an exact amount
- [ ] Export a PDF and share it (e.g. to WhatsApp or email); export a CSV and save it to Downloads,
  then open it in Excel or Google Sheets
- [ ] Look over Reports in Bahasa Melayu and dark mode

## Phase 8 — Receipt scanning (approved, 0.8.0)

### Photos
- [x] Attach up to 5 receipt photos to a transaction from the camera or the gallery (system
  picker; no storage permission). Photos are resized to at most 2000 px and saved as JPEG/PNG in
  the app's private `receipts` folder; nothing is added to the gallery
- [x] Thumbnails in the transaction form; tap to open a full-screen zoomable viewer; remove a
  photo (deleted from the phone when the transaction is saved)
- [x] A receipt icon on transactions that have photos
- [x] Deleting a transaction deletes its photos; leaving the form without saving discards new
  photos; files without a database row are swept at start-up; "Erase all data" removes them all

### Reading receipts (on the device)
- [x] "Scan receipt" in the amount row, or add a photo: Google ML Kit text recognition (Latin
  model bundled in the app, works offline) reads the text
- [x] Suggests the total (English and Malay keywords, never cash, change, tax or subtotal lines;
  0-decimal currencies supported), the date (day-first, ISO and month names in English and Malay;
  never in the future or more than 5 years old) and the shop name (company numbers and Sdn Bhd
  removed)
- [x] A sheet shows what was found; the user unticks anything wrong and taps "Use selected".
  The shop name is only offered for the note when the note is empty. Nothing is saved until the
  user saves the transaction
- [x] Parsing is pure Dart (`receipts/domain/receipt_parser.dart`) and tested without ML Kit

### Storage
- [x] Settings → Privacy → Receipt photos: total size, count and oldest receipt
- [x] Delete photos of transactions older than 3, 6, 12 or 24 months (transactions are kept), or
  delete all receipt photos

### Privacy and Android
- [x] ML Kit's INTERNET and ACCESS_NETWORK_STATE permissions are removed from the merged manifest
  (`tools:node="remove"`): the release APK still has no network permission (checked with aapt2)
- [x] R8 rules for ML Kit's unused Chinese, Devanagari, Japanese and Korean models
- [x] Database v7: `receipts` table (cascade-deleted with the transaction)

### Quality
- [x] 240 automated tests passing (26 new: parser, repository, migration, five widget flows),
  analyzer clean
- [x] Visual review (light, dark, BM); fixed the wrapped photo button labels and the viewer title
  colour
- [x] Release APK builds; arm64 APK grows from about 23 MB to 36 MB because of the bundled text
  model

### Owner device checklist (Phase 8 sign-off)
- [ ] Upgrade over the Phase 7 build; everything is unchanged
- [ ] New transaction → Scan receipt → Camera: photograph a real receipt; check the amount, date
  and shop it suggests, untick anything wrong and save
- [ ] Try a receipt from the gallery, and a photo that is not a receipt (nothing should be filled)
- [ ] Open the photo from the form and zoom; remove a photo and save
- [ ] Check that receipt photos do not appear in your phone's gallery
- [ ] Settings → Receipt photos: check the size; delete older photos
- [ ] Turn on airplane mode and scan again: it still works
- [ ] Look over the receipt screens in Bahasa Melayu and dark mode

## Phase 9 — Security & backup (approved, 0.9.0)

### App lock
- [x] Settings → Security → App lock: a 6-digit PIN (simple PINs such as 000000 or 123456 are
  refused), entered twice. Stored only as a PBKDF2-HMAC-SHA256 hash (120,000 iterations, random
  salt) in Android Keystore-protected storage
- [x] Unlock with the fingerprint or face (where the phone offers face unlock to apps) when it is
  turned on; turning it on needs a successful scan. The PIN always works
- [x] Auto-lock: immediately, after 30 seconds, 1 minute or 5 minutes in the background. Opening
  the camera, the share sheet, a save dialog or the fingerprint / face prompt does not lock
  the app
- [x] Wrong PINs: after 5 attempts a wait of 30 s, then 1, 2, 5 and 15 minutes. The count
  survives restarting the app
- [x] Forgot PIN: the only way back in is to erase all data (and restore a backup), explained
  before anything is deleted
- [x] Change PIN, turn the lock off (asks for the PIN)

### Privacy on screen
- [x] Hide balances: an eye button on the balance card, and a switch in Security. Hides the total,
  this month's income and expense and wallet balances
- [x] Block screenshots and screen recording (FLAG_SECURE). With the app lock on, the app is also
  hidden in recent apps on Android 13 and newer

### Encrypted database
- [x] The database is encrypted with SQLCipher (AES-256) using a random 256-bit key kept in
  Android Keystore-protected storage. Existing data is converted on the first start of 0.9.0;
  an interrupted conversion is recovered on the next start
- [x] If the key is lost (rare; e.g. some device security resets), a screen explains it and offers
  "Try again" or "Erase and start again"; nothing is wiped silently
- [x] Settings → Security shows whether the database is encrypted

### Backup and restore
- [x] Settings → Backup & restore: back up everything (optionally with receipt photos) to one
  `.mybudgetly` file protected by a password of at least 8 characters
- [x] AES-256-GCM with a key from the password (PBKDF2-HMAC-SHA256, 310,000 iterations, random
  salt); the file header is authenticated, so any change to the file is detected
- [x] Save the file with the system "save as" dialog, or share it (Google Drive, email, another
  phone). Google Drive is reached through these Android screens; MyBudgetly itself never connects to
  the internet. A direct Drive integration is a Phase 10 decision
- [x] Restore: pick the file, enter the password, see when it was made and what it holds, then
  confirm. Everything on the phone is replaced in one step; a wrong password, a damaged file or a
  file from a newer version changes nothing. Older backups are upgraded
- [x] Restored data is checked first (known tables and columns only, links between records)
- [x] "Last backup" date in Settings

### Security review
- [x] Threat model and review in [docs/SECURITY.md](docs/SECURITY.md), including what is not
  protected

### Quality
- [x] 281 automated tests passing (41 new: PIN rules and hashing, lockout, lock controller,
  encrypted database opening and conversion, backup format and tampering, restore validation and
  upgrade, lock / backup widget flows), analyzer clean
- [x] SQLCipher conversion SQL checked against the sqlcipher command-line tool
- [x] Visual review (light, dark, BM)
- [x] Release APK builds; arm64 APK grows from about 36 MB to 42 MB (SQLCipher and crypto
  libraries). New permissions: USE_BIOMETRIC and USE_FINGERPRINT. Still no INTERNET

### Owner device checklist (Phase 9 sign-off)
- [ ] Install over the Phase 8 build: all data is still there (it is now encrypted); Settings →
  Security says "Encrypted"
- [ ] Turn on the app lock with a PIN; turn on fingerprint or face; leave the app and come back after the
  auto-lock time: it asks for the fingerprint / face or PIN
- [ ] Enter a wrong PIN 5 times and check the wait
- [ ] Take a receipt photo and share an export while the lock is on "Immediately": the app does
  not lock behind you
- [ ] Hide balances with the eye button; turn on Block screenshots and try a screenshot
- [ ] Make a backup, save it to Google Drive (via the save dialog or Share); add a transaction;
  restore the backup and check the transaction is gone and everything else is back
- [ ] Try restoring with a wrong password
- [ ] Look over the security and backup screens in Bahasa Melayu and dark mode

## Phase 10 — Monetisation & Play Store release (approved 2026-12-16, 1.0.0)

### Rename
- [x] Public name **MyBudgetly**; package `com.ownscreative.mybudgetly` (Android and iOS); Dart
  package `mybudgetly`; brand mark "M" (replaced by the final MB logo before launch, see below); backup files
  `.mybudgetly` (backups made by DuitKu test builds still restore)

### Premium (lifetime, one-time purchase)
- [x] Settings → MyBudgetly Premium: "Pay once, use forever", what Premium adds, what stays free,
  the price from Google Play in the user's currency, buy and restore purchase
- [x] Google Play Billing (`in_app_purchase`), product `mybudgetly_premium_lifetime`; purchases
  acknowledged; pending payments unlock when Play confirms; refunds remove Premium; the answer is
  cached in secure storage so Premium works offline. No server (see `docs/SECURITY.md`)
- [x] Behind a `PremiumStore` interface, ready for an App Store version later
- [x] Premium features: no ads, unlimited receipt scans (free: 5 a month), PDF reports, payoff
  planner. Free users see a "Premium" label and an explanation, never a broken button

### Ads (free users)
- [x] Google AdMob: a labelled banner at the end of Home and Reports only; never on screens where
  data is entered; nothing for Premium users
- [x] Google's consent form (UMP) where the law requires it, and "Ad privacy choices" in Settings
- [x] Rewarded ads only when the user chooses: 3 more scans this month, or one PDF export. The
  reward is given only if the ad is watched to the end
- [x] Ad IDs come from `android/admob.properties` (gitignored). Without it, debug builds use
  Google's test ads and release builds show no ads
- [x] Full-screen ads, the consent form and the purchase sheet do not trigger the app lock

### Store and policy
- [x] `docs/PRIVACY_POLICY.md` (English and Malay summary, PDPA)
- [x] `docs/PLAY_STORE.md`: accounts, AdMob, upload key, App Bundle, listing text in English and
  Malay, Data safety and app content answers, product setup, license testing, internal → closed
  (12 testers, 14 days) → production
- [x] Feature graphic 1024x500 and store icon 512x512 in `assets/branding/`
- [x] `docs/SECURITY.md` updated for network access, ads and Premium

### Quality
- [x] 301 automated tests passing (20 new: scan allowance, usage store, Premium purchase / pending /
  refund / offline / restore, ads start and consent, five widget flows), analyzer clean
- [x] Visual and accessibility review in light, dark, Malay and 1.3x text size; fixed two
  overflows (PDF option label, planner button in Malay)
- [x] Release APK builds: arm64 about 45 MB (was 42 MB)

### Owner steps (need your accounts; see docs/PLAY_STORE.md)
- [ ] Check the name "MyBudgetly" (Play, App Store, MyIPO)
- [ ] Play developer account; AdMob account, ad units and GDPR message; `android/admob.properties`
- [ ] Upload key and `android/key.properties`; build the `.aab`
- [x] Privacy policy contact email filled in; hosted as part of the official website (see below)
- [ ] Create the app, listing, app content and Data safety in Play Console
- [ ] Payments profile; product `mybudgetly_premium_lifetime` at RM 29.90; license testers
- [ ] Internal test on your phone: consent form, ads (test device), buy, restore, scan limit,
  rewarded ad, PDF, app lock
- [ ] Closed test with 12 testers for 14 days; apply for production; staged rollout

### Owner device checklist (Phase 10 sign-off)
- [ ] Install the debug APK: Google test ads appear at the end of Home and Reports, labelled "Ad"
- [ ] Use 5 receipt scans; the 6th offers an ad or Premium; watch the test ad and check 3 scans
  are added
- [ ] Export a PDF as a free user through a test ad; CSV export needs nothing
- [ ] Open the payoff planner as a free user (locked) — Premium can only be bought once the
  product exists in Play Console
- [ ] Look over the Premium screens in Bahasa Melayu and dark mode

## Pre-launch (1.0.0, before production approval)

Owner's list from the Phase 10 approval. No new features; nothing is published automatically.

- [x] Final **MB logo**: launcher icons (legacy, adaptive, themed), Android 12+ and older launch
  screens, in-app logo (splash, lock screen, database error screen), Play icon 512 and feature
  graphic, all cut from `assets/branding/logo_source.png` by `tool/generate_icons.py`. The splash
  no longer repeats the name (the logo carries it)
- [x] **Currency and money audit**: no `double` in money maths (charts only); round trips for all
  24 currencies; balances, monthly and category totals and reports agree to the sen. Fixed: debt
  interest rates lost their decimals in IDR, VND, JPY and KRW (3.5% showed as 4% and an edit saved
  4%)
- [x] **Receipt photos encrypted** (AES-256-GCM, key in the Keystore-backed secure store); older
  plain photos are encrypted at the next start; backups unchanged
- [x] **app-ads.txt** template with hosting steps (PLAY_STORE.md step 3.8); now `website/app-ads.txt`
- [x] **Data safety** rows checked against Google's AdMob, UMP and ML Kit disclosure pages; crash
  logs and shared diagnostics added; privacy policy matches
- [x] Release App Bundle builds (`app-release.aab`, 95 MB for all CPU types). It is debug-signed
  here on purpose: the upload key must be made and kept on the owner's computer
- [x] 315 automated tests passing (14 new), analyzer clean
- [x] Fixed: every release build crashed at start-up (owner's phone video). Reproduced on an
  Android 14 emulator: R8 removed WorkManager's database constructor (AdMob pulls in WorkManager
  2.7.0 with Room 2.2.5). Keep rules added; the release APK now opens on the emulator

### Owner steps still open
- [ ] Name check, Play developer account, AdMob account (PLAY_STORE.md steps 1–3)
- [ ] Fill in your publisher ID in `website/app-ads.txt` and publish the website (`docs/WEBSITE.md`)
- [ ] Upload key, `android/key.properties`, `android/admob.properties`; build the signed `.aab`
  on your computer (steps 4–5)
- [ ] Physical-device test (checklists above) and Google Play Billing with license testers
- [ ] Production approval

### Owner device checklist (pre-launch)
- [ ] The launcher shows the MB logo on your home screen, in the app drawer and with themed icons
  (Android 13+: long-press home → Wallpaper & style → Themed icons)
- [ ] Splash and lock screen show the MB logo
- [ ] Take two receipt photos with the 1.0.0 build: thumbnails and full view work, scanning works
- [ ] Back up with receipts, restore on the same phone: photos still open

## Official website & AdMob production setup (1.0.0, before launch)

Owner's request after Phase 10. No app code changed; nothing is published automatically.

- [x] Static website in `website/`, generated by `tool/build_website.py` (no packages needed): Home,
  Features, Premium, Privacy Policy, Terms & Conditions, Contact & Support, in English (`/`) and
  Bahasa Melayu (`/ms/`), plus 404, robots.txt, sitemap.xml, web manifest and `.nojekyll`
- [x] Emerald / midnight navy / gold design with the MB logo and self-hosted Plus Jakarta Sans;
  light and dark modes (follows the system, with a toggle), smooth scrolling and subtle reveal
  animations (off with reduced motion); responsive from 360 px phones to desktops
- [x] Real app screenshots (sample data) in phone mockups; dark screenshots in dark mode
- [x] "Coming soon on Google Play" (not a link until the listing exists) and an App Store
  coming-later section; launch RM 29.90 / regular RM 49.90, purchases through Google Play only
- [x] Privacy Policy reviewed against the app and its SDKs: encrypted database and receipts,
  on-device ML Kit (diagnostics only), AdMob data, UMP consent (EEA/UK/Switzerland and US states),
  Play Billing, permissions from the merged manifest, deletion, backup and restore, the website
  itself. Terms cover the not-a-bank disclaimer, Lifetime Premium, ads and rewarded ads, refunds
  and user responsibilities
- [x] SEO and sharing: titles, descriptions, canonical and hreflang links, Open Graph / Twitter
  cards with the feature graphic, JSON-LD, sitemap; Content-Security-Policy with no third-party
  sources, no cookies, no analytics
- [x] Checked with a headless browser: every internal link and asset loads, no console or CSP
  errors, no horizontal overflow at 360, 768 and 1280 px on all 12 pages
- [x] AdMob consent flow reviewed (UMP before the SDK, `canRequestAds` gate, Premium skips ads,
  Ad privacy choices, offline safe): no change needed
- [x] `docs/WEBSITE.md`: GitHub Pages publishing, app-ads.txt, AdMob European and US state
  regulation messages, Play Console fields

### Owner steps
- [x] Public repository `ownscreative/ownscreative.github.io`; site live at
  https://ownscreative.github.io/ (privacy, terms, support, app-ads.txt)
- [x] Publisher ID `pub-4612375913568153` in `app-ads.txt` (live and in `website/app-ads.txt`)
- [x] AdMob European regulations and US state regulations messages published
- [x] Production App ID, banner and rewarded unit IDs received (Phase 11) and placed in
  `android/admob.properties` in the build environment (gitignored, never committed)
- [ ] Add the empty `.nojekyll` file to the public repository (the browser upload skipped it)
- [ ] Play Console: website, email, privacy policy URL, Data safety; after launch link the app in
  AdMob and check app-ads.txt shows "Verified"

### AdMob production configuration
- [x] Debug builds always use Google's test IDs, even when `android/admob.properties` exists (before,
  the file switched debug builds to real ads); release and profile builds use the production IDs
- [x] The build checks `admob.properties`: malformed IDs, unit IDs without the App ID, or IDs from
  different AdMob accounts fail the build; Google's test IDs in it only warn
- [x] Checked with sample IDs: the debug APK's manifest has only test IDs, the release APK's has
  the production ones; a malformed App ID stops the build
- [x] Real IDs in `android/admob.properties` (Phase 11); owner still builds the signed `.aab` on
  their computer with a copy of that file


## Launch polish — AdMob production & launch readiness (1.0.1)

Owner's launch-polish request (first called Phase 11). No new major features, no schema change, nothing published.

### AdMob production
- [x] Production App, Banner and Rewarded IDs in `android/admob.properties` (gitignored; checked
  with `git check-ignore`)
- [x] Debug builds: Google's test IDs only. `MYBUDGETLY_TEST_ADS=true` release builds: test IDs
  only (for phone testing). Normal release builds: production IDs. Each checked in the built APK's
  manifest with `aapt2 dump xmltree`
- [x] Tests: offline start shows no ads and no error, then ads start when back online; withdrawn
  consent stops banners and rewarded ads; a rewarded ad closed early gives nothing; Ad privacy
  choices appear in Settings only when required and never for Premium
- [x] Unchanged and still tested: banners on Home and Reports only, 3 scans or 1 PDF per rewarded
  ad, 5 free scans a month, no ads for Premium

### UI / UX and accessibility
- [x] Automated large-text test: 27 screens at 200% font size in English and Bahasa Melayu,
  scrolled to the end, with realistic data (`test/helpers/demo_data.dart`)
- [x] Fixed at large text: the Home "Total balance" header row and the wallet strip overflowed
- [x] Decorative animations (Home entrance, balance count-up, budget bars, onboarding logo) finish
  at once when Android's "Remove animations" is on
- [x] Quick entry: "Save & add another" keeps type, category, wallet and date for the next
  transaction; keyboard Done on amount and note
- [x] Empty states reviewed on every list and detail screen (already present; nothing added)

### Performance and security
- [x] Start-up no longer reads every receipt photo in full: only the 4-byte header is checked
- [x] Reminders are rescheduled only when a reminder changes, not on every data change
- [x] Encrypted database, receipt encryption, PIN, biometrics and backup tests all pass; database
  version 7 and backup format unchanged (1.0.0 backups restore)
- [x] Money and currency maths unchanged and covered (integer sen, 24 currencies)

### Release
- [x] Version 1.0.1+11
- [x] Docs: ROADMAP (Phase 11, Phases 12–21 and their rules), PLAY_STORE (test-ads APK, signed
  AAB checks, launch checklist), CHANGELOG, CLAUDE.md
- [x] Release APK with test ads for phone testing; production-ID build checked

### Owner device checklist (1.0.1) — needs a physical phone
- [ ] Install the test-ads APK over 1.0.0 (or restore a 1.0.0 backup): data, PIN and receipts kept
- [ ] Free user: banner labelled "Ad" at the end of Home and Reports only; "Watch an ad" gives
  3 scans / 1 PDF only after the ad finishes
- [ ] Consent: in an EEA/UK country (or with a VPN) the Google form appears once; Settings → Ad
  privacy choices reopens it
- [ ] Airplane mode: the whole app works, no ads, no errors
- [ ] Settings → Display size and text → largest font: screens readable, nothing cut off
- [ ] Developer options or Accessibility → Remove animations: Home appears without fading
- [ ] "Save & add another" on a new expense
- [ ] Fingerprint / face unlock, notifications for a bill, camera scan with OCR

### Needs Play Console (cannot be tested before upload)
- [ ] Premium purchase, pending payment, refund and restore with license testers
- [ ] Real (production) ads: only through the Play build with your phone registered as an AdMob
  test device
- [ ] Pre-launch report and Android vitals

## Phase 11 — Smart debt freedom planner (1.1.0)

### Data and maths
- [x] Migration v8: debts rebuilt with creditor, type label, note, frequency, interval, first due,
  extra allowed, priority and archived; ids, repayments and reminder bills keep their links
- [x] Due tracking (pure Dart): missed and next due dates from recorded payments
- [x] Manual priority strategy and per-debt exclusion from extra payments
- [x] Strategy comparison, interest saved, milestones (integer sen)
- [x] Recommendations: minimums first, shortfall warning, never pays automatically

### Screens
- [x] Debt form: creditor, original amount, frequency and first due date, extra payments, notes
- [x] Debt detail: state chip, next / missed payment, payments left, archive and restore
- [x] Debts dashboard: progress, commitments, overdue and upcoming with Record, archived
- [x] Debt freedom planner (Premium) with recommendation, comparison, timeline, milestones,
  what-if, calendar and assumptions
- [x] Debt reminder settings (Settings and each debt)

### Notifications
- [x] Before (7/3/1), due today, overdue (1/3/7 days after), settlement, salary day (free)
- [x] Weekly summary, monthly plan, new target (Premium)
- [x] No amounts; names only when turned on; nothing for settled or archived debts
- [x] Rescheduled after payments, edits, restore, resume (time zone) and restart (boot receiver)
- [x] A tap opens the debt, debts list or planner behind the app lock

### Release
- [x] Version 1.1.0+12; docs, website and store text updated
- [x] Analyzer clean; full test suite passes
- [x] Release APK with test ads

### Owner device checklist (1.1.0) — needs a physical phone
- [ ] Install over 1.0.1: debts, repayments and reminder bills kept; Debts shows the new sections
- [ ] Add a weekly or every-2-weeks debt with a first due date; check its next payment
- [ ] Record a payment from the Overdue list; the debt and the wallet both change once
- [ ] Planner: switch strategies, reorder "My order", turn a debt to minimum only, what-if chips
- [ ] Settings → Debt reminders: 7 days before; set the time to the next hour and wait for it
- [ ] Lock screen: reminder shows no amount and (by default) no debt name
- [ ] Tap a debt reminder with the app lock on: unlock, then the debt opens
- [ ] Pay off a small debt: a "Debt settled" notification appears once
- [ ] Free user (uninstall Premium on a test account or use a fresh install): planner shows Premium,
  basic reminders still arrive

## Phase 12 — Global localization & country personalization (1.2.0)

### Region
- [x] Optional country: first-run setup and Settings → Region & format, searchable, Global first
- [x] Country, language and currency independent; the country's currency only offered (Settings)
  or pre-filled at first run; nothing ever converted
- [x] DB v9: universal savings types; Malaysia inferred for existing ringgit installs; Islamic
  options kept on for existing Hajj goals; Global stored as an empty value so it is never inferred again

### Formats
- [x] Number styles (standard, 1.234,56, 1 234,56, 1'234.56, lakh) — automatic by country or chosen
- [x] Symbol after the amount for the country's own currency where usual (euro, dong)
- [x] Dates follow the country where intl has data; English falls back to day-first
- [x] Budget month start day 1–28: budgets, carry-over, daily allowance, Home totals

### Templates
- [x] Malaysian savings schemes only with the Malaysia template; universal types for everyone
- [x] "PTPTN", "Hari Raya" and Malaysian examples only where they apply; existing records always shown
- [x] Islamic options (off by default): Hajj / Umrah goals

### Translation
- [x] docs/TRANSLATING.md; languages listed from `AppLanguage`
- [x] Test: every ARB file has every key, no extras, no empty values, every placeholder

### Release
- [x] Version 1.2.0+13; docs, website and store text updated
- [x] Analyzer clean; full test suite passes
- [x] Release APK with test ads

### Owner device checklist (1.2.0) — needs a physical phone
- [ ] Install over 1.1.0: Settings → Region & format shows Malaysia; ASB / Tabung Haji / EPF still listed
- [ ] Change country to Germany, keep ringgit: amounts read "RM 1.234,56"; data unchanged
- [ ] Change country to France and accept the euro: amounts read "1 234,56 €"
- [ ] Number format → lakh grouping: large amounts read 12,34,567.89
- [ ] Budget month starts on day 25: the Budget tab shows "25 Nov – 24 Dec" style dates; the
  daily allowance counts days to the 24th
- [ ] Global country: savings types are universal, "Festive season" replaces "Hari Raya"
- [ ] Islamic options on: Hajj / Umrah goal offered; off: hidden for new goals, old ones still shown
- [ ] Switch language EN ↔ BM: country, currency, Premium and data unchanged
- [ ] Fresh install: first-run setup shows Country (optional); picking a country fills its currency

## Phase 13 — Smart financial assistant (1.3.0)

### Engine (pure Dart, integer sen, `insights/domain/insights.dart`)
- [x] Unusual spending: same day of the budget month vs the last 3 months, per category and overall
- [x] Repeating payments (same note, amount and category in 3 of the last 6 months, still going,
  not a bill or bill payment)
- [x] Looks missed: not recorded this month, 3 days past the usual day
- [x] Budget suggestions for categories spent on every month without a budget, tidy amounts
- [x] Debt repayments and transfers never counted

### App
- [x] Home Insights card (top 2) and Insights screen with the privacy note
- [x] Add as bill and Set budget, each after a confirmation dialog
- [x] Dismiss (by month where it applies), show dismissed again, Settings → Smart insights switch
- [x] Tests: engine rules and edge cases, bill and budget creation, dismiss / restore / off

### Release
- [x] Version 1.3.0+14; docs, website and store text updated
- [x] Analyzer clean; full test suite passes
- [x] Release APK with test ads

### Owner device checklist (1.3.0) — needs a physical phone
- [ ] With a few months of records, Home shows an Insights card (or nothing if there is nothing to say)
- [ ] A subscription recorded with the same note and amount 3 months in a row is suggested as a bill;
  "Add as bill" asks first and the bill appears in Bills with a reminder
- [ ] Skip recording it one month: after its usual day + 3 it shows as "isn't recorded this month"
- [ ] "Set budget" asks first and the budget appears in the Budget tab
- [ ] Dismiss an insight; Insights → "Show dismissed insights" brings it back
- [ ] Settings → Smart insights off: the Home card disappears; on: it comes back
- [ ] Flight mode on: insights still work

## Phase 14 — Financial forecast & health score (1.4.0)

### Engine (pure Dart, integer sen, `forecast/domain/`)
- [x] Forecast: spendable wallets today + bills, repeating income and scheduled debt payments
  (overdue ones today, capped at what is owed, debts with a reminder bill counted once) + everyday
  income − spending averaged over the last 90 days (min 14 days), for 90 days
- [x] Lowest point, first day below zero, scheduled in / out per horizon
- [x] Health score: savings rate, debt payments vs income, emergency fund months, budgets kept;
  25 points each, scaled to the measurable parts (at least 2); half-recorded first month skipped

### App
- [x] Home Outlook card (30-day balance, sparkline, warning or lowest point, health score)
- [x] Forecast screen (30 / 60 / 90 days, chart, scheduled list, everyday averages, how it works)
- [x] Health score screen (ring, each part with value, points and explanation, not-advice note)
- [x] Hidden balances respected; accessibility test covers both screens
- [x] Tests: health maths and limits, forecast against a real database, both screens

### Release
- [x] Version 1.4.0+15; docs, website and store text updated
- [x] Analyzer clean; full test suite passes
- [x] Release APK with test ads

### Owner device checklist (1.4.0) — needs a physical phone
- [ ] Home shows an Outlook card with the balance expected in 30 days and the health score
- [ ] Add a large bill due in 2 weeks that you cannot cover: the card warns the balance may go
  below zero around that date; delete it and the warning goes
- [ ] Forecast: 30 / 60 / 90 days switch the chart, the totals and the scheduled list
- [ ] An overdue bill shows "Overdue, counted today"
- [ ] Health score: each part shows what was measured; a part with no data says "Not measured"
- [ ] Settings → Hide balances: amounts on the card and Forecast show as hidden, the chart is hidden
- [ ] Flight mode on: forecast and score still work

## Phase 15 — Net worth & asset management (1.5.0)

### Data (DB v10)
- [x] `assets` (kind, name, note, archived) and `asset_values` (one per day, cascade), migration test
- [x] `AssetRepository`: create with first value, update (side kept), record/delete values (one
  kept), close (value 0 that day + archive), reopen, delete

### Engine (pure Dart, integer sen, `networth/domain/net_worth.dart`)
- [x] Own: wallets, long-term savings accounts, assets, money lent; owe: credit-card wallets,
  debts (not card-following, not archived), liabilities
- [x] Today equals the balances shown elsewhere; month ends use what was recorded before them
- [x] Change since last month; history from the first record, up to 11 month ends + today

### App
- [x] Home Net worth card, Net worth screen (chart, breakdown, assets, liabilities, sold or closed)
- [x] Asset / liability form and detail (update value, history, sold or closed, track again, delete)
- [x] Hidden balances respected; accessibility test covers Net worth and an asset
- [x] Savings row date moved under the name (overflow at 200% text with the new demo data)

### Release
- [x] Version 1.5.0+16; docs, website and store text updated
- [x] Analyzer clean; full test suite passes
- [x] Release APK with test ads

### Owner device checklist (1.5.0) — needs a physical phone
- [ ] Update from 1.4.0 keeps all data (database v10)
- [ ] Home shows a Net worth card; tapping it opens Net worth
- [ ] Add a house and a car with values; net worth and "What you own" go up by those amounts
- [ ] Update a value on another day: the history shows both, with the change
- [ ] Add a liability (e.g. a family loan): "What you owe" goes up
- [ ] Mark the car as sold: it moves to Sold or closed and leaves today's net worth
- [ ] Hide balances: amounts on the card and screens are hidden and the chart is hidden
- [ ] Make a backup and restore it: assets and their values come back

## Phase 16 — Optional Islamic finance & zakat (1.6.0)

### Data (DB v11)
- [x] `debts.is_islamic` (0/1, CHECK) and the built-in `zakat` expense category, migration test
- [x] Zakat settings as JSON under `zakat_v1` in `settings` (lenient parsing)
- [x] `ZakatRepository`: sources (non-card wallets, savings accounts, active gold and investment
  assets, money lent), payments, pay (transaction + optional next date in one DB transaction)

### Engine (pure Dart, integer sen, `zakat/domain/zakat.dart`)
- [x] Nisab typed in, or 85 g × gold price per gram; 2.5% rounded up to the sen; due only at the nisab
- [x] Included lines, typed-in business / other wealth, deductions (never below zero)
- [x] Next zakat date + 354 days; reminders 7 days before and on the day at 9:00, no amounts

### App
- [x] Settings → Islamic finance switch (off by default) and Zakat tile
- [x] Zakat screen: summary, nisab sheet, zakat date, reminders, included wealth, payments
- [x] Record zakat: amount, wallet, date, optional move of the zakat date
- [x] Home Zakat card (only while the module is on); hidden balances respected
- [x] Zakat category hidden while the module is off; kept out of forecast spending and insights
- [x] Islamic financing switch on borrowed debts: profit-rate labels on form, detail and planner
- [x] Accessibility test covers the Zakat screen; demo data turns the module on

### Release
- [x] Version 1.6.0+17; docs, website and store text updated
- [x] Analyzer clean; full test suite passes
- [x] Release APK with test ads

### Owner device checklist (1.6.0) — needs a physical phone
- [ ] Update from 1.5.0 keeps all data (database v11); no Zakat card or category appears
- [ ] Settings → Country & region → Islamic finance on: Zakat tile, Home Zakat card and the Zakat category appear
- [ ] Set the nisab from a gold price: the nisab shows 85 × that price
- [ ] With wealth above the nisab, zakat shows 2.5%; turn wallets off and it says below the nisab
- [ ] Set a zakat date a few days ahead: a notification arrives at 9:00 on the day, without amounts
- [ ] Record zakat from a wallet with "move the date": the wallet balance drops, the date moves on 354 days
- [ ] Add a car loan with Islamic financing: the form, detail and payoff planner say "profit"
- [ ] Turn Islamic finance off: the card, tile and Zakat category disappear; recorded payments stay in History
- [ ] Make a backup and restore it: zakat settings, payments and Islamic financing come back

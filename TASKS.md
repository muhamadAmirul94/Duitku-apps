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
- [x] Flutter project `duitku`, package `com.ownscreative.duitku`, label "DuitKu"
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
- [ ] App installs and the launcher shows the DuitKu icon and name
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

## Phase 4 — Bills & recurring payments (current, 0.4.0)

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

## Phase 5 — Debt management (awaiting Phase 4 approval)

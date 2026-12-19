# Changelog

All notable changes to MyBudgetly (formerly DuitKu) are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [1.6.0] - 2026-12-19 — Optional Islamic finance & zakat

### Added
- Islamic finance (Settings → Country & region), off by default. The app never asks about your
  religion; turning it off hides everything again and keeps what you recorded.
- Zakat on wealth (Home → Zakat, or Settings): your wallets, long-term savings, gold, investments
  and money owed to you (each can be left out), business and other wealth you type in, less debts
  due now that you deduct. The nisab is what you type in, or 85 g × a gold price you type in;
  nothing is looked up online. Zakat is 2.5%, due only when your wealth reaches the nisab.
- A zakat date (haul) with reminders 7 days before and on the day (never with amounts).
- Record zakat as an expense in the new Zakat category from any wallet, and move the zakat date
  one lunar year (354 days) on. Payments are listed on the Zakat screen and in History.
- Islamic financing for borrowed debts: the form, debt screen and payoff planner say profit rate
  and profit instead of interest. The figures are worked out the same way.
- The "Islamic options" switch is now called "Islamic finance" and also covers Hajj / Umrah goals.

### Changed
- Database version 11: `debts.is_islamic` and a built-in Zakat category (hidden while Islamic
  finance is off). Zakat payments are kept out of the forecast's everyday spending and out of
  insights' spending patterns.

## [1.5.0] - 2026-12-18 — Net worth & asset management

### Added
- Assets and liabilities you value yourself (Home → Net worth): property, vehicles, investments,
  gold, business, valuables or other; loans and other liabilities (money you owe that you don't
  track as a debt). Each has a name, optional note and a value history: update the value on any
  day (the same day replaces), delete a value (one always stays), edit, delete, or mark as sold or
  closed (its value is 0 from that day and its history stays). Prices are never looked up.
- Net worth: what you own (wallets, long-term savings accounts such as EPF or ASB, assets, money
  owed to you) minus what you owe (credit cards, debts and loans, liabilities), the change since
  the end of last month, and a chart of the last 12 months worked out from the balances and values
  recorded by each month end. A credit card that follows a wallet is counted once, through the
  wallet; archived debts are left out. Debts count from the day they were added.
- A Net worth card on Home (shown once anything is recorded). Hidden balances stay hidden.

### Changed
- Database version 10: new `assets` and `asset_values` tables; nothing existing changes. Both are
  included in backups automatically.
- Savings screen: a long-term savings row shows its date under the name, so the amount fits at
  large text sizes.

## [1.4.0] - 2026-12-18 — Financial forecast & health score

### Added
- Cash-flow forecast (Home → Outlook → Forecast): the expected balance of your cash, bank and
  e-wallet wallets for the next 30, 60 or 90 days, with a chart, the lowest point and a warning
  if it may go below zero. It adds the bills, repeating income and debt payments due in the
  period (overdue ones counted today, a debt never more than is owed, a debt with a reminder bill
  counted once) and spreads your everyday spending and other income from the last 90 days evenly
  over the days. Credit-card spending, bill payments, debt repayments and transfers are kept out
  of the everyday average. Less than 14 days of records leaves everyday spending out, and says so.
- Financial health score (0–100) from the last 3 complete budget months: savings rate (20%+ in
  full), debt payments compared with income (10% or less in full, 50%+ nothing; no debts in
  full), emergency fund in months of spending (6+ in full; savings accounts tracked separately
  are not counted) and budgets kept. Each part is worth 25 points, shows what was measured and
  how it is scored, and is left out (the score scaled to the rest) when it cannot be measured. A
  half-recorded first month is not used. Neutral wording; not financial advice.
- Everything is worked out on the phone in integer minor units; nothing is paid, moved or sent.
  Hidden balances stay hidden on the new card and screens.

## [1.3.0] - 2026-12-18 — Smart financial assistant

### Added
- Insights, worked out on the phone from your own records (nothing is sent anywhere, no AI
  service): a card on Home and a full Insights screen.
  - Unusual spending: a category, or all spending, well above what you usually spend by the same
    day of the budget month (compared with the last 3 months; only once there are records for
    all of them, and not in the first days of a month).
  - Repeating payments: the same note and amount in at least 3 of the last 6 months that is not
    a bill yet, with "Add as bill" (a monthly bill with a reminder the day before).
  - Payments that look missed: a repeating payment not recorded this month a few days after its
    usual day, with "Record payment" or "Add as bill" (due on the missed day, so it shows as
    overdue with a Pay button).
  - Budget ideas: categories spent on in each of the last 3 months without a budget, with a tidy
    suggested amount and "Set budget".
- Every action asks first; nothing is paid, moved or changed by itself. Insights can be dismissed,
  dismissed ones brought back, and the whole feature turned off in Settings → Smart insights.
  Debt repayments and transfers are never counted as spending.

## [1.2.0] - 2026-12-18 — Global localization & country personalization

### Added
- Country (optional) in first-run setup and in Settings → Region & format: 29 countries plus
  "Global / other". Country, language and currency are separate settings; choosing a country never
  changes the language or converts an amount. In Settings the country's currency is offered with
  a choice to keep yours; at first run (nothing recorded yet) it is filled in and can be changed.
- Number format: automatic (follows the country) or chosen by hand — 1,234.56, 1.234,56,
  1 234,56, 1'234.56 or lakh grouping 12,34,567.89. In automatic mode the euro and dong go after
  the amount in the countries that write them so. Amounts are still integer minor units.
- Dates follow the country where the date data exists (for example day-first English for
  Malaysia, the UK and Australia, month-first for the US).
- Budget month start day (1–28) for salary cycles: budgets, carry-over, the daily allowance and
  Home's monthly income and spending follow it; history and reports stay in calendar months.
  The budget screen shows the cycle's dates.
- Country templates: ASB, Tabung Haji, EPF / KWSP, SSPN and PRS are offered with Malaysia; everyone
  else gets universal long-term savings types (retirement, investment, fixed deposit, education,
  other). "PTPTN" and "Hari Raya" are shown where they apply ("Student loan" and "Festive season"
  elsewhere). Records you already have are always kept and shown.
- Islamic options (off by default): Hajj / Umrah savings goals.
- docs/TRANSLATING.md and a test that every language has every key and placeholder.
- Debt freedom planner: "Repaid by month" shows what you repaid on your debts in each of the
  last six months.
- The Replica skills (MIT, by Jake Schincariol) are kept in `.claude/skills` for AI-assisted
  work on the project. They are development tools only and are not part of the app.

### Changed
- Database version 9: long-term savings accept the universal types. Updating installs that use
  ringgit get Malaysia as their country, and Islamic options are turned on for anyone with a
  Hajj goal, so nothing they use disappears. New installs start as Global.
- Settings: the currency moved into the new "Region & format" section.

## [1.1.0] - 2026-12-18 — Smart debt freedom planner

### Added
- Debts: creditor, original amount, payment frequency (weekly, every 2 weeks, monthly, every 3
  months, yearly) with a first due date, notes, payments left, a "business debt" type, your own
  type name for "Other", and archiving (archived debts leave totals, plans and reminders; their
  payments stay in history).
- Due tracking: each debt is active, due today, overdue, settled or archived. Missed due dates
  are found from the payments you recorded (partial payments leave the rest due).
- Debts dashboard: overall progress, monthly commitments, overdue payments and payments due in
  the next 14 days, each with a Record button; archived debts folded away.
- Debt freedom planner (Premium): this month's recommendation (missed and due minimums first;
  extra only when wallets cover the payments and other bills due in 30 days, otherwise a
  warning), snowball, avalanche or your own order, per-debt "minimum only" for loans with early
  settlement penalties, strategy comparison with interest savings, timeline, milestones,
  what-if results and a three-month repayment calendar. All figures are labelled estimates and
  their assumptions are listed. MyBudgetly never makes a payment.
- Debt reminders, all configurable in Settings → Debt reminders: 7, 3 and 1 days before, on the
  due date, 1/3/7 days after a missed payment, settlement celebration and an optional salary-day
  reminder (free); weekly summary, monthly plan and new target debt (Premium). No amounts ever;
  debt names only if you turn that on. Tapping a reminder opens the debt, the debts list or the
  planner.
- Tests: strategy ordering and rollover, exclusions, minimum protection, shortfall, partial and
  full repayments, settlement, JPY precision, due tracking, reminder planning and cancellation,
  migration v7 → v8, Phase 11 screens at 200% text in English and Bahasa Melayu.

### Changed
- Database version 8: the debts table is rebuilt with the new columns; ids, repayments and
  reminder bills keep their links. 1.0.x backups restore and are migrated.
- A debt's "Remind me each month" is now "Add to Bills & recurring": debt reminders come from the
  debt itself, so a debt in Bills is not announced twice.
- The notification channel is called "Reminders" (bills, recurring income and debts).
- Snowball is explained as popularised by Dave Ramsey, with a note that MyBudgetly is not
  affiliated with or endorsed by him.

### Fixed
- The debt form's due-day dropdown no longer overflows at large text sizes in Bahasa Melayu.

## [1.0.1] - 2026-12-17 — Launch polish & AdMob production

### Added
- "Save & add another" on the new transaction form: type, category, wallet and date stay for the
  next entry. The keyboard's Done key closes it on the amount and note.
- Release builds made with `MYBUDGETLY_TEST_ADS=true` show Google's test ads, for testing a
  release APK on a phone without touching real ads.
- Tests: 200% text size on 27 screens in English and Bahasa Melayu; reduced motion; offline ads;
  withdrawn consent; rewarded ad closed early; Ad privacy choices; "Save & add another";
  reminder rescheduling; receipt header check.

### Added (website, before 1.0.1)
- Official website in `website/` (English and Bahasa Melayu): home, features, Premium, Privacy
  Policy, Terms & Conditions and Contact & Support with FAQ and backup / restore guides; light and
  dark modes; `app-ads.txt` at the site root. Built by `tool/build_website.py`; publishing steps in
  `docs/WEBSITE.md`.

### Changed
- Production AdMob IDs are configured for release builds (kept out of Git in
  `android/admob.properties`); debug builds still show only Google's test ads.
- Decorative animations finish at once when Android's "Remove animations" setting is on.
- Faster start-up with many receipts: only each photo's header is checked, not the whole file.
- Reminders are rescheduled only when one actually changes, saving alarm writes and battery.
- Debug builds always show Google's test ads, even when `android/admob.properties` holds the
  production IDs; release builds use the production IDs. The build rejects malformed AdMob IDs.
- The website is live at https://ownscreative.github.io/ with the AdMob publisher ID in
  `app-ads.txt`.
- `docs/PRIVACY_POLICY.md` has the support email and mentions the US state privacy message; the
  full policy is the website page. `docs/website/app-ads.txt` moved to `website/app-ads.txt`.


### Fixed
- At large font sizes the Home "Total balance" row and the wallet cards overflowed.
- Bahasa Melayu: the Home quick actions were cut off ("Tambah pendap…"); they now read "Duit masuk"
  and "Duit keluar".

## [1.0.0] - 2026-12-16 — Phase 10: Monetisation & Play Store release

### Changed
- **The app is now called MyBudgetly** (package `com.ownscreative.mybudgetly`), with the final
  MB logo on the launcher, splash, lock screen and store graphics. It installs as a new app; move data from a DuitKu test build with Backup & restore.
- Backup files now end in `.mybudgetly`; DuitKu backups still restore.

### Added
- **MyBudgetly Premium — pay once, use forever.** One Google Play purchase, no subscription: no
  ads, unlimited receipt scans, PDF reports and the debt payoff planner. Restore purchase on a new
  phone. Prices come from Google Play in your currency.
- Free users get 5 receipt scans a month and can watch a short ad for 3 more, or to export one PDF.
- Ads from Google AdMob in the free version: one banner at the end of Home and Reports, never on
  screens where you enter data. Google's consent form where required, and Settings → Ad privacy
  choices.
- `docs/PRIVACY_POLICY.md`, `docs/PLAY_STORE.md` (publishing guide), an `app-ads.txt` template
  and a Play feature graphic.

### Fixed
- Release builds closed straight after the logo on every phone: code shrinking removed a
  constructor that WorkManager (used by the Google Mobile Ads SDK) needs at start-up. Keep rules
  added in `proguard-rules.pro`.
- Interest rates kept their decimals only in currencies with cents: with rupiah, dong, yen or won a
  3.5% rate showed as 4%, could not be typed, and editing the debt saved 4%.

### Security
- Receipt photos are now encrypted on the phone (AES-256-GCM, key in the Android Keystore-backed
  secure store), like the database. Photos from earlier test builds are encrypted at the next
  start; backups still carry them inside the password-encrypted file.

### Privacy
- The app now has internet access, used only by Google AdMob and Google Play Billing (and ML Kit's
  own usage statistics). Your financial data, receipts and notes still never leave your phone.
- New permissions: INTERNET, ACCESS_NETWORK_STATE, AD_ID and Android ad services, BILLING; Google
  libraries also add WAKE_LOCK and FOREGROUND_SERVICE.

### Size
- The release APK is about 3 MB larger (AdMob and Play Billing).

## [0.9.0] - 2026-12-16 — Phase 9: Security & backup

### Added
- **App lock**: a 6-digit PIN, fingerprint or face unlock, and auto-lock immediately or after 30 seconds,
  1 or 5 minutes. Wrong PINs lead to growing waits. Forgot PIN: erase and restore a backup.
- **Hide balances**: an eye button on the balance card hides your totals and wallet balances.
- **Block screenshots**: stops screenshots and screen recording; with the app lock on, DuitKu is
  also hidden in recent apps (Android 13+).
- **Backup & restore**: one password-protected `.duitku` file with all your data and, if you
  like, receipt photos. Save it anywhere, including Google Drive, or share it; restore it on this
  or another phone.
- `docs/SECURITY.md`: threat model and security review.

### Security
- The database is now encrypted (SQLCipher, AES-256) with a key kept in the Android Keystore.
  Existing data is converted automatically the first time 0.9.0 starts.
- The PIN is stored only as a salted PBKDF2 hash. Backups use AES-256-GCM with a key derived from
  your password (PBKDF2, 310,000 iterations); changed or damaged files are rejected.
- The app still has no internet permission. New permissions: USE_BIOMETRIC and USE_FINGERPRINT.

### Changed
- The release APK is about 6 MB larger (SQLCipher and crypto libraries).

## [0.8.0] - 2026-12-16 — Phase 8: Receipt scanning

### Added
- **Receipt photos**: take a photo or choose one from the gallery and attach up to 5 to a
  transaction; open them full screen and zoom. A receipt icon marks transactions with photos.
- **Scan receipt**: DuitKu reads the receipt on the phone (Google ML Kit, offline) and suggests the
  total, the date and the shop name. You tick what to use; nothing is filled in without you.
- **Settings → Receipt photos**: how much space receipts use, delete photos of older transactions
  or delete them all. Transactions are always kept.

### Privacy
- Photos are stored in the app's private storage: not in the gallery, not in Android backup, never
  uploaded. Deleting a transaction or erasing all data deletes its photos.
- The network permissions ML Kit asks for are removed; the app still has no internet access.

### Changed
- The release APK is about 13 MB larger because the text-reading model is bundled for offline use.

## [0.7.0] - 2026-12-16 — Phase 7: Analytics & reports

### Added
- **Reports tab**: this month, last month, last 3 or 6 months, this year, last year or any custom
  dates, for all wallets or one, and for income, spending or both.
- A summary with net, income and spending, how much of your income you kept, average spending a
  day, the change on the previous period and your largest expense.
- **Income vs spending** chart by day or by month and a **cash-flow** chart of the running net.
- Spending and income **by category** with shares; tap a category to see its total, share,
  average, change and every transaction.
- **Search** (from History or Reports): notes, category and wallet names, or an exact amount, with
  type, wallet, category and date filters.
- **Export** the period as a **PDF report** or a **CSV** spreadsheet, and share it or save it to
  your phone. Nothing is uploaded; no new permissions.

### Changed
- The bottom bar has five tabs; the Transactions tab is labelled "History" in English.

## [0.6.0] - 2026-12-16 — Phase 6: Savings goals & currencies

### Added
- **Savings goals** (Settings → Savings, and a dashboard card): emergency fund, Hari Raya, wedding,
  Hajj / Umrah, house deposit, education, travel, vehicle, gadget or anything else, with a target
  amount, an optional target date and money already saved.
- How much to **save each month** to reach the target in time, and how much is still to save this
  month; progress, reached and overdue states.
- **Add money / Take out.** When a goal is kept in a wallet, the money can also be moved from or to
  another wallet; DuitKu records an ordinary transfer, so it never counts as spending. Entry
  history with delete (which undoes the transfer). Mark as done, reopen, edit, delete.
- **ASB, Tabung Haji, EPF/KWSP, SSPN and PRS tracking**: balances you type in from your
  statements, with history, the change since the last balance and this year. DuitKu never connects
  to these schemes, and they are not added to your wallet balance.
- **More currencies**: choose from 24 currencies in Settings or during first-run setup (ringgit,
  Singapore and Brunei dollars, rupiah, baht, peso, dong, yuan, Hong Kong and Taiwan dollars, yen,
  won, rupees, taka, riyal, dirham, US dollar, euro, pound, Australian, New Zealand and Canadian
  dollars, Swiss franc). Rupiah, dong, yen and won use whole amounts. Changing the currency
  relabels amounts; it does not convert them.
- Schema v6 migration with an upgrade test from v5.

### Changed
- The "invalid amount" message no longer mentions ringgit.

## [0.5.0] - 2026-12-16 — Phase 5: Debt management

### Added
- **Debts & loans** (Settings, and a dashboard card once a debt exists): PTPTN, car, home and
  personal loans, credit cards, PayLater (BNPL), family and friends, and money owed to you.
- Three repayment plans: **instalments** with flat-rate interest (0% for interest-free), with a live
  preview of the monthly instalment, total interest and what is left; **balance** with interest on
  the remaining balance; and **flexible**.
- **Record payment** (or repayment received): an ordinary transaction in the new built-in "Debts &
  loans" category, which cannot exceed what is owed. Money lent or borrowed can be recorded in a
  wallet when the debt is added.
- **Credit cards can follow a card wallet**: the amount owed is the card's balance and payments are
  transfers, so card spending is never counted twice. Credit limit and available credit.
- Debt detail: what is left, progress, terms, projected payoff date, interest still to pay, the
  month-by-month payment plan and payment history. **Update balance** from a statement.
- **Remind me each month** creates a monthly bill linked to the debt (with the Phase 4 reminders).
  Paying either one records the repayment and moves the bill on; reminders stop when the debt is
  settled.
- **Payoff planner**: snowball or avalanche with an extra monthly amount, debt-free date, interest
  to pay, time and interest saved, and the order debts are paid off. The plan is saved.
- Schema v5 migration with an upgrade test from v4.

### Changed
- Wallets and categories used by a debt can no longer be deleted; the "in use" message now counts
  all records.
- "Delete all data" also removes debts and the saved payoff plan.

## [0.4.0] - 2026-12-16 — Phase 4: Bills & recurring payments

### Added
- **Bills & recurring** (Settings, and the dashboard): bills, subscriptions and recurring income
  with a name, usual amount, category, wallet and schedule (weekly, monthly or yearly, every 1 to
  12 periods). Monthly bills keep their day of the month, falling on the last day of shorter months.
- Bills grouped as overdue & due soon, later and paused, with the total still to pay this month.
- **Mark as paid / received** from a sheet with the actual amount, wallet and date. This records an
  ordinary transaction linked to the bill (so balances, totals and budgets include it) and moves the
  bill to its next due date. **Skip this time** moves on without a transaction.
- Payment history on each bill; pause, resume and delete (recorded payments are kept).
- Dashboard **Upcoming bills** card with Pay buttons, or a prompt to start tracking bills.
- **Reminders** as local notifications at 9:00 on the due date or 1, 3 or 7 days before, in BM or
  English, without amounts and hidden on the lock screen. They are re-planned after every change and
  when the app is opened, and survive a restart. A **Bill reminders** switch in Settings turns them
  off. Android 13+ asks for notification permission when a reminder is first needed.
- Schema v4 migration: `bills` table and `transactions.bill_id`, with an upgrade test from v3.

### Changed
- Categories and wallets used by a bill can no longer be deleted (archive them instead).
- "Delete all data" also removes bills and cancels their reminders.
- Android: notification, boot-completed and vibrate permissions, notification receivers, core library
  desugaring and compile SDK 37 for the notifications plugin. Still no internet permission.

## [0.3.0] - 2026-12-16 — Phase 3: Wallets & accounts

### Added
- **Wallets** (Settings → Wallets, and a Wallets strip on the dashboard): cash, bank accounts,
  e-wallets, credit cards and other accounts, entered manually. Each has a name, type, colour and
  starting balance; a "money owed" switch (on by default for credit cards) stores a negative balance.
- Balance per wallet (starting balance + income − expenses ± transfers) and a total balance that
  includes archived wallets. Wallets can be renamed, reordered by drag, archived and restored;
  unused wallets can be deleted.
- **Transfers between wallets** from a new dashboard quick action or the Wallets screen: amount,
  from, to, date and note; edit and delete from the transaction history. Transfers are never
  counted as income, expenses or budget spending.
- Wallet picker on the transaction form, and wallet filter chips on the Transactions tab.
  Transfers appear in the history, signed for the selected wallet.
- Schema v3 migration: `wallets` and `transfers` tables and `transactions.wallet_id`. Existing
  transactions move to a built-in Cash wallet with a zero starting balance, so balances are unchanged.
- Bahasa Melayu and English text for all wallet and transfer screens.

### Changed
- The dashboard total balance now includes wallet starting balances.
- "Delete all data" also removes transfers and custom wallets and resets the Cash wallet.
- Dashboard quick actions keep equal heights when a label wraps.

## [0.2.0] - 2026-12-16 — Phase 2: Budgeting & custom categories

### Added
- **Budgets** (new Budget tab): an overall monthly budget for all expenses and one budget per
  expense category. Each budget applies every month from the month it was created.
- Budget progress with three levels: on track, almost at limit (80% or more) and over budget,
  shown with colour, progress bars and a progress ring.
- Optional **carry-over**: unspent money is added to the next month's limit and overspending is
  taken from it, calculated from real spending since the budget started.
- Daily allowance for the current month ("about RM X a day for N more days").
- Month navigation on the Budget tab to review earlier months.
- Dashboard "Budget this month" card with the overall budget and the categories closest to their
  limits, or a prompt to set a budget.
- In-app alert after saving an expense that takes a budget to 80% or over its limit.
- **Category management** (Settings → Categories): create custom income and expense categories
  with a name, colour (16) and icon (38), rename or restyle built-in ones (with "use default name"),
  drag to reorder, archive and restore, and delete unused custom categories.
- Schema v2 migration (`budgets` table) with upgrade test from v1.
- Tests load the real Plus Jakarta Sans font so widget tests use phone-accurate text metrics.

### Changed
- Bottom navigation now has four tabs: Home, Transactions, Budget, Settings.
- "Delete all data" also removes budgets and custom categories and restores built-in categories
  to their defaults.
- Archived categories are hidden when adding transactions but stay selectable on transactions
  that already use them.
- Amount input formatter and month switcher moved to `core/` for reuse.

## [0.1.0] - 2026-12-15 — Phase 1: Foundation

### Added
- Flutter project for Android (iOS scaffold included), package `com.ownscreative.duitku`.
- Offline-first SQLite database with versioned migrations (schema v1): `settings`, `profile`,
  `categories` (15 built-in, translated) and `transactions`. Money stored as integer sen with
  `CHECK (amount_sen > 0)`; foreign keys enforced.
- Riverpod 3 state management, go_router navigation with a 3-tab bottom navigation bar.
- Branded splash screen that loads settings and profile before routing.
- Three-page onboarding with an in-place Bahasa Melayu / English switch.
- Local profile setup (name and avatar colour), editable from Settings. No account or sign-up.
- Home dashboard: total balance (animated), this month's income and expense, quick add buttons,
  interactive 7-day spending bar chart, interactive category donut chart, recent transactions.
- Income and expense recording: add, edit and delete, with category, date and note; validation
  for amounts up to RM 999,999,999.99 with at most two decimals.
- Transactions screen with month navigation, monthly totals and day grouping.
- Settings: theme (system / light / dark), language (Bahasa Melayu / English), currency (MYR),
  privacy statement, delete all data (with confirmation), app version and developer.
- Premium navy and emerald design system with light and dark themes and the bundled
  Plus Jakarta Sans typeface (works offline).
- Launcher icon (adaptive and themed/monochrome), Android 12+ splash, Play Store 512 px icon.
- Release signing configuration via gitignored `android/key.properties`.
- Android cloud backup and device transfer disabled for app data.
- 28 automated tests: money maths, schema and constraints, repository queries, and end-to-end
  widget flows (first run, language, add/edit/delete, settings, delete all data).
- Project documentation: README, CLAUDE, ROADMAP, TASKS, CHANGELOG.

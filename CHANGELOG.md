# Changelog

All notable changes to DuitKu are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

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

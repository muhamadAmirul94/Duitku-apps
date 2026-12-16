# DuitKu Roadmap

Ten phases from foundation to Play Store release. Each phase ends with tests, a working build and
**owner approval** before the next phase starts. Scope inside a phase can move as we learn, but the
rules stay fixed: offline-first, money as integer sen, Bahasa Melayu and English, no fake
features, no exposure of financial data.

| Phase | Name | Status |
|---|---|---|
| 1 | Foundation | ✅ Approved |
| 2 | Budgeting & custom categories | ✅ Approved |
| 3 | Wallets & accounts | ✅ Approved |
| 4 | Bills & recurring payments | ✅ Built, awaiting approval |
| 5 | Debt management | Planned |
| 6 | Savings goals | Planned |
| 7 | Analytics & reports | Planned |
| 8 | Receipt scanning | Planned |
| 9 | Security & backup | Planned |
| 10 | Monetisation & Play Store release | Planned |

---

## Phase 1 — Foundation ✅
Splash, onboarding, local profile, home dashboard, bottom navigation, SQLite foundation with
migrations, income and expense recording (add/edit/delete), settings (theme, language, delete
data), navy/emerald design system in light and dark, BM/EN, launcher icon, tests.

## Phase 2 — Budgeting & custom categories ✅
- Create, rename, recolour, reorder and archive categories (custom categories are already
  supported by the schema).
- Monthly budget per category and an overall monthly budget.
- Budget progress on the dashboard; over-budget and 80% warnings.
- Budget carry-over option.
- Schema v2 migration + upgrade tests.
- *Delivered in 0.2.0. Budget amounts apply to every month from creation; per-month amount
  history can be added later if needed.*

## Phase 3 — Wallets & accounts ✅
- Wallets: cash, bank accounts, e-wallets (Touch 'n Go eWallet, GrabPay, Boost, ShopeePay, etc.,
  entered manually; no bank connections) and credit cards.
- Opening balance per wallet; each transaction belongs to a wallet (existing data migrated to a
  default "Cash" wallet).
- Transfers between wallets (not counted as income or expense).
- Per-wallet balances and filters.
- *Delivered in 0.3.0. Credit cards are tracked as a balance (negative when money is owed);
  statement dates, limits and interest belong with debt management in Phase 5.*

## Phase 4 — Bills & recurring payments ✅
- Recurring bills and subscriptions (TNB, Air, Unifi, Astro, phone, rent, insurance, streaming).
- Due-date reminders with local notifications (no server).
- Mark as paid, which creates the expense transaction; recurring income (salary).
- Upcoming bills on the dashboard.
- *Delivered in 0.4.0. Bills are never paid automatically: the user marks each one paid, with
  the actual amount. Reminders cover each bill's next due date and are re-planned whenever the
  app opens.*

## Phase 5 — Debt management
- Track debts and loans: PTPTN, car loan, personal loan, credit cards, BNPL, money owed to or by
  friends and family.
- Instalment schedule, interest-free and flat-rate calculations, payment history.
- Payoff planner (snowball / avalanche) with projected payoff date.

## Phase 6 — Savings goals
- Goals with target amount and date (Hari Raya, wedding, emergency fund, Hajj/Umrah, house deposit).
- Contributions linked to wallets; progress and required monthly saving.
- Optional manual tracking of ASB, Tabung Haji and EPF/KWSP balances (no external connections).

## Phase 7 — Analytics & reports
- Trends by month and year, income vs expense, category drill-down, cash-flow chart.
- Custom date ranges and filters (wallet, category, type).
- Search transactions.
- Export to CSV and PDF (saved to the device or shared by the user).

## Phase 8 — Receipt scanning
- Capture or pick a receipt photo and attach it to a transaction.
- **On-device** OCR (e.g. Google ML Kit text recognition) to suggest amount, date and merchant;
  the user always confirms. No receipt images leave the device.
- Receipt storage management (size, cleanup).

## Phase 9 — Security & backup
- App lock with PIN and biometrics; auto-lock timeout.
- Hide balances toggle; block screenshots and recent-apps previews (FLAG_SECURE) option.
- Encrypted database at rest (SQLCipher or equivalent) with migration of existing data.
- Encrypted backup and restore to a user-chosen file; optional user-initiated Google Drive backup.
- Security review and threat model.

## Phase 10 — Monetisation & Play Store release
- **AdMob:** banner/native ads only in non-intrusive places, never on data entry screens. Adds the
  INTERNET permission. Google UMP consent flow; privacy policy covering PDPA (Malaysia).
- **Google Play Billing:** DuitKu Premium (remove ads plus premium features to be decided, e.g.
  unlimited wallets, receipt scanning, export). Purchase restore; server-side verification
  decision documented.
- **Play Store release:** upload key and Play App Signing, final package ID, App Bundle, store
  listing in BM and EN, screenshots, feature graphic, privacy policy URL, Data safety form,
  content rating, target audience, internal → closed → production tracks. New personal developer
  accounts must run a closed test (currently 12 testers for 14 days) before production access.
- Final accessibility, performance and device-compatibility pass.

---

### Later (not scheduled)
iOS release, home-screen widgets, multi-currency for travel, shared/family budgets, Wear OS.

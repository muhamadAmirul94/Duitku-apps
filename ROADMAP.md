# MyBudgetly Roadmap

Phases 1-10 took MyBudgetly from foundation to a Play-ready 1.0.0, and 1.0.1 polished it for launch.
Phases 11-21 are the plan after launch. Each phase ends with tests, a working build and **owner
approval** before the next phase starts. Scope inside a phase can move as we learn, but the rules stay
fixed: offline-first, money as integer sen, Bahasa Melayu and English, no fake features, no exposure
of financial data.

| Phase | Name | Status |
|---|---|---|
| 1 | Foundation | ✅ Approved |
| 2 | Budgeting & custom categories | ✅ Approved |
| 3 | Wallets & accounts | ✅ Approved |
| 4 | Bills & recurring payments | ✅ Approved |
| 5 | Debt management | ✅ Approved |
| 6 | Savings goals & currencies | ✅ Approved |
| 7 | Analytics & reports | ✅ Approved |
| 8 | Receipt scanning | ✅ Approved |
| 9 | Security & backup | ✅ Approved |
| 10 | Monetisation & Play Store release | ✅ Approved (1.0.0) |
| — | Launch polish, AdMob production (1.0.1) | ✅ Built |
| 11 | Smart debt freedom planner, production polish (1.1.0) | ✅ Approved |
| 12 | Global localization & country personalization (1.2.0) | In progress |
| 13 | Smart financial assistant | Planned |
| 14 | Financial forecast & health score | Planned |
| 15 | Net worth & asset management | Planned |
| 16 | Optional Islamic finance & zakat | Planned |
| 17 | Savings challenge & gamification | Planned |
| 18 | Home screen widgets | Planned |
| 19 | Family & shared budget | Planned |
| 20 | Encrypted cloud sync | Planned |
| 21 | Apple App Store & iPad support | Planned |

**Rules for Phases 11-21** (owner decision, 2026-12-17):
- Country-specific financial accounts such as **ASB, Tabung Haji and EPF must be optional
  templates**, not mandatory features, for international users.
- **Islamic finance must be an optional module** that interested users can turn on, **without
  requiring users to declare their religion**.
- Nothing in these phases may break the offline-first promise, weaken encryption, or add network
  use without an approved phase and updated privacy documents. Premium stays one-time (no
  subscriptions) unless the owner decides otherwise.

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

## Phase 5 — Debt management ✅
- Track debts and loans: PTPTN, car loan, personal loan, credit cards, BNPL, money owed to or by
  friends and family.
- Instalment schedule, interest-free and flat-rate calculations, payment history.
- Payoff planner (snowball / avalanche) with projected payoff date.
- *Delivered in 0.5.0. Repayments are ordinary transactions in a built-in "Debts & loans"
  category, so they count as spending; a credit card can follow its card wallet instead, paid by
  transfer so card spending is never counted twice. Interest on balance-based debts is projected,
  not added to the balance: the user updates the balance from a statement. Monthly reminders reuse
  Phase 4 bills.*

## Phase 6 — Savings goals & currencies ✅
- Goals with target amount and date (Hari Raya, wedding, emergency fund, Hajj/Umrah, house deposit).
- Contributions linked to wallets; progress and required monthly saving.
- Optional manual tracking of ASB, Tabung Haji and EPF/KWSP balances (no external connections).
- **Added by the owner on 2026-12-16: more currencies.** One app currency chosen from 24 (ringgit,
  the region, major world currencies), in Settings or at first-run setup, with correct symbols and
  whole-number currencies (rupiah, dong, yen, won).
- *Delivered in 0.6.0. A goal's saved amount is the sum of its entries; money added can also be
  moved from another wallet into the wallet the goal is kept in, recorded as an ordinary transfer
  (so it is never income, spending or budget use). Tracked ASB/TH/EPF balances are typed in by the
  user and never counted in wallet balances. Changing the currency relabels amounts and never
  converts them: converting needs exchange rates, which need the internet, which MyBudgetly does not
  use before Phase 10. Per-wallet currencies with exchange rates stay under "Later".*

## Phase 7 — Analytics & reports ✅
- Trends by month and year, income vs expense, category drill-down, cash-flow chart.
- Custom date ranges and filters (wallet, category, type).
- Search transactions.
- Export to CSV and PDF (saved to the device or shared by the user).
- *Delivered in 0.7.0 as a fifth "Reports" tab. Reports are computed on the device from the same
  transactions as everywhere else; transfers never count. Exports go only where the user sends
  them: the Android share sheet or the system "save as" dialog, so no storage permission and no
  internet are needed. CSV and PDF export are free until the Premium decision in Phase 10.*

## Phase 8 — Receipt scanning ✅
- Capture or pick a receipt photo and attach it to a transaction.
- **On-device** OCR (e.g. Google ML Kit text recognition) to suggest amount, date and merchant;
  the user always confirms. No receipt images leave the device.
- Receipt storage management (size, cleanup).
- *Delivered in 0.8.0. Up to 5 photos per transaction, kept in the app's private storage (not the
  gallery, not in Android backup). Text is read by ML Kit's bundled Latin-script model, so it
  works offline; this adds about 13 MB to the APK. ML Kit's library also asks for INTERNET and
  ACCESS_NETWORK_STATE (for Google's usage logging); MyBudgetly removes both from the merged manifest,
  so the app still cannot reach the network. Suggestions are only applied when the user taps
  "Use selected".*

## Phase 9 — Security & backup ✅
- App lock with PIN and biometrics; auto-lock timeout.
- Hide balances toggle; block screenshots and recent-apps previews (FLAG_SECURE) option.
- Encrypted database at rest (SQLCipher or equivalent) with migration of existing data.
- Encrypted backup and restore to a user-chosen file; optional user-initiated Google Drive backup.
- Security review and threat model.
- *Delivered in 0.9.0. SQLCipher with a random key in Android Keystore-protected storage; existing
  data is converted on first start. Backups are AES-256-GCM files protected by a password. Google
  Drive backup uses Android's "save as" dialog or the share sheet, so the app still has no
  INTERNET permission; a direct Drive integration (which needs internet and Google sign-in) is
  deferred to Phase 10. New permissions: USE_BIOMETRIC / USE_FINGERPRINT. The APK grows by about
  6 MB. Threat model: [docs/SECURITY.md](docs/SECURITY.md).*

## Phase 10 — Monetisation & Play Store release ✅
- **AdMob:** banner/native ads only in non-intrusive places, never on data entry screens. Adds the
  INTERNET permission. Google UMP consent flow; privacy policy covering PDPA (Malaysia).
- **Google Play Billing:** MyBudgetly Premium. Pricing approved by the owner on 2026-12-16 (Malaysia,
  Google Play): monthly RM 3.90 (optional), **yearly RM 19.90**, **lifetime RM 49.90** with a launch
  price of RM 29.90 for the first 2-3 months. Free forever: everything delivered in Phases 1-4,
  app lock and basic backup/restore. Premium candidates: no ads, receipt scanning (Phase 8),
  CSV/PDF export and advanced reports (Phase 7), the debt payoff planner (Phase 5), ASB / Tabung
  Haji / EPF tracking (Phase 6), direct Google Drive backup (needs internet and Google sign-in;
  Phase 9 reaches Drive through the system save dialog), extra themes. Nothing is locked before Phase
  10. Purchase restore; server-side verification decision documented.
- **Play Store release:** upload key and Play App Signing, final package ID, App Bundle, store
  listing in BM and EN, screenshots, feature graphic, privacy policy URL, Data safety form,
  content rating, target audience, internal → closed → production tracks. New personal developer
  accounts must run a closed test (currently 12 testers for 14 days) before production access.
- Final accessibility, performance and device-compatibility pass.
- *Owner decisions on 2026-12-16 replace the plan above:* the app is renamed **MyBudgetly**
  (package `com.ownscreative.mybudgetly`); **lifetime Premium only** (no monthly or yearly plans),
  launch RM 29.90, regular RM 49.90, localised prices from Play. Premium = no ads, unlimited
  receipt scans (free: 5 a month), PDF reports and the payoff planner. Everything else stays free,
  including CSV export, analytics, savings, ASB / Tabung Haji / EPF, biometrics, encryption and
  backup. Free users can watch a rewarded ad for 3 more scans or one PDF. No direct Drive backup.
- *Delivered in 1.0.0:* AdMob banners at the end of Home and Reports, rewarded ads on request,
  UMP consent and "Ad privacy choices"; Play Billing one-time product with restore, pending
  payments and refunds; no server (decision and limits in `docs/SECURITY.md`); privacy policy
  (`docs/PRIVACY_POLICY.md`); publishing guide with listing text, Data safety answers and testing
  steps (`docs/PLAY_STORE.md`); feature graphic. Accessibility pass: every new screen checked at
  1.3x text size, in Malay and in dark mode. Play Console, AdMob and the closed test are owner
  steps that need the owner's accounts.

- *Official website (before launch):* static, bilingual site for GitHub Pages in `website/`
  (`tool/build_website.py`): home, features, Premium, privacy policy, terms, support/FAQ and
  `app-ads.txt` at the site root. Publishing and AdMob privacy messages: `docs/WEBSITE.md`.

## Launch polish — AdMob production & launch readiness (1.0.1) ✅
- Production AdMob App, Banner and Rewarded IDs in `android/admob.properties` (never committed);
  debug builds always show Google's test ads; `MYBUDGETLY_TEST_ADS=true` makes a release build
  with test ads for phone testing. Banners on Home and Reports only, rewarded ads (3 scans or 1
  PDF), 5 free scans a month, no ads for Premium, UMP consent and Ad privacy choices unchanged.
- Offline, consent-withdrawn and early-closed rewarded ads covered by tests.
- Large text (200%) checked on 27 screens in English and Bahasa Melayu by an automated test; the
  Home balance card and wallet strip fixed. Decorative animations respect "Remove animations".
- Quick entry: "Save & add another" on the new transaction form; keyboard Done actions.
- Performance: start-up reads only receipt headers (not whole photos); reminders are rescheduled
  only when a reminder actually changes (fewer alarm writes, better battery).
- No schema change: database version 7 and backup format unchanged, so 1.0.0 data and backups
  open as before. Pricing unchanged: lifetime RM 29.90 launch, RM 49.90 regular, no subscription.
- *Delivered in 1.0.1.*

## Phase 11 — Smart debt freedom planner & production polish (1.1.0, ✅ approved)
- Debt types (credit card, personal, car, home, student/PTPTN, BNPL, family & friends, business,
  other) with creditor, original and current balance, minimum payment, due date, frequency,
  history, remaining instalments, notes, wallet and statuses (active, overdue, settled, archived).
- Debt dashboard: outstanding, paid, monthly commitments, upcoming and overdue payments, progress.
- Snowball, avalanche and manual priority planner with per-debt exclusion from extra payments;
  deterministic offline recommendations that never skip a minimum payment and warn when funds
  are short; what-if simulations, debt-free date and interest-saving estimates labelled as
  estimates.
- Configurable debt notifications (7/3/1 days, due today, overdue, weekly summary, monthly
  recommendation, new target, settlement, salary day) with no amounts on the lock screen.
- Free: unlimited tracking, manual repayments, basic reminders. Lifetime Premium: planner,
  recommendations, comparison, simulations and reports. No subscriptions.
- *Built in 1.1.0 (database version 8); approved by the owner on 2026-12-18.*

## Phase 12 — Global localization & country personalization (1.2.0, ✅ approved)
- ✅ Optional country (first run and Settings), Global by default for new installs; Malaysia
  inferred for existing ringgit users. Country, language and currency stay independent.
- ✅ Number formats (automatic by country or chosen), symbol position, country date formats.
- ✅ Budget month start day for salary cycles.
- ✅ Country templates: Malaysian schemes for Malaysia, universal savings types for everyone;
  existing records always kept.
- ✅ Islamic options, off by default (Hajj / Umrah goals). No zakat or tax calculators.
- ✅ Translation guide and key/placeholder completeness test.
- Later: more app languages (e.g. Bahasa Indonesia, Simplified Chinese, Tamil) and localized
  store listings, each as its own approved change.

## Phase 13 — Smart financial assistant (1.3.0, ✅ approved)
- ✅ On-device, rules-based insights: unusual spending by the same day of the budget month,
  repeating payments that are not bills yet, payments that look missed, budget suggestions.
- ✅ Actions only after confirmation (add as bill, set budget); dismiss, restore and turn off.
- No cloud AI. Any cloud AI would need its own approved phase, explicit opt-in and
  privacy-document updates. Financial data never leaves the device.

## Phase 14 — Financial forecast & health score (1.4.0, ✅ approved)
- ✅ Cash-flow forecast for 30 / 60 / 90 days from spendable wallets, bills, repeating income,
  scheduled debt payments (overdue ones today) and everyday spending and income averaged over the
  last 90 days (pure Dart, integer sen), with a warning when the balance may go below zero.
- ✅ A transparent 0–100 health score: savings rate, debt payments vs income, emergency fund
  months and budgets kept (25 points each, scaled to the parts that can be measured), each with
  what was measured and how it is scored. Neutral wording; labelled not financial advice.
- ✅ Home Outlook card, Forecast and Health score screens. Free for everyone.

## Phase 15 — Net worth & asset management (1.5.0, approved)
- ✅ Assets (property, vehicles, investments, gold, business, valuables, other) and liabilities
  (loans, other) with typed-in values and a value history; mark as sold or closed, track again.
  DB v10 (`assets`, `asset_values`). Nothing is looked up online.
- ✅ Net worth now, change since last month and over the last 12 months: wallets, long-term
  savings accounts, assets and money owed to you, less credit cards, debts and liabilities.
  Wallets stay separate from assets; credit-card debts are counted once, through their wallet.
- ✅ Home Net worth card, Net worth screen, asset form and detail screens. Free for everyone.

## Phase 16 — Optional Islamic finance & zakat (1.6.0, built, awaiting approval)
- ✅ An **optional module** ("Islamic finance" in Settings → Country & region), off by default;
  the app never asks for or stores a user's religion. Turning it off hides everything again.
- ✅ Zakat on wealth (2.5%): wallets, long-term savings, gold, investments, money owed to you,
  business wealth and other wealth you type in, less what you deduct, against a nisab you type in
  (or 85 g × the gold price you type in). Nothing is looked up online. Due only at the nisab.
- ✅ Zakat date (haul) with reminders 7 days before and on the day (no amounts); record a payment
  as an expense in the built-in Zakat category and move the date one lunar year (354 days) on.
  DB v11 (`debts.is_islamic`, Zakat category, hidden while the module is off).
- ✅ Islamic financing for debts: profit rate and profit wording instead of interest (the maths is
  unchanged). Home Zakat card, Zakat screen. Free for everyone.

## Phase 17 — Savings challenge & gamification (planned)
- Opt-in challenges (52-week, no-spend days, round-ups), streaks and badges, all local.
- Nothing that encourages spending or rewards ad views beyond today's rewarded-ad rules.

## Phase 18 — Home screen widgets (planned)
- Android widgets: balance (respecting hidden balances and app lock), budget left, quick add.
- Widgets show no amounts while the app lock or "hide balances" is on.

## Phase 19 — Family & shared budget (planned)
- Shared budgets between devices. Needs a sync design (Phase 20) or local transfer; requires its
  own security review, consent screens and privacy updates.

## Phase 20 — Encrypted cloud sync (planned)
- Optional, end-to-end encrypted sync and backup across devices; the key never leaves the user's
  devices in plain form. Needs network use approved in that phase, a threat-model update and new
  Data safety answers.

## Phase 21 — Apple App Store & iPad support (planned)
- iOS and iPadOS builds: Keychain storage, Face ID, StoreKit purchase of the same lifetime
  Premium, App Tracking Transparency where ads need it, iPad layouts, App Store listing and
  privacy labels.

---

### Later (not scheduled)
Per-wallet currencies with exchange rates (travel), Wear OS.

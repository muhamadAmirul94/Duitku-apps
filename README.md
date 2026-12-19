# MyBudgetly

**Premium personal finance for Malaysia.** Track every ringgit, privately and offline.
Built with Flutter by **Owns Creative Studio**.

<p>
  <img src="docs/screenshots/10_dashboard_light.png" width="200" alt="Dashboard, light theme">
  <img src="docs/screenshots/10_dashboard_dark.png" width="200" alt="Dashboard, dark theme">
  <img src="docs/screenshots/12_transactions_light.png" width="200" alt="Transactions">
  <img src="docs/screenshots/20_dashboard_bm.png" width="200" alt="Dashboard in Bahasa Melayu">
</p>
<p>
  <img src="docs/screenshots/p2_b_budgets_light.png" width="200" alt="Budgets">
  <img src="docs/screenshots/p2_b_budgets_dark.png" width="200" alt="Budgets, dark theme">
  <img src="docs/screenshots/p2_g_budgets_bm.png" width="200" alt="Budgets in Bahasa Melayu">
  <img src="docs/screenshots/p2_d_categories_light.png" width="200" alt="Category management">
</p>
<p>
  <img src="docs/screenshots/p3_wallets_light.png" width="200" alt="Wallets">
  <img src="docs/screenshots/p3_wallets_dark.png" width="200" alt="Wallets, dark theme">
  <img src="docs/screenshots/p3_transfer_light.png" width="200" alt="Transfer between wallets">
  <img src="docs/screenshots/p3_wallets_bm.png" width="200" alt="Wallets in Bahasa Melayu">
</p>
<p>
  <img src="docs/screenshots/p4_bills_light.png" width="200" alt="Bills and recurring payments">
  <img src="docs/screenshots/p4_bills_dark.png" width="200" alt="Bills, dark theme">
  <img src="docs/screenshots/p4_pay_light.png" width="200" alt="Recording a bill payment">
  <img src="docs/screenshots/p4_bills_bm.png" width="200" alt="Bills in Bahasa Melayu">
</p>
<p>
  <img src="docs/screenshots/p5_debts_light.png" width="200" alt="Debts and loans">
  <img src="docs/screenshots/p5_detail_dark.png" width="200" alt="A car loan, dark theme">
  <img src="docs/screenshots/p5_planner_light.png" width="200" alt="Payoff planner">
  <img src="docs/screenshots/p5_debts_bm.png" width="200" alt="Debts in Bahasa Melayu">
</p>
<p>
  <img src="docs/screenshots/p6_savings_light.png" width="200" alt="Savings goals">
  <img src="docs/screenshots/p6_goal_dark.png" width="200" alt="A savings goal, dark theme">
  <img src="docs/screenshots/p6_asb_light.png" width="200" alt="Tracking an ASB balance">
  <img src="docs/screenshots/p6_currency_light.png" width="200" alt="Choosing a currency">
</p>
<p>
  <img src="docs/screenshots/p7_reports_light.png" width="200" alt="Reports">
  <img src="docs/screenshots/p7_charts_dark.png" width="200" alt="Report charts, dark theme">
  <img src="docs/screenshots/p7_category_light.png" width="200" alt="A category drill-down">
  <img src="docs/screenshots/p7_reports_bm.png" width="200" alt="Reports in Bahasa Melayu">
</p>
<p>
  <img src="docs/screenshots/p8_scan_light.png" width="200" alt="Details found on a receipt">
  <img src="docs/screenshots/p8_form_dark.png" width="200" alt="Scan receipt, dark theme">
  <img src="docs/screenshots/p8_storage_light.png" width="200" alt="Receipt photo storage">
  <img src="docs/screenshots/p8_scan_bm.png" width="200" alt="Receipt scanning in Bahasa Melayu">
</p>
<p>
  <img src="docs/screenshots/p9_lock_light.png" width="200" alt="App lock">
  <img src="docs/screenshots/p9_security_dark.png" width="200" alt="Security settings, dark theme">
  <img src="docs/screenshots/p9_backup_light.png" width="200" alt="Making a backup">
  <img src="docs/screenshots/p9_security_bm.png" width="200" alt="Security in Bahasa Melayu">
</p>
<p>
  <img src="docs/screenshots/p10_premium_light.png" width="200" alt="MyBudgetly Premium">
  <img src="docs/screenshots/p10_pdf_dark.png" width="200" alt="PDF reports are Premium, dark theme">
  <img src="docs/screenshots/p10_scan_light.png" width="200" alt="Free receipt scans used up">
  <img src="docs/screenshots/p10_premium_bm.png" width="200" alt="Premium in Bahasa Melayu">
</p>

| | |
|---|---|
| Platform | Android (iOS planned) |
| Package ID | `com.ownscreative.mybudgetly` (final; cannot change after the first upload) |
| Currency | MYR (RM) by default; 24 currencies to choose from. Stored as integer hundredths |
| Region | Optional country (29 + Global): local savings types, number and date formats; independent of language and currency |
| Languages | Bahasa Melayu, English |
| Data | Offline-first, encrypted SQLite (SQLCipher) on the device. No account, no server. |
| Price | Free with ads; Premium is a one-time purchase (launch RM 29.90, then RM 49.90) |
| Status | Version 1.6.0 (Phase 16, optional Islamic finance & zakat) built, awaiting approval. See [ROADMAP.md](ROADMAP.md) |

## Features

**Phase 16: Optional Islamic finance & zakat** (off by default)
- Zakat on wealth with a nisab you type in (or from a gold price), a zakat date with reminders and
  payments recorded in a Zakat category
- Islamic financing for debts: profit rate instead of interest

**Phase 15: Net worth & asset management**
- Property, vehicles, investments, gold and other assets, plus loans and other liabilities, with
  values you type in and their history
- Net worth today, the change since last month and a 12-month chart, from your wallets, long-term
  savings, assets, debts and credit cards

**Phase 14: Financial forecast & health score**
- Expected balance for the next 30, 60 or 90 days from your bills, income, debt payments and usual
  spending, with a warning if it may go below zero
- A 0–100 health score (savings rate, debt payments, emergency fund, budgets kept) with every part
  explained in plain words

**Phase 13: Smart financial assistant**
- Insights worked out on your phone: unusual spending, repeating payments that could be bills,
  payments that look missed, and budget ideas from your last 3 months
- One tap (after confirming) to add a bill or set a budget; dismiss or turn insights off anytime

**Phase 12: Global localization & country personalization**
- Optional country (29 countries or Global) in setup and Settings; language, currency and country
  are independent and nothing is ever converted
- Number formats (1,234.56 · 1.234,56 · 1 234,56 · 1'234.56 · 12,34,567.89), automatic or chosen,
  and dates in the country's style
- Budget month that starts on payday
- Malaysian schemes (ASB, Tabung Haji, EPF, SSPN, PRS) for Malaysia, universal savings types for
  everyone; optional Islamic options (Hajj / Umrah goals), off by default
- Translation guide: [docs/TRANSLATING.md](docs/TRANSLATING.md)

**Phase 10: Premium and Play Store**
- MyBudgetly Premium, pay once and use forever: no ads, unlimited receipt scans, PDF reports and
  the debt payoff planner. Restore on a new phone
- Free version: everything else, with a small ad at the end of Home and Reports, 5 receipt scans
  a month, and short optional ads for extra scans or a PDF
- Ready for Google Play: see [docs/PLAY_STORE.md](docs/PLAY_STORE.md) and
  [docs/PRIVACY_POLICY.md](docs/PRIVACY_POLICY.md)

**Phase 9: Security & backup**
- App lock with a PIN, fingerprint or face, locking automatically when you leave the app
- Hide balances with one tap; block screenshots and hide MyBudgetly in recent apps
- Your data is encrypted on the phone
- Password-protected backup file you can keep anywhere (Google Drive too) and restore on a new
  phone. See [docs/SECURITY.md](docs/SECURITY.md)

**Phase 8: Receipt scanning**
- Photograph a receipt or pick one from the gallery and attach it to a transaction (up to 5)
- MyBudgetly reads the receipt on your phone and suggests the total, the date and the shop; you
  check them before anything is used. Works offline; photos never leave the phone
- Photos are kept privately in the app, not in your gallery
- See how much space receipts use and delete older ones

**Phase 7: Analytics & reports**
- A Reports tab for any period (this month, last 6 months, this year, custom dates…), for one
  wallet or all, income, spending or both
- Net, income kept, daily average, change on the previous period and your largest expense
- Income vs spending and cash-flow charts; spending and income by category, with a drill-down
- Search notes, categories, wallets or exact amounts, with filters
- Export a PDF report or a CSV spreadsheet; share it or save it to your phone

**Phase 6: Savings goals & currencies**
- Goals for an emergency fund, Hari Raya, a wedding, Hajj / Umrah, a house deposit and more, with
  a target amount and date; see how much to save each month and how much is left this month
- Add money or take it out; when a goal is kept in a savings wallet, MyBudgetly can record the
  transfer from your main account for you
- Track ASB, Tabung Haji, EPF/KWSP, SSPN and PRS balances by hand, with history and the change this
  year. Nothing connects to these schemes
- 24 currencies (ringgit, Singapore dollar, rupiah, baht, US dollar, euro, pound, yen and more).
  Changing currency relabels amounts; nothing is converted, because MyBudgetly stays offline

**Phase 5: Debt management**
- PTPTN, car, home and personal loans, credit cards, PayLater (BNPL), family and friends, and
  money owed to you
- Flat-rate instalment loans with the monthly instalment worked out for you; balance-based debts
  with interest; flexible loans between people
- Record repayments, see what is left, the payment plan and the payoff date; update the balance
  from a statement; monthly reminders through Bills
- Credit cards can follow their card wallet, so spending is never counted twice
- Payoff planner: snowball or avalanche, with an extra monthly amount and your debt-free date

**Phase 4: Bills & recurring payments**
- Bills and subscriptions (TNB, Air, Unifi, Astro, rent, insurance, streaming…) and recurring
  income such as salary: weekly, monthly or yearly, every 1–12 periods
- See what is overdue, due soon and due later; total still to pay this month; dashboard card
- Mark as paid (or received) with the actual amount, wallet and date; this records the transaction
  and moves the bill to its next due date. Skip an occurrence, pause, or see payment history
- Reminders as local notifications on this device (on the day, or 1, 3 or 7 days before), with a
  switch in Settings. No server, no internet

**Phase 3: Wallets & accounts**
- Wallets for cash, bank accounts, e-wallets (Touch 'n Go eWallet, GrabPay, Boost, ShopeePay…)
  and credit cards, entered manually. Nothing connects to a bank.
- Starting balance per wallet, including money owed on a credit card
- Every income and expense belongs to a wallet; balances per wallet and in total
- Transfers between wallets, which are not counted as income, expenses or budget spending
- Filter the transaction history by wallet; wallets on the dashboard; reorder and archive wallets

**Phase 2: Budgeting & custom categories**
- Overall monthly budget and per-category budgets with on-track / almost-at-limit / over levels
- Optional carry-over of unspent or overspent amounts to the next month
- Daily spending allowance, budget card on the dashboard, alerts when an expense reaches 80% or more
- Custom categories (name, colour, icon); rename, reorder, archive and restore categories

**Phase 1: Foundation**

- Branded splash, three-page onboarding with a BM/EN switch
- Local profile (name and avatar colour); no registration
- Dashboard: total balance, this month's income and expense, interactive 7-day spending chart,
  interactive category donut chart, recent transactions
- Record, edit and delete income and expenses with category, date and note
- Monthly transaction history with totals
- Settings: light/dark/system theme, language, privacy statement, delete all data
- Privacy: the release build has no internet permission, and Android backup is disabled for app data.
  Bill reminders use local notifications only (notification and boot permissions)

## Tech stack

Flutter 3.50 · Dart 3.14 · Riverpod 3 · go_router · sqflite / SQLCipher · fl_chart · google_mobile_ads ·
in_app_purchase · intl / gen-l10n ·
`material_ui` (Flutter's Material library, now a separate package)

See [CLAUDE.md](CLAUDE.md) for architecture and coding conventions.

## Set up on Windows 11

Tested toolchain: Flutter **3.50.3** (stable), Android SDK **36**, JDK 21 (bundled with Android
Studio).

1. **Git:** open PowerShell and run
   `winget install --id Git.Git -e`
2. **Android Studio:** `winget install --id Google.AndroidStudio -e`, open it once and finish the
   setup wizard. Then go to *More Actions → SDK Manager*:
   - *SDK Platforms*: **Android 16 (API 36)**
   - *SDK Tools*: **Android SDK Build-Tools**, **Android SDK Command-line Tools (latest)**,
     **Android SDK Platform-Tools**, **Android Emulator**
   - Install the **Flutter** plugin (*Settings → Plugins*), which also installs Dart.
3. **Flutter SDK:** download the latest stable Windows zip from
   <https://docs.flutter.dev/install/archive>, extract it to `C:\dev\flutter` (no spaces, not in
   `Program Files`), and add `C:\dev\flutter\bin` to your user `Path`
   (*Settings → System → About → Advanced system settings → Environment Variables*).
   Open a **new** terminal afterwards.
4. **Check everything:**
   ```powershell
   flutter --version
   flutter doctor --android-licenses   # answer y to each licence
   flutter doctor -v
   ```
   You need ✓ on *Flutter* and *Android toolchain*. A ✗ on *Visual Studio* only matters for
   Windows desktop apps and can be ignored.
5. **Device:**
   - *Emulator:* enable **Virtualization** in BIOS and the Windows feature **Windows Hypervisor
     Platform**, then in Android Studio *Device Manager* create a Pixel device with an API 36
     image.
   - *Phone:* enable *Developer options → USB debugging*, connect by USB and accept the prompt.
     `flutter devices` should list it.

### Common issues
| Problem | Fix |
|---|---|
| `cmdline-tools component is missing` | Install *Android SDK Command-line Tools (latest)* in SDK Manager |
| `Android license status unknown` | `flutter doctor --android-licenses` |
| `Unable to locate Android SDK` | `flutter config --android-sdk "%LOCALAPPDATA%\Android\Sdk"` |
| Emulator very slow or will not start | Enable virtualization in BIOS and *Windows Hypervisor Platform* |
| Gradle build fails behind a proxy or antivirus | Exclude the project folder and `%USERPROFILE%\.gradle` from real-time scanning |

## Run

```powershell
git clone https://github.com/muhamadAmirul94/Duitku-apps.git
cd Duitku-apps
flutter pub get
flutter run
```

## Test and analyse

```powershell
flutter analyze
flutter test
```

## Build

```powershell
flutter build apk --release        # installable APK: build\app\outputs\flutter-apk\app-release.apk
flutter build appbundle --release  # Play Store bundle (needs release signing, below)
```

### Release signing

Release builds use your upload key when `android/key.properties` exists, and fall back to the
debug key otherwise (fine for testing, **not** accepted by Google Play).

1. Create an upload keystore (keep it and its passwords safe and backed up; never commit it):
   ```powershell
   keytool -genkey -v -keystore $env:USERPROFILE\mybudgetly-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Create `android/key.properties` (already gitignored):
   ```properties
   storePassword=<your store password>
   keyPassword=<your key password>
   keyAlias=upload
   storeFile=C:\\Users\\<you>\\mybudgetly-upload.jks
   ```

## Project structure

```
lib/
  app/        app widget, router, routes
  core/       database, money, theme, utils, shared widgets
  features/   splash, onboarding, profile, shell, dashboard, transactions, categories, budgets, settings
  l10n/       app_en.arb, app_ms.arb (+ generated code)
test/         unit, repository and widget tests
tool/         generate_icons.py (launcher icons, in-app logo and store graphics from the MB logo),
              build_website.py (the official website in website/; see docs/WEBSITE.md)
docs/         screenshots, SECURITY.md, PLAY_STORE.md, PRIVACY_POLICY.md
```

## Documentation

- [ROADMAP.md](ROADMAP.md): the 10-phase plan
- [TASKS.md](TASKS.md): current tasks and the sign-off checklist for the current phase
- [CHANGELOG.md](CHANGELOG.md): release history
- [CLAUDE.md](CLAUDE.md): architecture and conventions
- [docs/SECURITY.md](docs/SECURITY.md): threat model and security review
- [docs/PLAY_STORE.md](docs/PLAY_STORE.md): how to publish on Google Play
- [docs/PRIVACY_POLICY.md](docs/PRIVACY_POLICY.md): privacy policy (host it before publishing)

## Licence

Proprietary. © 2026 Owns Creative Studio. All rights reserved.
Plus Jakarta Sans is licensed under the SIL Open Font License 1.1 (`assets/fonts/OFL.txt`).

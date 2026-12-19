# Publishing MyBudgetly on Google Play

A step-by-step guide for the owner. Do the steps in order; most can only be done in your own
Google accounts, so nobody else can do them for you. Things that cost money or cannot be undone are
marked **⚠**.

Facts used throughout:

| | |
|---|---|
| App name | MyBudgetly |
| Package ID | `com.ownscreative.mybudgetly` **⚠ can never change after the first upload** |
| Premium product ID | `mybudgetly_premium_lifetime` (one-time, non-consumable) |
| Prices | Launch RM 29.90, regular RM 49.90 (one-time, no subscription) |
| Free scans | 5 receipt scans a month; a rewarded ad adds 3 |
| Store assets | `assets/branding/play_store_icon_512.png`, `assets/branding/play_feature_graphic_1024x500.png`, phone screenshots in `docs/screenshots/` |
| Website | <https://ownscreative.github.io/> (source `website/`; see `docs/WEBSITE.md`) |
| AdMob publisher ID | `pub-4612375913568153` (public; in `app-ads.txt`) |
| Privacy policy | <https://ownscreative.github.io/privacy/> (source: `tool/build_website.py`; summary in `docs/PRIVACY_POLICY.md`) |
| Support email | ownscreativestudio@gmail.com |

---

## 1. Check the name ⚠

Before paying for anything, search Google Play and the App Store for "MyBudgetly". Similar names
exist ("Budgetly" on iOS, "Budgely" on Google Play). An exact clash or a registered trademark can
get the listing removed. For extra safety, search the trademark register of MyIPO
(Intellectual Property Corporation of Malaysia).

## 2. Google Play developer account ⚠ (US$25, once)

1. Go to <https://play.google.com/console/signup> with the Google account the studio will keep
   for good (not a personal Gmail you might lose).
2. Choose **Organisation** if Owns Creative Studio is a registered business (SSM). This needs a
   free D-U-N-S number, which takes a few days. Choose **Personal** otherwise.
3. Pay the fee and complete identity verification (IC or passport, and the address on it).
4. **Personal accounts:** before you can publish to everyone, Google requires a **closed test with
   at least 12 testers who stay opted in for 14 days** (step 9). Organisation accounts skip this.

## 3. AdMob account and ad units

1. Sign up at <https://admob.google.com> with the same Google account. Add your payment details
   (Payments → Settings) so you can be paid; payouts start at US$100.
2. **Apps → Add app → Android → "No, it's not listed yet"** → name `MyBudgetly`. Copy the **App
   ID** (`ca-app-pub-…~…`).
3. In the app, **Ad units → Add**:
   - **Banner** → name `Home and Reports banner` → copy the ad unit ID (`ca-app-pub-…/…`).
   - **Rewarded** → name `Extra scans or PDF`, reward `1 unlock` → copy the ID.
4. **Privacy & messaging**: create and publish a **European regulations** (GDPR) message and a
   **US state regulations** message for the app, with the privacy policy URL of the website.
   MyBudgetly already shows Google's form when required. Step by step: `docs/WEBSITE.md`, "AdMob
   privacy messages".
5. Create `android/admob.properties` on your computer (it is gitignored; never commit it):
   ```properties
   appId=ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX
   bannerId=ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX
   rewardedId=ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX
   ```
   - **Debug builds always show Google's test ads**, even with this file, so testing on your own
     phone never touches real ads.
   - **Release (and profile) builds use these production IDs.** Without the file they start no ads.
   - The build checks the format: an ID with a typo, a unit ID without the App ID, or IDs from two
     different AdMob accounts stop the build with a message naming the line. Google's test IDs in
     this file only print a warning.
   - **A release APK for testing on your own phone must use test ads.** Build it with the
     environment variable `MYBUDGETLY_TEST_ADS=true`; the build then puts Google's test IDs in
     the manifest even though `admob.properties` holds yours (it prints a line saying so):
     ```bash
     MYBUDGETLY_TEST_ADS=true flutter build apk --release --split-per-abi --target-platform android-arm64
     ```
     On Windows PowerShell: `$env:MYBUDGETLY_TEST_ADS="true"; flutter build apk --release ...`,
     then `Remove-Item Env:MYBUDGETLY_TEST_ADS` before building for Play. Never upload such a build.
   - Check a release build used your IDs: `aapt2 dump xmltree --file AndroidManifest.xml
     build/app/outputs/flutter-apk/app-arm64-v8a-release.apk | grep ca-app-pub` should list your
     App, banner and rewarded IDs (publisher `4612375913568153`), never `3940256099942544`.
6. **Never tap your own real ads.** AdMob closes accounts for this. While testing on your own phone,
   add it under **Settings → Test devices** in AdMob.
7. After the app is live on Play, go back to AdMob → your app → **App settings → Link to store**.
8. **app-ads.txt** (lets AdMob verify that ads in MyBudgetly are really yours; unverified apps
   earn less). The file is `website/app-ads.txt` (published with the website, `docs/WEBSITE.md`):
   1. Replace `pub-0000000000000000` with your publisher ID (AdMob → Settings → Account
      information). Compare it with the line AdMob shows under **Apps → View all apps → app-ads.txt**.
   2. Put it at the **root** of the website you enter as "Website" on the Play listing, exactly
      `https://<your site>/app-ads.txt`, as plain text. A subfolder does not work, and Google Sites
      cannot serve it. The website in `website/` is built for this: publish it as a public GitHub
      repository named `<github-name>.github.io` (for example under a free GitHub organisation
      `ownscreative`, giving `https://ownscreative.github.io`). Steps: `docs/WEBSITE.md`.
   3. Use that same site as the Play listing website (step 6, Contact details). AdMob crawls it
      after the app is live and linked; verification can take up to 24 hours (AdMob →
      app-ads.txt shows "Verified").

## 4. Upload key

The upload key signs every update. **⚠ Back it up (two places) and never lose the passwords.**
With Play App Signing (the default), Google can reset a lost upload key, but it takes time.

```powershell
keytool -genkey -v -keystore $env:USERPROFILE\mybudgetly-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Create `android/key.properties` (gitignored):

```properties
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=C:\\Users\\<you>\\mybudgetly-upload.jks
```

## 5. Build the App Bundle

1. Raise the build number in `pubspec.yaml` for **every** upload (the current version is
   `1.0.1+11`; the next upload is `1.0.2+12` or similar). Play rejects a number it has seen before.
   Make sure `MYBUDGETLY_TEST_ADS` is **not** set in this terminal.
2. Build:
   ```powershell
   flutter clean
   flutter pub get
   flutter build appbundle --release
   ```
   The file is `build\app\outputs\bundle\release\app-release.aab`. It is signed with your upload
   key only if `android\key.properties` exists; check with
   `keytool -printcert -jarfile build\app\outputs\bundle\release\app-release.aab` (the owner
   must be your upload certificate, not "Android Debug").
3. Check the bundle has your production AdMob IDs (not Google's test IDs):
   ```powershell
   flutter build apk --release
   & "$env:LOCALAPPDATA\Android\Sdk\build-tools\36.0.0\aapt2.exe" dump xmltree --file AndroidManifest.xml build\app\outputs\flutter-apk\app-release.apk | Select-String ca-app-pub
   ```
   Every line should show publisher `4612375913568153`.
4. Check the merged permissions match `docs/SECURITY.md`:
   ```powershell
   flutter build apk --release
   & "$env:LOCALAPPDATA\Android\Sdk\build-tools\36.0.0\aapt2.exe" dump permissions build\app\outputs\flutter-apk\app-release.apk
   ```

## 6. Create the app in Play Console

**Home → Create app**: name `MyBudgetly`, default language **English (United Kingdom)** or
**Malay**, **App**, **Free** (free with in-app purchases), accept the declarations.

### Main store listing (Grow → Store presence → Main store listing)

Add a Malay translation as well (Translations → Add → Malay).

**Short description (max 80 characters)**
- EN: `Budget, track spending and clear debt. Private, encrypted and works offline.`
- BM: `Bajet, jejak perbelanjaan dan langsai hutang. Peribadi, disulitkan, luar talian.`

**Full description (EN)**

```
MyBudgetly is a personal finance app made for Malaysia. Track every ringgit privately: your data stays on your phone, encrypted, with no sign-up and no account.

TRACK
• Income and expenses with categories, notes and receipt photos
• Wallets for cash, bank accounts, e-wallets (Touch 'n Go, GrabPay, Boost, ShopeePay) and credit cards
• Transfers between wallets that never count as spending

BUDGET
• Monthly and per-category budgets with alerts at 80% and over
• Daily spending allowance and carry-over

BILLS AND DEBTS
• Bills and subscriptions (TNB, Air, Unifi, Astro, rent…) with reminders on your phone
• PTPTN, car, home, personal and business loans, credit cards, PayLater and money owed between friends
• Overdue and upcoming payments, progress, and reminders before and after due dates

SAVE
• Savings goals for an emergency fund, Hari Raya, a wedding, a house deposit or (with Islamic finance) Hajj
• Track ASB, Tabung Haji, EPF/KWSP, SSPN and PRS balances
• Net worth with property, vehicles, investments and gold you value yourself, and a 12-month chart
• Optional Islamic finance: zakat on wealth with your own nisab, zakat date reminders, and profit-rate wording for Islamic financing

SMART INSIGHTS
• Unusual spending, repeating payments that could be bills, missed payments and budget ideas — worked out on your phone, never uploaded
• Cash-flow forecast for 30, 60 or 90 days with a warning before your balance may go below zero
• A financial health score that explains every part in plain words

REPORTS
• Reports for any period, cash flow, spending by category and search
• Export to CSV (free) or PDF (Premium)

PRIVATE AND SECURE
• Encrypted database, PIN and fingerprint lock, hide balances, block screenshots
• Password-protected backups you keep anywhere, including Google Drive
• Works offline; your financial data is never uploaded

24 currencies · 29 countries with local number and date formats · Budget month from payday · Bahasa Melayu and English · Light and dark theme

PREMIUM — PAY ONCE, USE FOREVER
One payment, no subscription: no ads, unlimited receipt scans, PDF reports and the debt freedom planner (snowball, avalanche or your own order, monthly recommendations, interest savings and what-if). Free users get 5 receipt scans a month.
```

**Full description (BM)**

```
MyBudgetly ialah aplikasi kewangan peribadi untuk Malaysia. Jejak setiap ringgit secara peribadi: data anda kekal dalam telefon, disulitkan, tanpa pendaftaran dan tanpa akaun.

JEJAK
• Pendapatan dan perbelanjaan dengan kategori, nota dan foto resit
• Dompet untuk tunai, akaun bank, e-dompet (Touch 'n Go, GrabPay, Boost, ShopeePay) dan kad kredit
• Pindahan antara dompet yang tidak dikira sebagai perbelanjaan

BAJET
• Bajet bulanan dan mengikut kategori dengan amaran pada 80% dan apabila terlebih
• Peruntukan belanja harian dan bawa ke hadapan

BIL DAN HUTANG
• Bil dan langganan (TNB, Air, Unifi, Astro, sewa…) dengan peringatan dalam telefon
• PTPTN, pinjaman kereta, rumah, peribadi dan perniagaan, kad kredit, PayLater dan hutang antara kawan
• Bayaran tertunggak dan akan datang, kemajuan, serta peringatan sebelum dan selepas tarikh akhir

SIMPAN
• Matlamat simpanan untuk dana kecemasan, Hari Raya, perkahwinan, deposit rumah atau (dengan kewangan Islam) haji
• Jejak baki ASB, Tabung Haji, KWSP, SSPN dan PRS
• Nilai bersih dengan hartanah, kenderaan, pelaburan dan emas yang anda nilai sendiri, serta carta 12 bulan
• Kewangan Islam pilihan: zakat harta dengan nisab anda sendiri, peringatan tarikh zakat, dan istilah kadar keuntungan untuk pembiayaan Islam

CERAPAN PINTAR
• Perbelanjaan luar biasa, bayaran berulang yang boleh dijadikan bil, bayaran terlepas dan cadangan bajet — dikira dalam telefon, tidak dimuat naik
• Ramalan aliran tunai 30, 60 atau 90 hari dengan amaran sebelum baki anda mungkin jatuh bawah sifar
• Skor kesihatan kewangan yang menerangkan setiap bahagian dengan jelas

LAPORAN
• Laporan untuk sebarang tempoh, aliran tunai, perbelanjaan mengikut kategori dan carian
• Eksport ke CSV (percuma) atau PDF (Premium)

PERIBADI DAN SELAMAT
• Pangkalan data disulitkan, kunci PIN dan cap jari, sembunyikan baki, sekat tangkapan skrin
• Sandaran dilindungi kata laluan yang boleh disimpan di mana-mana, termasuk Google Drive
• Berfungsi tanpa internet; data kewangan anda tidak pernah dimuat naik

24 mata wang · 29 negara dengan format nombor dan tarikh tempatan · Bulan bajet dari hari gaji · Bahasa Melayu dan English · Tema cerah dan gelap

PREMIUM — BAYAR SEKALI, GUNA SELAMANYA
Satu bayaran, tiada langganan: tiada iklan, imbasan resit tanpa had, laporan PDF dan perancang bebas hutang (snowball, avalanche atau susunan sendiri, cadangan bulanan, penjimatan faedah dan 'bagaimana jika'). Pengguna percuma mendapat 5 imbasan resit sebulan.
```

**Graphics**
- App icon: `assets/branding/play_store_icon_512.png`
- Feature graphic: `assets/branding/play_feature_graphic_1024x500.png`
- Phone screenshots: 2–8 images. Take them on a real phone with sample data (not your own
  finances!) or use the images in `docs/screenshots/`. Show Home, Reports, Budgets, Bills, Debts,
  Savings, the app lock and Premium. Add Malay screenshots to the Malay listing.

**Contact details:** support email `ownscreativestudio@gmail.com` (required) and the website
`https://ownscreative.github.io` (needed for `app-ads.txt`).

### App content (Policy → App content)

Answer every item; the app cannot be published until all are done.

| Item | Answer |
|---|---|
| Privacy policy | `https://ownscreative.github.io/privacy/` |
| Ads | **Yes, my app contains ads** |
| App access | All functionality is available without special access (no login) |
| Content rating | Fill in the IARC questionnaire: category **Utility / Productivity**, no violence, no user-generated content shared with others, no gambling. Expect "Everyone / 3+" |
| Target audience | **18 and over** (a finance app; avoids the Families policy) |
| News app | No |
| Data safety | See the table below |
| Government app | No |
| Financial features | Select **"My app doesn't provide any financial features"** only if Play's list has no personal-budgeting option; otherwise choose the personal finance / budgeting item. MyBudgetly gives no loans, does not hold money and does not connect to banks |
| Health | No |
| Advertising ID | **Yes**, used for advertising (AdMob) |

**Data safety form** (what Google libraries in the app collect; MyBudgetly itself collects nothing).
Checked in December 2026 against Google's own disclosure pages for the
[Mobile Ads SDK](https://developers.google.com/admob/android/privacy/play-data-disclosure),
the [UMP consent SDK](https://developers.google.com/admob/ump/android/play-data-disclosure) and
[ML Kit](https://developers.google.com/ml-kit/android-data-disclosure). Open those pages once more
when you fill in the form: Google updates them with new SDK versions, and you are responsible for
the answers. Where in doubt, this table declares more, not less.

| Data type | Collected | Shared | Source | Purposes | Optional? |
|---|---|---|---|---|---|
| Location → Approximate location (estimated from the IP address) | Yes | Yes | AdMob | Advertising or marketing, Analytics, Fraud prevention, security and compliance | No |
| Device or other IDs (advertising ID, app set ID) | Yes | Yes | AdMob, UMP | Advertising or marketing, Analytics, Fraud prevention, security and compliance | No |
| App activity → App interactions (ad views and taps) | Yes | Yes | AdMob | Advertising or marketing, Analytics, Fraud prevention, security and compliance | No |
| App info and performance → Crash logs | Yes | Yes | AdMob | Analytics, Advertising or marketing, Fraud prevention, security and compliance | No |
| App info and performance → Diagnostics (launch time, hang rate, energy use; ML Kit: device model, OS, error codes) | Yes | Yes | AdMob, ML Kit | Analytics, Advertising or marketing, Fraud prevention, security and compliance | No |
| Financial info, personal info, messages, photos and videos, files and docs, contacts, calendar, health, audio, web history | **No** | No | — | Stays on the device (receipt photos are read on the phone; ML Kit never uploads images or text) | |

- "Optional?" is **No** because free users cannot turn AdMob off (consent changes ad
  personalisation, not whether the SDK runs). Premium users get no ads, but the form describes the
  app, not one user.
- ML Kit sends only diagnostics and is not shared with third parties; it is listed under the same
  Diagnostics row as AdMob because the form has one row per data type.
- Is all user data encrypted in transit? **Yes** (AdMob uses TLS, ML Kit HTTPS).
- Do you provide a way for users to request that their data is deleted? **Yes**: MyBudgetly holds
  no account or server data; on-device data is deleted with Settings → Delete all data or by
  uninstalling, and the advertising ID is reset or deleted in Android settings.
- Purchases: Google Play processes payment and purchase history itself; MyBudgetly receives only
  "owned / not owned" for the Premium product and stores nothing else, so no Financial info row
  is needed.
- Ads: answer **Yes, my app contains ads**. Advertising ID: **Yes**, for Advertising or marketing.

### Privacy policy URL

Use the website's policy page, `https://ownscreative.github.io/privacy/` (English, with Bahasa Melayu at
`/ms/privacy/`). It is public, needs no login, and is the same page the AdMob privacy messages link
to. Publishing steps: `docs/WEBSITE.md`.

## 7. Payments profile and the Premium product ⚠

1. **Settings → Payments profile**: create or link a merchant account (bank account in Malaysia,
   tax details). Google takes 15% of the first US$1M each year.
2. Upload a build first (step 8, internal testing): Play only shows the products page once a build
   with the BILLING permission has been uploaded.
3. **Monetize with Play → Products → One-time products → Create**:
   - Product ID: `mybudgetly_premium_lifetime` **⚠ cannot be changed or reused**
   - Name: `MyBudgetly Premium (Lifetime)` · Description: `No ads, unlimited receipt scans, PDF reports and the debt payoff planner. Pay once, use forever.`
   - Purchase option: **Buy**, not consumable.
   - Price: **MYR 29.90** (launch price). Let Play convert prices for other countries, then review
     them (round to local prices, e.g. SGD 9.99, USD 6.99). The app always shows Play's price in
     the user's own currency.
   - **Activate** the product.
4. After the launch period (2–3 months), edit the price to **MYR 49.90**. Existing owners are not
   affected. In-app text never hard-codes a price, so no app update is needed.
5. **Settings → License testing**: add your Gmail and your testers' Gmails. Their purchases are
   test purchases and are not charged. Test buying, cancelling, a "slow test card" (pending), and
   "Restore purchase" after reinstalling.

## 8. Testing tracks

1. **Testing → Internal testing → Create release**: upload the `.aab`, write release notes ("First
   test build"), roll out. Add yourself as a tester, open the opt-in link on your phone and install
   from Play. Check: ads appear (use a test device), the consent form, Premium purchase with a
   license tester, restore, the receipt scan limit, PDF export, app lock and backup/restore.
2. **Testing → Closed testing** (required for new personal accounts): create a track, add at least
   **12 testers** (Google Group or email list), share the opt-in link. They must stay opted in for
   **14 days in a row**. Ask them to really use the app and send feedback; fix issues with new
   builds (remember the build number).
3. After 14 days, **Dashboard → Apply for production access** and answer the questions about your
   test.

## 9. Production release

1. **Production → Create release** → add the latest `.aab` → release notes in English and Malay.
2. Countries: start with **Malaysia** (and Singapore / Brunei if you like), add more later.
3. Use a **staged rollout** (e.g. 20%) for the first release, watch **Android vitals** for crashes
   and ANRs, then increase to 100%.
4. Review usually takes from a few hours to a few days. Respond quickly to any policy email.

## 10. After launch

- Link the app in AdMob (step 3.7) and check that `app-ads.txt` shows "Verified" (step 3.8).
- Check AdMob → Policy center and Play Console → Policy status weekly.
- Reply to reviews; ask happy users to rate the app.
- Every update: raise the build number, build the `.aab`, upload to internal testing first, then
  production.
- Keep `android/key.properties`, the `.jks` file and `android/admob.properties` backed up and out
  of Git.

## Launch checklist (status at 1.0.1)

Done:
- [x] App complete and polished (Phases 1–10 and launch polish), 1.0.1+11, analyzer clean, automated tests passing
- [x] Official website live at <https://ownscreative.github.io/> with Privacy Policy, Terms and
  Support pages in English and Bahasa Melayu
- [x] `app-ads.txt` live with publisher ID `pub-4612375913568153`
- [x] AdMob app, banner and rewarded units created; European and US state regulation messages
  published
- [x] Production AdMob IDs in `android/admob.properties` (not in Git); debug and
  `MYBUDGETLY_TEST_ADS=true` builds show test ads only
- [x] Store listing text (EN/BM), Data safety answers, feature graphic and screenshots prepared
  (this document)

Still to do (owner, needs your accounts or phone):
- [ ] Add the empty `.nojekyll` file to the `ownscreative.github.io` repository
- [ ] Google Play Organisation account: waiting for the D-U-N-S Number, then verification
- [ ] Copy `android/admob.properties` to the computer you build on; create the upload key and
  `android/key.properties` (step 4); build and check the signed `.aab` (step 5)
- [ ] Phone test of the `MYBUDGETLY_TEST_ADS=true` APK (see the 1.0.1 checklist in `TASKS.md`)
- [ ] Create the app, listing, App content and Data safety in Play Console (step 6)
- [ ] Payments profile and the `mybudgetly_premium_lifetime` product at MYR 29.90 (step 7)
- [ ] Internal testing: Play Billing purchase, pending payment and restore with license testers;
  real ads only with your phone added as an AdMob test device (step 8)
- [ ] Closed test if Play requires it for your account type; production access; staged rollout
  (steps 8–9)
- [ ] After launch: link the app in AdMob, check app-ads.txt "Verified"; after 2–3 months raise
  the price to MYR 49.90 (step 7.4)

## iOS (later)

The purchase code uses `in_app_purchase`, which also supports the App Store, and Premium is behind
a `PremiumStore` interface. An iOS release needs an Apple Developer account (US$99 a year), a Mac
with Xcode, an App Store Connect product with the same ID, an AdMob iOS app, App Tracking
Transparency, and SQLCipher / ML Kit checks on iOS. This is a separate project phase.

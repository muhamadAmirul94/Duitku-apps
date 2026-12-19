# MyBudgetly security review and threat model

Version 1.0.1 (launch polish after Phase 10). Update this document whenever security behaviour changes.

MyBudgetly is an offline-first personal finance app. It has no account and no server. Since
Phase 10 it has the INTERNET permission, used only by Google AdMob (free users) and Google Play
Billing (Premium); financial data never uses the network. The attack surface is the phone itself,
the files the user exports, the ad and billing libraries, and the people around the user. This review describes what is protected, how, and what is **not** protected.

## Assets

| Asset | Where it lives |
|---|---|
| Financial data (transactions, wallets, budgets, bills, debts, goals, assets and liabilities with their values, zakat settings and Islamic financing flags, profile name, settings including country, number format, budget start day and insight preferences) | SQLite database in the app's private storage, encrypted with SQLCipher |
| Database key (random 256 bits) | `flutter_secure_storage`, encrypted with a key held in the Android Keystore |
| App lock PIN | Only a salted PBKDF2-HMAC-SHA256 hash (120,000 iterations), in the same secure storage |
| Receipt photos | Files in the app's private `receipts` folder, each encrypted with AES-256-GCM under a random 256-bit receipt key |
| Receipt key | `receipt_key_v1` in the same secure storage as the database key |
| Backup files | `.mybudgetly` files wherever the user saves or sends them, encrypted with the backup password |
| Exports (CSV, PDF) | Wherever the user sends them, **not encrypted** (they are meant to be read) |

## Attackers and threats

1. **Someone picks up the unlocked phone** (family member, colleague, thief) and opens MyBudgetly.
2. **Shoulder surfing**: someone sees balances on screen, in a screenshot, a screen recording or
   the recent-apps preview.
3. **Lost or stolen phone**: the attacker tries to read the app's files (USB debugging, a backup
   tool, forensic extraction, a rooted phone).
4. **PIN guessing** on the lock screen.
5. **A backup file falls into the wrong hands** (shared Drive folder, email, lost USB stick).
6. **A malicious or damaged backup file** is restored, trying to inject data or break the app.
7. **Data leaving the device** through the network, logs, notifications or Android cloud backup.

## Mitigations

### 1. App lock
- 6-digit PIN; trivially guessable PINs (all the same digit, ascending or descending runs) are
  refused. The PIN is compared through its PBKDF2 hash in constant time.
- Fingerprint or face unlock through Android's BiometricPrompt (`biometricOnly: true`), which
  accepts Class 3 (strong) and Class 2 (weak) biometrics. Face unlock appears only where the phone
  makes it available to apps; many phones' face unlock is Class 1 (convenience) and is offered only
  for the phone's own lock screen. Turning it on requires a successful scan. The phone's own
  screen-lock PIN is not accepted as a fallback; MyBudgetly's PIN is.
- The app locks on every cold start and after the chosen time in the background (immediately,
  30 s, 1 min, 5 min). Opening the camera, a picker, the share sheet, a save dialog or the
  fingerprint or face prompt does not count as leaving (`AwayGuard`), so the user is never locked out
  mid-task; it is the only exception.
- While locked, the app's screens are offstage, excluded from accessibility and their animations
  are stopped; only the lock screen is shown.
- **Forgot PIN** has no back door: the only way in is to erase all data and restore a backup.

### 2. Screen privacy
- **Hide balances** masks the total balance, this month's income and expense and every wallet
  balance with `RM •••••`.
- **Block screenshots** sets `FLAG_SECURE`: no screenshots, no screen recording, blank preview in
  recent apps, and the screen is hidden on non-secure displays and casting.
- With the app lock on, MyBudgetly also calls `setRecentsScreenshotEnabled(false)` (Android 13+), so
  the recent-apps preview is blank even without blocking screenshots.
- Notifications never contain amounts (Phase 4 rule). Debt reminders (1.1.0) also leave out debt
  names unless the user turns "Show debt names in notifications" on, because Android can show
  notification text on the lock screen. A tapped notification carries only a screen route
  (`/debt/3`, `/debts`, `/debts/planner`, `/bills`); `HomeShell` opens only those patterns, and the
  app lock still covers the app first.

### 3. Data at rest
- The database is encrypted with SQLCipher 4 (AES-256, per-page HMAC, PBKDF2 key derivation is
  skipped because the key is already random: a raw key is used). Without the key the file is
  indistinguishable from random data and SQLCipher reports "file is not a database".
- The key is generated with a cryptographically secure random generator and stored with
  `flutter_secure_storage`, whose encryption key lives in the Android Keystore (hardware-backed
  on most phones). The key cannot be read by other apps or extracted from a phone backup.
- Existing plaintext databases are converted on the first start of 0.9.0 by writing an encrypted
  copy (`sqlcipher_export`), swapping the files and deleting the plaintext file and its journals.
  An interrupted conversion is finished or rolled back on the next start; data is never lost.
- `allowBackup="false"` and `data_extraction_rules.xml` keep app data out of Google cloud backup
  and device-to-device transfer.
- If the key is lost while the encrypted database exists, MyBudgetly shows an explanation and lets the
  user retry or erase; it never wipes data on its own (`resetOnError: false`).

### 4. PIN guessing
- After 5 wrong PINs MyBudgetly makes the user wait 30 s, then 1, 2, 5 and 15 minutes for each further
  failure. The count and the wait are stored in secure storage, so restarting the app does not
  reset them. 10^6 PINs at this rate would take years.

### 5. Backup files
- AES-256-GCM, with the key derived from the backup password by PBKDF2-HMAC-SHA256 with 310,000
  iterations (the OWASP 2023 recommendation) and a random 16-byte salt; a random 12-byte nonce per
  file. The header (format, version, iterations, salt, nonce) is authenticated as associated data,
  so any change to any byte of the file is detected and the restore refused.
- The password must have at least 8 characters and is typed twice. It is never stored.
- The file contents (data and optional receipt photos) are only readable with the password.

### 6. Restoring
- The file is decrypted and authenticated before anything is parsed. A wrong password, a damaged
  or edited file, an unrelated file and a file from a newer MyBudgetly are refused without changing
  anything. Iteration counts outside 1,000–10,000,000 are refused (no denial-of-service through a
  huge count).
- Data is first loaded into a temporary in-memory database at the backup's schema version. Only
  known tables and columns are accepted (names are checked, never pasted into SQL), foreign keys
  are checked, and the data is migrated to the current version. Only then is everything on the
  phone replaced, in one transaction.
- Receipt file names from a backup must match `^[A-Za-z0-9_.-]{5,80}$` and cannot contain `..`, so
  a backup cannot write outside the receipts folder.
- The user sees when the backup was made and how many transactions it holds before confirming.

### 7. Financial data never leaves the device
- MyBudgetly's own code makes no network calls. Records, notes, names, receipt photos and receipt
  text are never sent anywhere. No analytics, no crash reporting, and no logging of amounts,
  notes, names or OCR text.
- Network access (Phase 10) is used by Google libraries only:
  - **Google AdMob** (free users only, after Google's consent form where the law requires one):
    banners at the end of Home and Reports, and rewarded ads the user chooses to watch. AdMob
    receives the advertising ID, IP address (approximate location) and device/app information,
    never anything from the database. Ads are never shown on data-entry screens. Premium users
    never start the SDK from the app; the library is still part of the APK.
  - **Google Play Billing** for the one Premium purchase.
  - **Google ML Kit** may send Google anonymous usage and diagnostic statistics (not images or
    text); recognition itself runs on the phone. Before Phase 10 these permissions were removed;
    they cannot be removed for ML Kit alone now that the app needs the network.
- Permissions in 1.0.0 (checked with `aapt2 dump permissions`): INTERNET, ACCESS_NETWORK_STATE,
  AD_ID and ACCESS_ADSERVICES_AD_ID / _ATTRIBUTION / _TOPICS (AdMob), BILLING, WAKE_LOCK and
  FOREGROUND_SERVICE (merged by Google libraries; the app starts no foreground service),
  POST_NOTIFICATIONS, RECEIVE_BOOT_COMPLETED, USE_BIOMETRIC, USE_FINGERPRINT, VIBRATE and
  Android's internal DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION.
- A full-screen ad, the consent form and the Play purchase sheet run inside `AwayGuard`, so the
  app lock does not lock the user out behind them. An ad link that opens a browser does leave the
  app, and the lock applies as usual.
- Backups and exports go only where the user sends them through Android's save dialog or share
  sheet. Google Drive is reached that way; MyBudgetly never signs in to Google.

### 8. Premium entitlement
- There is no server. Ownership comes from Google Play (`queryPurchases`), checked at start-up
  and on every return to the app, and cached in Keystore-protected storage so Premium works
  offline. A refund removes Premium the next time Play answers "not owned"; an offline phone keeps
  the cached answer. Purchases are acknowledged, so Play does not refund them after 3 days.
- Free-tier counters (receipt scans, PDF credits from rewarded ads) are in the same secure
  storage, outside the database, so restoring a backup or erasing data does not reset them.

## What is not protected (known limitations)

- **Premium can be unlocked on a rooted or modified phone** by editing the cached answer or
  faking Play's reply. Without a server there is no way to stop this; the cost is a lost sale,
  never anyone's data. Server-side verification (Play Developer API) can be added later if this
  becomes a real loss.
- **Free-tier counters can be reset** by clearing the app's storage (which also erases all data).

- **The encryption key is tied to the phone, not to the PIN.** It protects data on a phone whose
  files are copied (lost phone, forensics without a full exploit). It does not protect against
  malware or a root user running on the unlocked phone, which can ask the Keystore for the key
  just as MyBudgetly does. Deriving the key from the PIN would make a forgotten PIN destroy all data
  and a 6-digit PIN is easy to brute-force offline, so this was not done.
- **The app lock is a screen lock inside the app.** While MyBudgetly runs, the database is open in its
  memory. The lock stops people using the app; it is not a separate encryption layer.
- **Receipt photos are encrypted at rest (since 1.0.0)** with AES-256-GCM: `MBRC` magic and
  version (authenticated), a random 12-byte nonce per file, ciphertext and tag. The key is random,
  created on first use and kept only in the secure store; a store error is reported, never
  answered with a new key. Images are decrypted in memory to show them. Text recognition needs a
  file, so a decrypted copy is written to `receipts/.scan`, read by ML Kit and deleted at once;
  a copy left by a crash is removed at the next start. While that copy exists (a second or two)
  it is protected only by Android's app sandbox and file-based encryption. Backups hold the
  decrypted images inside the password-encrypted backup, so they restore on another phone; a
  restore encrypts them again under that phone's key. Images saved as plain files by earlier test
  builds are encrypted at the next start (the plain blocks are deleted normally; see "Deleted
  plaintext" below). The same limits as the database key apply: malware or root on the unlocked
  phone can ask the Keystore for the key.
- **Recent-apps preview on Android 12 and older** still shows the screen unless "Block
  screenshots" is on (`setRecentsScreenshotEnabled` only exists from Android 13).
- **Backup password strength is up to the user.** A short or common password can be guessed
  offline from a stolen backup file, even at 310,000 PBKDF2 iterations. The app asks for at least
  8 characters and warns that a forgotten password cannot be recovered; a long passphrase is
  best.
- **CSV and PDF exports are plain files** by design. Whoever gets one can read it.
- **Hide balances** masks the balance card and wallet balances only; transaction amounts in the
  history and reports remain visible (they are needed to use the app).
- **Deleted plaintext** from the 0.8 → 0.9 conversion is deleted normally; flash storage cannot be
  securely overwritten by an app, so remnants may exist until the phone reuses those blocks.
- A phone without a screen lock gets weaker Keystore protection; MyBudgetly cannot enforce one.
- The fingerprint or face check is done by Android; MyBudgetly trusts the result (`local_auth`), as
  all biometric apps do. Class 2 face unlock can be easier to fool (for example by a look-alike or,
  on some phones, a good photo) than a fingerprint; users who worry about this can keep the PIN
  only.

## Checks added in 1.0.1

- AdMob IDs: debug builds and `MYBUDGETLY_TEST_ADS=true` release builds contain only Google's
  test IDs; normal release builds contain the production IDs (checked in the built manifests).
  `android/admob.properties` stays gitignored.
- Ads: offline start, withdrawn consent, a rewarded ad closed early and Premium all show no ads
  and give no reward; Ad privacy choices only when UMP requires them.
- Start-up reads only the 4-byte header of each receipt file; files shorter than a sealed file
  are treated as plain and encrypted.
- No schema or backup-format change: database version 7; 1.0.0 backups restore.

## Checks added in 1.0.0

- Receipt encryption: every import is sealed (no image bytes in the file), new nonce per file,
  one key, tampering and a different key refused, a key read error never replaced, plain images
  from earlier builds read and encrypted once, scan copies removed, encrypted size recorded, and
  backup/restore re-encrypts.
- Money: parse/format/round-up round trips for all 24 currencies; interest rates keep two
  decimals in currencies without decimals; wallet balances, monthly and category totals and
  reports agree to the sen over 400 random entries.

## Checks done for 0.9.0

- Unit tests: PIN rules, PBKDF2 (RFC 7914 test vector), constant-time compare, lockout schedule,
  lock persistence, lock controller timing and the away guard.
- Encrypted database: fresh key, reuse, plaintext conversion, interrupted-conversion recovery,
  lost key, keystore failure (opens unencrypted rather than losing data).
- Backup: round trip, no plaintext in the file, new salt and nonce every time, wrong password,
  tampering with the header or body, unrelated files, newer formats, SQL injection through table or
  column names, unknown tables, broken foreign keys, restore of an older schema.
- The SQLCipher conversion SQL was run against the sqlcipher command-line tool: data, indices,
  sequences and `user_version` survive; the header is random; a wrong key is rejected.
- Merged Android permissions checked with aapt2.

Not yet checked on a real phone (owner checklist in `TASKS.md`): fingerprint prompt, the
Keystore-backed key, conversion of a real 0.8.0 database, FLAG_SECURE and the recents preview.

## Future work

- Optional extra passphrase for the database (derived key) for users who accept the risk of
  losing everything if they forget it.
- A direct Google Drive backup (Google sign-in) was not built; the system save dialog reaches
  Drive. Review this document before adding any network feature.

# Translating MyBudgetly

MyBudgetly ships in **English** and **Bahasa Melayu**. Every user-facing string lives in an ARB file
under `lib/l10n/`; Dart code is generated from them by `flutter gen-l10n`. Language, country and
currency are three separate settings: adding a language never changes amounts, currencies or
country options.

## Files

| File | What it is |
| --- | --- |
| `lib/l10n/app_en.arb` | The template. Every key, its English text, and `@key` metadata (description, placeholders). |
| `lib/l10n/app_ms.arb` | Malay text for every key. No metadata needed. |
| `lib/l10n/generated/` | Generated. Never edit. |
| `lib/features/settings/domain/app_settings.dart` | `AppLanguage`: the languages users can pick. |

## Rules for every string

- Add each new key to **every** ARB file in the same change. `test/features/region_test.dart`
  fails if a language misses a key, has an extra key, has an empty value, or drops a placeholder.
- Keep placeholders (`{amount}`, `{count}`) exactly as named in English. Plurals use ICU syntax:
  `{count, plural, =1{1 day} other{{count} days}}`.
- Never put amounts in notification text, and never hard-code a currency symbol: amounts arrive as
  already formatted placeholders (`Money.format`).
- Malaysian scheme names (ASB, Tabung Haji, EPF / KWSP, SSPN, PRS, PTPTN) are proper names. Universal
  wording has its own keys (for example `savingsSubtitleUniversal`), chosen in code by `Region`.
- Country names are `country<ISO code>` keys (`countryDE`) and are listed in
  `settings/presentation/region_settings.dart` (`countryName`).

## Adding a language

1. Copy `app_ms.arb` to `app_<code>.arb` (ISO 639-1, e.g. `app_id.arb`) and translate every value.
2. Add the language to `AppLanguage` with its code and its name in itself
   (`indonesian('id', 'Bahasa Indonesia')`). The Settings language picker lists `AppLanguage.values`;
   with more than three languages, replace its segmented button with a list.
3. Decide the device-language default in `AppLanguage.fromDeviceLocale`.
4. Check that `intl` has date data for the language (`DateFormat.localeExists('<code>')`) and that
   Flutter's Material localizations support it; otherwise dates fall back to English.
5. Run `flutter gen-l10n`, `flutter analyze` and `flutter test`. Add the language to
   `test/features/accessibility_test.dart`, which opens every screen at 200% text, and look for
   overflow: some languages are much longer than English.
6. Update the Play Store listing (`docs/PLAY_STORE.md`) and the website (`tool/build_website.py`)
   if they mention the supported languages.

## Adding a country

Countries are listed in `lib/core/region/country.dart` (`Country.all`) with their suggested currency,
number style, symbol position, template (Malaysia or universal) and whether Hari Raya is a major
holiday. Add a `country<CODE>` key to every ARB file and to `countryName`. A country never changes
stored data: it only changes which local options are offered and how numbers and dates look.

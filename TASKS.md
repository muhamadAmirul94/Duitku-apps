# Tasks

Status: `[x]` done · `[ ]` to do · `[~]` blocked / needs owner

## Phase 1 — Foundation (current)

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

## Phase 2 — Budgeting & custom categories (awaiting Phase 1 approval)
- [ ] Schema v2 migration: `budgets` table; category management fields
- [ ] Category management screen (create, edit, archive, reorder)
- [ ] Monthly category budgets and overall budget
- [ ] Budget progress on dashboard, warnings at 80% and 100%
- [ ] Tests: migration v1→v2, budget calculations, UI flows

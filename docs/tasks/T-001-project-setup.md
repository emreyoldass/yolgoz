# T-001 Flutter project setup
- Status: Needs review
- Milestone: M0
- Suggested worker: fast coder model
- Branch: task/T-001-project-setup

## Goal
Create the Flutter project skeleton matching the folder layout, with Riverpod, go_router, flutter_lints, localization (tr/en) and a placeholder home screen.

## Allowed files
- pubspec.yaml, analysis_options.yaml, lib/main.dart, lib/app/**, lib/core/**, test/**

## Acceptance criteria
- [x] App runs on Android emulator showing a placeholder screen
- [x] Folder layout matches AGENTS.md / ARCHITECTURE.md
- [x] `flutter analyze` and `flutter test` pass

## Out of scope
Map, Supabase, sensors.

## Worker report
- **What changed:**
  - Ran `flutter create --project-name yolgoz --org com.emreyoldas --platforms android,ios` (Android applicationId `com.emreyoldas.yolgoz`, launcher label `YolGöz`).
  - Expanded literal `{...}` skeleton folders into proper subdirectories matching `AGENTS.md` / `docs/ARCHITECTURE.md`.
  - Added `flutter_riverpod` (`3.5.0`), `go_router` (`18.2.0`), `intl` (`0.20.3`), `flutter_localizations`, and enabled `strict-casts`, `strict-inference`, `strict-raw-types` in `analysis_options.yaml`.
  - Implemented `YolGozApp`, `LocaleController` (`tr` default, `en` secondary), `appRouterProvider`, Material 3 light/dark `AppTheme`, localized `HomePlaceholderScreen` with zero hardcoded strings, `AppConfig`, and typed `Failure` hierarchy in `lib/core/errors/failure.dart`.
  - Added `.vscode/launch.json` and `l10n.yaml` (`nullable-getter: false`).
- **Files touched:** `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `l10n.yaml`, `.gitignore`, `.vscode/launch.json`, `android/**`, `ios/**`, `lib/main.dart`, `lib/app/**`, `lib/core/config/app_config.dart`, `lib/core/errors/failure.dart`, `test/app/app_test.dart`, `test/core/errors/failure_test.dart`.
- **Tests added & verified:**
  - `test/app/app_test.dart` (default Turkish rendering + TR/EN toggle)
  - `test/core/errors/failure_test.dart` (typed failure message and cause preservation)
  - Verified `dart format`, `flutter analyze` (0 issues), `flutter test` (3/3 passed), `flutter build apk --debug`, and launched on `phone_2` Android emulator.
- **Known limits:** No git remote configured yet, so branch `task/T-001-project-setup` is committed locally only.

## Chief review
(pending)

# T-017 Settings screen, KVKK privacy notice, and "Delete my data" action
- Status: Done
- Milestone: M4
- Suggested worker: fast/cheap worker (UI + repo wiring)
- Branch: task/T-017-kvkk-settings
- Depends on: T-003/T-013 (`delete_my_reports()` RPC), T-007 (`SqfliteReportQueue`)

## Goal
Add a clean Settings & Privacy screen reachable from a gear icon in `MapScreen`'s AppBar, containing the localized KVKK privacy notice, a proximity-alerts toggle, and a confirmed "Delete my data" action that erases all server-side data for this anonymous device (`delete_my_reports()` RPC) and clears any local pending reports.

## Context / links
- `.agents/rules/05-security-privacy.md` (in-app KVKK privacy notice + "delete my data" action)
- `supabase/migrations/0003_smart_data.sql` (`delete_my_reports()` deletes caller's `reports` and `hazard_votes`)
- `lib/app/router/app_router.dart`, `lib/features/map/presentation/map_screen.dart`

## Allowed files (only these may change)
- `lib/features/settings/**` (new)
- `lib/app/router/app_router.dart` (add `/settings` route)
- `lib/features/map/presentation/map_screen.dart` (only to add Settings gear icon button in AppBar)
- `lib/features/report/data/sqflite_report_queue.dart` (only to add `clearAll()` method if needed)
- `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
- `test/features/settings/**` (new)

## Acceptance criteria
- [x] `settings/domain` (pure Dart): `PrivacyRepository` interface (`Future<DeleteDataResult> deleteMyData()`).
- [x] `settings/data`: `SupabasePrivacyRepository` calls `rpc('delete_my_reports')` (when backend available) AND clears local pending rows in `SqfliteReportQueue`; maps errors to typed `Failure`s.
- [x] `settings/presentation`: `SettingsScreen` reachable via `/settings` from a localized gear icon button (`Icons.settings_outlined`) in `MapScreen`'s AppBar.
- [x] Includes:
  - Proximity alerts on/off switch (persisted in `shared_preferences` under `'yolgoz_proximity_alerts_enabled'`, default `true`).
  - Localized TR/EN **KVKK & Gizlilik** section clearly stating: anonymous device ID only (no name/email/phone), discrete hazard events only (no route history), 180-day server report retention, 7-day local queue limit.
  - **"Verilerimi Sil"** / **"Delete My Data"** destructive button with confirmation dialog, loading state, and non-blocking success/error feedback.
- [x] Unit & widget tests with fakes cover: navigation to `/settings`, KVKK copy in TR/EN, alerts toggle persistence, delete-my-data confirm/cancel + success/error flows.
- [x] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- Account sign-in/email linking, release signing / Play Store metadata (M5).

## Questions for Chief

## Worker report
- **What changed**:
  - Added `SqfliteReportQueue.clearAll()` to delete all rows from `pending_reports`.
  - Added pure-Dart `PrivacyRepository` & sealed `DeleteDataResult` (`DeleteDataSuccess` / `DeleteDataFailure`) in `lib/features/settings/domain/privacy_repository.dart`.
  - Implemented `SupabasePrivacyRepository` in `lib/features/settings/data/supabase_privacy_repository.dart` with injectable RPC/queue/auth callbacks, invoking `rpc('delete_my_reports')` when online, clearing local queue rows, and mapping errors to `AuthFailure`, `NetworkFailure`, `BackendUnavailableFailure`, `StorageFailure`, and `UnexpectedFailure`.
  - Added Riverpod providers (`privacyRepositoryProvider`, `settingsAlertsEnabledProvider` persisted under `'yolgoz_proximity_alerts_enabled'` with default `true` and graceful fallback, and `deleteMyDataControllerProvider`) in `lib/features/settings/presentation/settings_providers.dart`.
  - Implemented Material 3 `SettingsScreen` in `lib/features/settings/presentation/settings_screen.dart` with proximity alerts `SwitchListTile`, localized TR/EN KVKK privacy notice card, and destructive "Delete my data" button with confirmation `AlertDialog`, loading indicator, and non-blocking `SnackBar` feedback.
  - Wired `/settings` in `lib/app/router/app_router.dart` and added localized `Icons.settings_outlined` `IconButton` in `MapScreen`'s `AppBar.actions`.
  - Added TR/EN strings to `app_tr.arb` and `app_en.arb` and ran `flutter gen-l10n`.
- **Files touched**:
  - `lib/features/settings/domain/privacy_repository.dart` (new)
  - `lib/features/settings/data/supabase_privacy_repository.dart` (new)
  - `lib/features/settings/presentation/settings_providers.dart` (new)
  - `lib/features/settings/presentation/settings_screen.dart` (new)
  - `lib/app/router/app_router.dart`
  - `lib/features/map/presentation/map_screen.dart`
  - `lib/features/report/data/sqflite_report_queue.dart`
  - `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
  - `test/features/settings/data/supabase_privacy_repository_test.dart` (new)
  - `test/features/settings/presentation/settings_screen_test.dart` (new)
  - `docs/tasks/T-017-kvkk-settings.md`
- **Tests added & verification**:
  - Added 20 tests (12 repository/SQLite unit tests + 8 widget tests).
  - `flutter gen-l10n`: passed.
  - `dart format lib test`: 0 diffs.
  - `flutter analyze`: 0 issues.
  - `flutter test`: 185/185 tests passed.
- **Known limits**:
  - Proximity alerts toggle persists the user preference in `SharedPreferences`; the proximity alerting engine itself is outside T-017 scope.

## Chief review
- Decision: **Done** (approved for merge).
- Checked scope (allowed files only), pure-Dart `PrivacyRepository`/`DeleteDataResult`, `SupabasePrivacyRepository` calling `rpc('delete_my_reports')` + clearing `SqfliteReportQueue.clearAll()` with typed `Failure` mapping, Material 3 `SettingsScreen` at `/settings` with proximity alerts toggle, TR/EN KVKK notice, and confirmed destructive "Verilerimi Sil" action. Rebased onto `main` after T-016 with regenerated l10n and all 203/203 tests passing.

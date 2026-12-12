# T-017 Settings screen, KVKK privacy notice, and "Delete my data" action
- Status: Backlog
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
- [ ] `settings/domain` (pure Dart): `PrivacyRepository` interface (`Future<DeleteDataResult> deleteMyData()`).
- [ ] `settings/data`: `SupabasePrivacyRepository` calls `rpc('delete_my_reports')` (when backend available) AND clears local pending rows in `SqfliteReportQueue`; maps errors to typed `Failure`s.
- [ ] `settings/presentation`: `SettingsScreen` reachable via `/settings` from a localized gear icon button (`Icons.settings_outlined`) in `MapScreen`'s AppBar.
- [ ] Includes:
  - Proximity alerts on/off switch (persisted in `shared_preferences` under `'yolgoz_proximity_alerts_enabled'`, default `true`).
  - Localized TR/EN **KVKK & Gizlilik** section clearly stating: anonymous device ID only (no name/email/phone), discrete hazard events only (no route history), 180-day server report retention, 7-day local queue limit.
  - **"Verilerimi Sil"** / **"Delete My Data"** destructive button with confirmation dialog, loading state, and non-blocking success/error feedback.
- [ ] Unit & widget tests with fakes cover: navigation to `/settings`, KVKK copy in TR/EN, alerts toggle persistence, delete-my-data confirm/cancel + success/error flows.
- [ ] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- Account sign-in/email linking, release signing / Play Store metadata (M5).

## Questions for Chief

## Worker report

## Chief review

# T-014 Road-sign hazard icons and passive-until-5-confirmations display
- Status: Done
- Milestone: M3
- Suggested worker: strong coder worker
- Branch: task/T-014-road-sign-markers
- Depends on: T-006 (hazards display), T-013 (SQL schema)

## Goal
Replace the basic map markers with clear Turkish triangular road-sign icons for **pothole (çukur levhası)** and **speed bump (tümsek levhası)**, and display `unconfirmed` hazards (`unique_devices < 5`) as visible-but-passive (dimmed) markers that become full-contrast `active` road signs once 5 unique devices confirm the same spot.

## Context / links
- `docs/DECISIONS.md` (2026-12-12 5-device confirmation rule)
- `lib/features/hazards/**`, `lib/features/map/presentation/map_view_builder.dart`
- `assets/icons/**`

## Allowed files (only these may change)
- `assets/icons/**`
- `lib/features/hazards/**`
- `lib/features/map/presentation/map_view_builder.dart`
- `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
- `test/features/hazards/**`, `test/features/map/**`

## Acceptance criteria
- [x] Crisp 1x/2x/3x triangular red-bordered road-sign PNG assets for `hazard_pothole.png` (çukur levhası) and `hazard_bump.png` (tümsek levhası).
- [x] `HazardStatus` includes `unconfirmed`, `active`, and `possiblyFixed`. `Hazard` includes `uniqueDevices` (default `1`) and `confirmationTarget = 5` helper (`isConfirmed => status == HazardStatus.active`).
- [x] `SupabaseHazardRepository` parses `status: 'unconfirmed'` and `unique_devices` (defaulting safely to `1` if absent during rollout).
- [x] `symbolOptionsForHazard`: `active` hazards render at full opacity (`1.0`, higher `zIndex`), while `unconfirmed` (passive) and `possiblyFixed` hazards render visible but dimmed (`0.45` opacity, lower `zIndex`).
- [x] `HazardDetailSheet` shows localized status `"Onay bekliyor (X/5)"` / `"Pending confirmation (X/5)"` for `unconfirmed`, `"Onaylı (Aktif)"` / `"Confirmed (Active)"` for `active`, and `"Onarılmış olabilir"` for `possiblyFixed`, with progress bar reflecting confirmation progress for unconfirmed hazards.
- [x] Unit and widget tests cover `unconfirmed` parsing, passive vs active marker opacity/zIndex, and TR/EN detail sheet copy.
- [x] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- Voting buttons ("Hâlâ orada" / "Onarıldı") in `HazardDetailSheet` (T-015).

## Questions for Chief

## Worker report
- **Goal**: Replaced basic hazard markers with anti-aliased Turkish triangular red-bordered road-sign PNGs (`hazard_pothole.png`, `hazard_bump.png` at 1x/2x/3x) and implemented passive-until-5-confirmations (`unconfirmed`) domain, repository parsing, map marker styling, and localized TR/EN detail sheet UI.
- **What changed**:
  - Generated 6 supersampled anti-aliased PNG road-sign icons (`40x40`, `80x80`, `120x120`) in `assets/icons/`, `assets/icons/2.0x/`, and `assets/icons/3.0x/`.
  - Added `HazardStatus.unconfirmed` and extended `Hazard` with `uniqueDevices` (default `1`), `confirmationTarget = 5`, `isConfirmed`, and updated `==`, `hashCode`, and redacted `toString()`.
  - Updated `SupabaseHazardRepository` to parse `'unconfirmed'` and `unique_devices` with safe fallback to `1` when missing/null/non-positive.
  - Updated `symbolOptionsForHazard` so `active` hazards use `iconOpacity: 1.0`, `zIndex: 2` while `unconfirmed` and `possiblyFixed` use `iconOpacity: 0.45`, `zIndex: 1`.
  - Updated `HazardDetailSheet` and TR/EN ARB files with localized `unconfirmed` badge (`Onay bekliyor (X/5)` / `Pending confirmation (X/5)`), `active` badge (`Onaylı (Aktif)` / `Confirmed (Active)`), dimmed icon (`0.55`), confirmation progress bar, and localized hint.
- **Files touched**:
  - `assets/icons/hazard_pothole.png`, `assets/icons/hazard_bump.png`, `assets/icons/2.0x/*`, `assets/icons/3.0x/*`
  - `lib/features/hazards/domain/hazard_status.dart`, `lib/features/hazards/domain/hazard.dart`
  - `lib/features/hazards/data/supabase_hazard_repository.dart`
  - `lib/features/hazards/presentation/hazard_detail_sheet.dart`
  - `lib/features/map/presentation/map_view_builder.dart`
  - `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/*`
  - `test/features/hazards/domain/hazard_test.dart`, `test/features/hazards/data/supabase_hazard_repository_test.dart`, `test/features/hazards/presentation/hazard_detail_sheet_test.dart`, `test/features/map/presentation/map_view_builder_test.dart`, `test/features/map/presentation/map_hazards_integration_test.dart`
  - `docs/tasks/T-014-road-sign-markers.md`
- **Verification**:
  - `flutter gen-l10n`: passed
  - `dart format --output=none --set-exit-if-changed lib test`: 0 changes
  - `flutter analyze`: 0 issues
  - `flutter test`: 155/155 passed
- **Known limits**: None.

## Chief review
- Decision: **Done** (approved for merge).
- Visually verified crisp 4x-supersampled Turkish triangular red-bordered road-sign PNGs (`hazard_pothole.png`, `hazard_bump.png` at 1x/2x/3x), checked `HazardStatus.unconfirmed` + `uniqueDevices` parsing with safe fallback, passive dimmed (`0.45`) vs active full (`1.0`) marker rendering, localized `"Onay bekliyor (X/5)"` / `"Onaylı (Aktif)"` detail sheet, `dart format` (0 changed), `flutter gen-l10n` (0 diff), `flutter analyze` (0 issues), and `flutter test` (155/155 passed).

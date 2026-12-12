# T-014 Road-sign hazard icons and passive-until-5-confirmations display
- Status: Backlog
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
- [ ] Crisp 1x/2x/3x triangular red-bordered road-sign PNG assets for `hazard_pothole.png` (çukur levhası) and `hazard_bump.png` (tümsek levhası).
- [ ] `HazardStatus` includes `unconfirmed`, `active`, and `possiblyFixed`. `Hazard` includes `uniqueDevices` (default `1`) and `confirmationTarget = 5` helper (`isConfirmed => status == HazardStatus.active`).
- [ ] `SupabaseHazardRepository` parses `status: 'unconfirmed'` and `unique_devices` (defaulting safely to `1` if absent during rollout).
- [ ] `symbolOptionsForHazard`: `active` hazards render at full opacity (`1.0`, higher `zIndex`), while `unconfirmed` (passive) and `possiblyFixed` hazards render visible but dimmed (`0.45` opacity, lower `zIndex`).
- [ ] `HazardDetailSheet` shows localized status `"Onay bekliyor (X/5)"` / `"Pending confirmation (X/5)"` for `unconfirmed`, `"Onaylı (Aktif)"` / `"Confirmed (Active)"` for `active`, and `"Onarılmış olabilir"` for `possiblyFixed`, with progress bar reflecting confirmation progress for unconfirmed hazards.
- [ ] Unit and widget tests cover `unconfirmed` parsing, passive vs active marker opacity/zIndex, and TR/EN detail sheet copy.
- [ ] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- Voting buttons ("Hâlâ orada" / "Onarıldı") in `HazardDetailSheet` (T-015).

## Questions for Chief

## Worker report

## Chief review

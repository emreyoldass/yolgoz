# T-024 Hazard severity level (mild / moderate / severe)
- Status: Backlog
- Milestone: M6
- Suggested worker: fast/cheap worker (domain + UI)
- Branch: task/T-024-hazard-severity
- Depends on: T-014 (road-sign detail sheet)

## Goal
Classify and display road hazard severity (**Hafif / Orta / Derin**; EN: **Mild / Moderate / Severe**) in `HazardDetailSheet` using the hazard's confidence and optional sensor impact magnitude so drivers immediately see high-risk potholes.

## Context / links
- `lib/features/hazards/domain/hazard.dart`
- `lib/features/hazards/data/supabase_hazard_repository.dart`
- `lib/features/hazards/presentation/hazard_detail_sheet.dart`

## Allowed files (only these may change)
- `lib/features/hazards/domain/hazard_severity.dart` (new)
- `lib/features/hazards/domain/hazard.dart`
- `lib/features/hazards/data/supabase_hazard_repository.dart`
- `lib/features/hazards/presentation/hazard_detail_sheet.dart`
- `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
- `test/features/hazards/**`

## Acceptance criteria
- [ ] Pure-Dart `HazardSeverity` enum (`mild`, `moderate`, `severe`) with pure deterministic classifier `HazardSeverity.fromMetrics({double? maxMagnitude, required double confidence})` (when `maxMagnitude` is provided: `< 9.0` -> `mild`, `9.0..13.99` -> `moderate`, `>= 14.0` -> `severe`; fallback from `confidence`: `< 0.4` -> `mild`, `0.4..0.79` -> `moderate`, `>= 0.8` -> `severe`).
- [ ] `Hazard` adds optional `final double? maxMagnitude;` (default `null`, backwards-compatible) and getter `HazardSeverity get severity`.
- [ ] `SupabaseHazardRepository` parses optional `max_magnitude` defensively (null-safe if absent on backend).
- [ ] `HazardDetailSheet` shows a compact, color-coded localized severity chip (**Hafif / Orta / Derin**; EN: **Mild / Moderate / Severe**) next to the status badge.
- [ ] Unit and widget tests verify severity thresholds (with and without `maxMagnitude`), defensive parsing, and TR/EN chip rendering.
- [ ] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- SQL migration changes (backend can optionally return `max_magnitude` later without breaking client).

## Questions for Chief

## Worker report

## Chief review

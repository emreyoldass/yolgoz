# T-024 Hazard severity level (mild / moderate / severe)
- Status: Done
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
- [x] Pure-Dart `HazardSeverity` enum (`mild`, `moderate`, `severe`) with pure deterministic classifier `HazardSeverity.fromMetrics({double? maxMagnitude, required double confidence})` (when `maxMagnitude` is provided: `< 9.0` -> `mild`, `9.0..13.99` -> `moderate`, `>= 14.0` -> `severe`; fallback from `confidence`: `< 0.4` -> `mild`, `0.4..0.79` -> `moderate`, `>= 0.8` -> `severe`).
- [x] `Hazard` adds optional `final double? maxMagnitude;` (default `null`, backwards-compatible) and getter `HazardSeverity get severity`.
- [x] `SupabaseHazardRepository` parses optional `max_magnitude` defensively (null-safe if absent on backend).
- [x] `HazardDetailSheet` shows a compact, color-coded localized severity chip (**Hafif / Orta / Derin**; EN: **Mild / Moderate / Severe**) next to the status badge.
- [x] Unit and widget tests verify severity thresholds (with and without `maxMagnitude`), defensive parsing, and TR/EN chip rendering.
- [x] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- SQL migration changes (backend can optionally return `max_magnitude` later without breaking client).

## Questions for Chief

## Worker report
- **Goal & scope**: Classify road hazards into `mild` / `moderate` / `severe` using optional sensor `maxMagnitude` with `confidence` fallback, parse optional `max_magnitude` defensively in `SupabaseHazardRepository`, and render a localized color-coded severity chip in `HazardDetailSheet` strictly within the allowed files.
- **What changed**:
  - Added pure-Dart `HazardSeverity` enum and `HazardSeverity.fromMetrics({double? maxMagnitude, required double confidence})` in `lib/features/hazards/domain/hazard_severity.dart`.
  - Added optional `maxMagnitude` field, `severity` getter, and updated `==`, `hashCode`, and `toString()` (keeping coordinates redacted) on `Hazard` in `lib/features/hazards/domain/hazard.dart`.
  - Parsed optional `max_magnitude` defensively (finite non-negative `num` -> `double`, else `null`) in `SupabaseHazardRepository._parseRow`.
  - Added `hazardSeverityMild` / `hazardSeverityModerate` / `hazardSeveritySevere` strings to `app_tr.arb` (`Hafif` / `Orta` / `Derin`) and `app_en.arb` (`Mild` / `Moderate` / `Severe`) and regenerated `lib/app/l10n/generated/**`.
  - Updated `HazardDetailSheet` to render a compact, color-coded severity chip (`Key('hazard_severity_chip')`, with warning icon for `severe`) in a `Wrap` next to the status badge.
- **Files touched**:
  - `lib/features/hazards/domain/hazard_severity.dart` (new)
  - `lib/features/hazards/domain/hazard.dart`
  - `lib/features/hazards/data/supabase_hazard_repository.dart`
  - `lib/features/hazards/presentation/hazard_detail_sheet.dart`
  - `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
  - `test/features/hazards/domain/hazard_severity_test.dart` (new)
  - `test/features/hazards/domain/hazard_test.dart`
  - `test/features/hazards/data/supabase_hazard_repository_test.dart`
  - `test/features/hazards/presentation/hazard_detail_sheet_test.dart`
  - `docs/tasks/T-024-hazard-severity.md`
- **Tests added & verification**:
  - Added 4 unit tests in `hazard_severity_test.dart`, 1 unit test in `hazard_test.dart`, 1 unit test in `supabase_hazard_repository_test.dart`, and 1 widget test in `hazard_detail_sheet_test.dart` (7 new tests).
  - `flutter gen-l10n`, `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze` (0 issues), and `flutter test` (232 passed) all pass.
- **Known limits**: Backend `nearby_hazards` RPC does not yet return `max_magnitude`; until added in a future SQL migration, severity falls back cleanly to `confidence`.

## Chief review
- Decision: **Done** (approved for merge).
- Checked scope (allowed files only), pure-Dart `HazardSeverity` (`mild`/`moderate`/`severe`) with deterministic `fromMetrics` thresholds and safe fallback, defensive `max_magnitude` parsing in `SupabaseHazardRepository`, color-coded TR/EN severity chip (`Hafif`/`Orta`/`Derin`) in `HazardDetailSheet`, `flutter gen-l10n` (0 diff), `dart format` (0 changed), `flutter analyze` (0 issues), and passing hazards tests.

# T-015 Community confirmation UI ("Hâlâ orada" / "Onarıldı")
- Status: Done
- Milestone: M3
- Suggested worker: fast/cheap worker (UI + repo wiring)
- Branch: task/T-015-hazard-voting-ui
- Depends on: T-013 (vote_hazard RPC), T-014 (updated HazardDetailSheet)

## Goal
Allow users to confirm whether a displayed road hazard is still present or has been repaired right from `HazardDetailSheet`, calling the `vote_hazard` RPC and refreshing the map state cleanly.

## Context / links
- `supabase/migrations/0003_smart_data.sql` (`vote_hazard(p_hazard_id, p_verdict)`)
- `lib/features/hazards/**`

## Allowed files (only these may change)
- `lib/features/hazards/**`
- `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`
- `test/features/hazards/**`
- `test/features/map/presentation/map_hazards_integration_test.dart` (only to add `vote` stub to `_FakeHazardRepository`)

## Acceptance criteria
- [x] `HazardRepository` adds `vote(String hazardId, HazardVerdict verdict)` (`stillThere`, `fixed`); `SupabaseHazardRepository` calls `rpc('vote_hazard', ...)` and maps errors to typed `Failure`s.
- [x] `HazardDetailSheet` displays two clear localized buttons: **"Hâlâ orada"** and **"Onarıldı"** (disabled when backend is offline or submitting), showing non-blocking confirmation feedback.
- [x] Voting invalidates/refreshes the nearby hazards cache so status changes reflect promptly.
- [x] Unit and widget tests with fakes cover both votes, offline disabled state, error handling, and TR/EN strings.
- [x] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- Proximity warnings (M4), KVKK / delete-my-data UI (M4).

## Questions for Chief

## Worker report
- **Goal / scope:** Added community confirmation voting ("Hâlâ orada" / "Onarıldı") from `HazardDetailSheet` wired to the Supabase `vote_hazard` RPC with cache invalidation and map refresh, strictly inside Allowed files.
- **What changed:**
  - `lib/features/hazards/domain/hazard_verdict.dart`: Added pure-Dart `HazardVerdict` enum (`stillThere('still_there')`, `fixed('fixed')`).
  - `lib/features/hazards/domain/hazard_repository.dart`: Added `HazardVoteResult` (`HazardVoteSuccess` / `HazardVoteFailure`) and `vote(String hazardId, HazardVerdict verdict)` to `HazardRepository`.
  - `lib/features/hazards/data/supabase_hazard_repository.dart`: Implemented `vote(...)` calling `rpc('vote_hazard', params: {'p_hazard_id': ..., 'p_verdict': ...})`, parsing `'unconfirmed'`, `'active'`, `'possibly_fixed'`, and `'fixed'` (`null`), and mapping PostgREST/network/auth/validation/unexpected errors to typed `Failure`s.
  - `lib/features/hazards/data/unavailable_hazard_repository.dart`: Implemented `vote(...)` returning `HazardVoteFailure(BackendUnavailableFailure)`.
  - `lib/features/hazards/presentation/hazards_providers.dart`: Added `HazardsController.voteHazard(...)` which calls `_repository.vote(...)`, clears `_cache`, immediately removes fixed hazards or updates status in `state.hazards`, and triggers an immediate viewport refresh.
  - `lib/features/hazards/presentation/hazard_detail_sheet.dart`: Converted to `ConsumerStatefulWidget`, added localized **"Hâlâ orada"** and **"Onarıldı"** buttons (disabled when offline or submitting), inline status update, offline hint, and non-blocking inline confirmation/error feedback banner.
  - `lib/app/l10n/app_tr.arb`, `lib/app/l10n/app_en.arb`, `lib/app/l10n/generated/**`: Added TR/EN voting & feedback strings and regenerated l10n outputs.
  - `test/features/hazards/data/supabase_hazard_repository_test.dart`, `test/features/hazards/presentation/hazards_controller_test.dart`, `test/features/hazards/presentation/hazard_detail_sheet_test.dart`: Added 10 new unit & widget tests covering both votes, status mapping, error mapping, cache invalidation/refresh, offline disabled state, submitting state, and TR/EN strings.
  - `test/features/map/presentation/map_hazards_integration_test.dart`: Added `vote` stub to `_FakeHazardRepository` (per Chief Option A approval).
- **Verification:** `flutter gen-l10n` OK, `dart format --output=none --set-exit-if-changed lib test` (0 changed), `flutter analyze` (0 issues), `flutter test` (165/165 passed).
- **Known limits:** None.

## Chief review
- Decision: **Done** (approved for merge).
- Checked scope (allowed files only, including Chief-approved `_FakeHazardRepository.vote` stub), pure-Dart `HazardVerdict`/`HazardVoteResult`, `SupabaseHazardRepository.vote` RPC + typed `Failure` mapping, `HazardsController.voteHazard` cache invalidation + immediate viewport refresh/removal, localized **"Hâlâ orada"** / **"Onarıldı"** buttons with offline/submitting guards and inline feedback, `dart format` (0 changed), `flutter gen-l10n` (0 diff), `flutter analyze` (0 issues), and `flutter test` (165/165 passed).

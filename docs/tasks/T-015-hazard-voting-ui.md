# T-015 Community confirmation UI ("Hâlâ orada" / "Onarıldı")
- Status: Backlog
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

## Acceptance criteria
- [ ] `HazardRepository` adds `vote(String hazardId, HazardVerdict verdict)` (`stillThere`, `fixed`); `SupabaseHazardRepository` calls `rpc('vote_hazard', ...)` and maps errors to typed `Failure`s.
- [ ] `HazardDetailSheet` displays two clear localized buttons: **"Hâlâ orada"** and **"Onarıldı"** (disabled when backend is offline or submitting), showing non-blocking confirmation feedback.
- [ ] Voting invalidates/refreshes the nearby hazards cache so status changes reflect promptly.
- [ ] Unit and widget tests with fakes cover both votes, offline disabled state, error handling, and TR/EN strings.
- [ ] `flutter gen-l10n`, `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- Proximity warnings (M4), KVKK / delete-my-data UI (M4).

## Questions for Chief

## Worker report

## Chief review

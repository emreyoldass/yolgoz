# T-007 Report domain, offline queue, and sync
- Status: Backlog
- Milestone: M1
- Suggested worker: strong coder worker
- Branch: task/T-007-report-queue
- Depends on: T-004 (Supabase client, device id). Can run in parallel with T-005 and T-006.

## Goal
Build the offline-first report pipeline that manual reports (T-008) and, later, sensor detection (M2) share. A `Report` goes into a local SQLite queue right away. A sync service uploads pending reports to `public.reports` when the backend is reachable.

## Context / links
- `docs/ARCHITECTURE.md`, data flow steps 1 and 2
- `.agents/rules/01-architecture.md` (offline first; detection talks through a repository and a local queue)
- `.agents/rules/05-security-privacy.md` (discrete events only, no traces)
- Decision 2026-12-09: local queue uses `sqflite` (see `docs/DECISIONS.md`)

## Dependencies to add (only these)
- `sqflite`, `path`
- dev: `sqflite_common_ffi` (for tests on the desktop VM)

## Allowed files (only these may change)
- `pubspec.yaml`, `pubspec.lock`
- `lib/features/report/domain/**`, `lib/features/report/data/**`
- `lib/core/errors/failure.dart` (add new failure types only)
- `test/features/report/**`

## Acceptance criteria
- [ ] `report/domain`: immutable `Report` (`localId`, `HazardType`, `ReportSource {sensor, manual}`, `LatLngPoint`, optional `magnitude`, optional `speedKmh`, `createdAt`), a `ReportRepository` interface (`enqueue`, `pendingCount`, `syncPending`), and an `EnqueueReport` use case. Pure Dart. Reuse `HazardType` from `hazards/domain` (if T-006 has not landed yet, create it there with the same shape and note it in the report).
- [ ] `report/data`: `SqfliteReportQueue` (single table, no location history beyond pending rows; a row is deleted once uploaded) and `SupabaseReportRemote` (insert with `device_id = auth.uid()`).
- [ ] `ReportSyncService`: syncs on app start, after each enqueue, and retries with exponential backoff (max 5 min). It uploads in batches of up to 50. Server rejections from the rate limit or check constraints are dropped and counted, not retried forever.
- [ ] Pending rows older than 7 days are discarded (stale data has no value, and it limits stored locations).
- [ ] Unit tests use the in-memory ffi database and a fake remote. They cover: enqueue then sync deletes the row; network failure keeps the row and schedules a retry; rejection drops the row; 7-day purge.
- [ ] `flutter analyze` and `flutter test` pass.

## Out of scope
- Any UI (T-008), sensor input (M2), background isolate/service (M2).

## Questions for Chief

## Worker report

## Chief review

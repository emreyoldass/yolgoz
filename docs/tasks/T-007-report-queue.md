# T-007 Report domain, offline queue, and sync
- Status: Done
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
- [x] `report/domain`: immutable `Report` (`localId`, `HazardType`, `ReportSource {sensor, manual}`, `LatLngPoint`, optional `magnitude`, optional `speedKmh`, `createdAt`), a `ReportRepository` interface (`enqueue`, `pendingCount`, `syncPending`), and an `EnqueueReport` use case. Pure Dart. Reuse `HazardType` from `hazards/domain` (if T-006 has not landed yet, create it there with the same shape and note it in the report).
- [x] `report/data`: `SqfliteReportQueue` (single table, no location history beyond pending rows; a row is deleted once uploaded) and `SupabaseReportRemote` (insert with `device_id = auth.uid()`).
- [x] `ReportSyncService`: syncs on app start, after each enqueue, and retries with exponential backoff (max 5 min). It uploads in batches of up to 50. Server rejections from the rate limit or check constraints are dropped and counted, not retried forever.
- [x] Pending rows older than 7 days are discarded (stale data has no value, and it limits stored locations).
- [x] Unit tests use the in-memory ffi database and a fake remote. They cover: enqueue then sync deletes the row; network failure keeps the row and schedules a retry; rejection drops the row; 7-day purge.
- [x] `flutter analyze` and `flutter test` pass.

## Out of scope
- Any UI (T-008), sensor input (M2), background isolate/service (M2).

## Questions for Chief

## Worker report
- **Start-task summary:** Goal: build the offline-first report domain, local SQLite queue (`sqflite`), Supabase remote uploader, and `ReportSyncService` with exponential backoff and 7-day purge. Allowed files: `pubspec.yaml`, `pubspec.lock`, `lib/features/report/domain/**`, `lib/features/report/data/**`, `lib/core/errors/failure.dart`, `lib/features/hazards/domain/hazard_type.dart` (since T-006 has not landed yet), `test/features/report/**`, `docs/tasks/T-007-report-queue.md`. Acceptance criteria: pure-Dart domain (`Report`, `HazardType`, `ReportSource`, `ReportRepository`, `EnqueueReport`), `SqfliteReportQueue` (delete on upload/undo, 7-day purge), `SupabaseReportRemote` (WKT `POINT(lng lat)`, no `.select()`, drop `P0001`/`23514` rejections), `ReportSyncService` (batches of <= 50, startup + post-enqueue + max-5-min exponential backoff), Riverpod wiring, in-memory ffi + fake-remote unit tests, clean `flutter analyze` and `flutter test`.
- **What changed:**
  - Added dependencies `sqflite` (`^2.4.6`), `path` (`^1.9.1`), and dev dependency `sqflite_common_ffi` (`^2.4.7`) to `pubspec.yaml` / `pubspec.lock`.
  - Added `ServerRejectionFailure` (`code`) to `lib/core/errors/failure.dart`.
  - Created `HazardType` (`pothole`, `bump`) in `lib/features/hazards/domain/hazard_type.dart` since T-006 has not landed yet (pure Dart, same shape expected by T-006).
  - Created pure Dart report domain in `lib/features/report/domain/`:
    - `ReportSource` (`sensor`, `manual`), `Report` (immutable, `double latitude` & `double longitude` with `-90..90`/`-180..180` + non-negative `magnitude` + `0..250` `speedKmh` validation, privacy-redacted `toString()` omitting coordinates — note `LatLngPoint` is in flight on T-005 and can be unified in T-008 if desired), `ReportResult<T>` (`ReportSuccess`, `ReportError` with optional `partialValue`) & `ReportSyncSummary`, `ReportRepository` (`enqueue`, `remove(String localId)` for T-008's 5s Undo snackbar, `pendingCount`, `syncPending`), and `EnqueueReport` use case (UUID v4 `localId` + UTC timestamp + validation + post-enqueue sync callback).
  - Created data layer in `lib/features/report/data/`:
    - `SqfliteReportQueue`: single `pending_reports` table, FIFO `peekBatch`, `remove`, `removeBatch`, `pendingCount`, `purgeOlderThan` (7-day purge), no location history retained.
    - `ReportRemote` & `SupabaseReportRemote`: inserts into `public.reports` with `device_id`, `type`, `source`, `geom: 'POINT($longitude $latitude)'`, optional `magnitude`, optional `speed_kmh` without `.select()`; maps `P0001`/`23514` to `ServerRejectionFailure`, auth/RLS codes to `AuthFailure`, and transient network/5xx errors to `NetworkFailure`.
    - `ReportRepositoryImpl`: enforces 7-day purge on every sync (even offline), coalesces concurrent sync calls, uploads batches of up to 50, isolates per-row rejections when a batch hits `ServerRejectionFailure`, recovers missing `deviceId` via `ensureSignedIn`, and never throws across boundaries.
    - `ReportSyncService` & `ReportSyncState`: syncs on `start()`, after each `onReportEnqueued()`, and retries transient failures with exponential backoff (`5s -> 10s -> 20s -> 40s -> 80s -> 160s -> 300s` max 5 min); drops and counts `P0001`/`23514` rejections without retrying.
    - `report_providers.dart`: Riverpod providers (`reportQueueProvider`, `reportRemoteProvider`, `reportRepositoryProvider`, `reportSyncServiceProvider`, `reportSyncStateProvider`, `enqueueReportProvider`) wired with `supabaseClientProvider`, `authRepositoryProvider`, and `deviceIdProvider` (listening for `null -> uid` recovery).
- **Files touched:**
  - `pubspec.yaml`, `pubspec.lock`
  - `lib/core/errors/failure.dart`
  - `lib/features/hazards/domain/hazard_type.dart`
  - `lib/features/report/domain/enqueue_report.dart`, `lib/features/report/domain/report.dart`, `lib/features/report/domain/report_repository.dart`, `lib/features/report/domain/report_result.dart`, `lib/features/report/domain/report_source.dart`
  - `lib/features/report/data/report_providers.dart`, `lib/features/report/data/report_remote.dart`, `lib/features/report/data/report_repository_impl.dart`, `lib/features/report/data/report_sync_service.dart`, `lib/features/report/data/sqflite_report_queue.dart`, `lib/features/report/data/supabase_report_remote.dart`
  - `test/features/report/fake_report_remote.dart`, `test/features/report/domain/report_domain_test.dart`, `test/features/report/data/sqflite_report_queue_test.dart`, `test/features/report/data/supabase_report_remote_test.dart`, `test/features/report/data/report_repository_impl_test.dart`, `test/features/report/data/report_sync_service_test.dart`
  - `docs/tasks/T-007-report-queue.md`
- **Tests added & verified:**
  - `test/features/report/domain/report_domain_test.dart`: enum parsing, `Report` equality & privacy-redacted `toString()`, bounds validation, `EnqueueReport` success/validation/storage-error paths.
  - `test/features/report/data/sqflite_report_queue_test.dart`: single-table schema check, FIFO `peekBatch`, `remove` (undo), `removeBatch`, 7-day `purgeOlderThan` using in-memory `sqflite_common_ffi`.
  - `test/features/report/data/supabase_report_remote_test.dart`: `POINT(lng lat)` serialization, uniform optional columns, empty/auth guards, `P0001`/`23514` -> `ServerRejectionFailure`, auth & network exception mapping.
  - `test/features/report/data/report_repository_impl_test.dart`: enqueue+sync delete, undo `remove`, 50-item batch chunking (120 rows -> `[50, 50, 20]`), network failure retention, single & batch `P0001`/`23514` isolation/drop, offline 7-day purge, `ensureSignedIn` recovery.
  - `test/features/report/data/report_sync_service_test.dart`: startup sync + 7-day purge, enqueue-triggered sync, exponential backoff (`5s..300s` cap) + recovery reset, rejection drop without retry, Riverpod provider wiring & `deviceId` recovery, in-flight enqueue follow-up pass.
  - Verified `dart format` (0 remaining changes), `flutter analyze` (0 issues), `flutter test` (55/55 passed).
- **Known limits:**
  - Live `public.reports` inserts against a deployed Supabase project were not run here (no `env/dev.json` / device check; requires T-003 credentials).
  - `lib/main.dart` is outside allowed files for T-007, so startup sync begins automatically once `reportSyncServiceProvider` (or `enqueueReportProvider` / `reportSyncStateProvider`) is read/watched by T-008 or app startup wiring.
  - `Report` stores `double latitude` / `double longitude` rather than `LatLngPoint` because T-005 (`lib/features/map/**`) is in flight on another branch.

## Chief review
- Decision: **Done** (approved for merge).
- Checked scope (allowed files only; `hazard_type.dart` created per AC #1), pure-Dart domain, single-table `sqflite` queue with 7-day purge, `SupabaseReportRemote` INSERT-only WKT `POINT(lng lat)` + `P0001`/`23514` rejection handling, exponential backoff (max 5 min) and 50-item batching, coordinate redaction in `toString()`, `flutter analyze` (0 issues), and `flutter test` (55/55 passed).
- Note: `Report` uses `latitude`/`longitude` doubles (branched before T-005); T-008 can pass `LatLngPoint` coordinates directly into `EnqueueReport`.

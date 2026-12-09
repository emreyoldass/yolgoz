# T-004 Supabase client and anonymous auth
- Status: Done
- Milestone: M1
- Suggested worker: strong coder worker
- Branch: task/T-004-supabase-auth
- Depends on: T-001 (Done). Needs the T-003 project URL/anon key only for the manual on-device check. Code and tests can be done before that.

## Goal
Connect the app to Supabase and sign every install in anonymously, so `auth.uid()` can act as the `device_id`. The app must still start and work offline, or with no config at all, in "manual-only" mode.

## Context / links
- `docs/ARCHITECTURE.md` (anonymous auth, layers)
- `.agents/rules/01-architecture.md`: Supabase only in `core/supabase/` and `data/`
- `.agents/rules/05-security-privacy.md`: anon key only, no personal data

## Dependencies to add (only these)
- `supabase_flutter` (latest stable)

## Allowed files (only these may change)
- `pubspec.yaml`, `pubspec.lock`
- `lib/main.dart`
- `lib/core/config/**`
- `lib/core/supabase/**`
- `lib/core/errors/failure.dart` (add new failure types only)
- `test/core/**`
- `README.md` (only the "Running locally" section)
- `.vscode/launch.json` (add `--dart-define-from-file=env/dev.json` to configurations)
- `.gitignore` (add `env/*.json` and allow `env/example.json`)
- `env/example.json` (new, placeholder values only)

## Acceptance criteria
- [x] Config is read via `String.fromEnvironment('SUPABASE_URL')` / `('SUPABASE_ANON_KEY')`, supplied with `--dart-define-from-file=env/dev.json`. `env/dev.json` is git-ignored. `env/example.json` holds placeholders.
- [x] `SupabaseBootstrap.initialize()` runs before `runApp`. If config is empty or initialization fails, the app still starts and `backendStatusProvider` reports `BackendStatus.unavailable`.
- [x] `AuthRepository` interface plus `SupabaseAuthRepository`: `ensureSignedIn()` reuses an existing session, otherwise calls `signInAnonymously()`. It returns a typed `Failure` on error and never throws to the UI.
- [x] `deviceIdProvider` (Riverpod) exposes the current `auth.uid()` as `String?`.
- [x] Unit tests with a fake auth client cover: existing session reused, new anonymous sign-in, sign-in failure mapped to `NetworkFailure`, missing config mapped to unavailable.
- [x] No keys appear in source, tests, or git history.
- [x] `flutter analyze` and `flutter test` pass.

## Out of scope
- Any UI change (the backend status banner goes in T-005).
- Reading hazards or writing reports (T-006, T-007).

## Questions for Chief

## Worker report
- **Start-task summary:** Goal: wire Supabase client initialization and anonymous auth (`auth.uid()` as `device_id`) with graceful offline/unconfigured fallback (`BackendStatus.unavailable`). Allowed files: `pubspec.yaml`, `pubspec.lock`, `lib/main.dart`, `lib/core/config/**`, `lib/core/supabase/**`, `lib/core/errors/failure.dart`, `test/core/**`, `README.md`, `.vscode/launch.json`, `.gitignore`, `env/example.json`. Acceptance criteria: dart-define config + git-ignored `env/*.json` + `env/example.json`, resilient `SupabaseBootstrap.initialize()` + `backendStatusProvider`, `AuthRepository` / `SupabaseAuthRepository.ensureSignedIn()`, `deviceIdProvider`, fake-client unit tests, zero leaked keys, clean `flutter analyze` & `flutter test`.
- **What changed:**
  - Added `supabase_flutter` (`^2.18.4`) to `pubspec.yaml` / `pubspec.lock`.
  - Added `AuthFailure` and `BackendUnavailableFailure` to `lib/core/errors/failure.dart`.
  - Added `SupabaseConfig` in `lib/core/config/supabase_config.dart` reading `SUPABASE_URL` and `SUPABASE_ANON_KEY` via `String.fromEnvironment`, validating HTTP(S) URI + non-empty key, and redacting the key from `toString()`.
  - Added pure Dart `AuthRepository` / `AuthResult` (`AuthSuccess`, `AuthError`), `UnavailableAuthRepository`, `BackendStatus`, thin injectable `SupabaseAuthClient` seam + `GoTrueAuthClient` wrapper (swallowing stream refresh errors offline), `SupabaseAuthRepository` (session reuse, concurrent sign-in deduplication, typed `Failure` mapping), `SupabaseBootstrap` (pre-`runApp` init with 5 s sign-in timeout and offline/unconfigured fallback), and Riverpod providers (`supabaseBootstrapProvider`, `supabaseClientProvider`, `authRepositoryProvider`, `deviceIdProvider`, `backendStatusProvider`).
  - Updated `lib/main.dart` to initialize `WidgetsFlutterBinding`, await `SupabaseBootstrap.initialize()`, and pass `bootstrap.providerOverrides()` into `ProviderScope`.
  - Added `env/example.json` (placeholder values only), ignored `env/*.json` while allowing `env/example.json` in `.gitignore`, added `--dart-define-from-file=env/dev.json` to `.vscode/launch.json` (`toolArgs`), and added `## Running locally` in `README.md`.
- **Files touched:**
  - `pubspec.yaml`, `pubspec.lock`
  - `lib/main.dart`
  - `lib/core/config/supabase_config.dart`
  - `lib/core/errors/failure.dart`
  - `lib/core/supabase/auth_repository.dart`, `lib/core/supabase/backend_status.dart`, `lib/core/supabase/supabase_auth_client.dart`, `lib/core/supabase/supabase_auth_repository.dart`, `lib/core/supabase/supabase_bootstrap.dart`, `lib/core/supabase/supabase_providers.dart`, `lib/core/supabase/unavailable_auth_repository.dart`
  - `test/core/errors/failure_test.dart`, `test/core/config/supabase_config_test.dart`, `test/core/supabase/fake_supabase_auth_client.dart`, `test/core/supabase/supabase_auth_repository_test.dart`, `test/core/supabase/supabase_bootstrap_test.dart`
  - `env/example.json`, `.gitignore`, `.vscode/launch.json`, `README.md`, `docs/tasks/T-004-supabase-auth.md`
- **Tests added & verified:**
  - `test/core/config/supabase_config_test.dart` (absent dart-defines, empty/malformed URL validation, valid config, key redaction).
  - `test/core/errors/failure_test.dart` (`AuthFailure` and `BackendUnavailableFailure`).
  - `test/core/supabase/supabase_auth_repository_test.dart` (reused existing session without sign-in call, new anonymous sign-in, `AuthRetryableFetchException` / `SocketException` / `TimeoutException` -> `NetworkFailure`, `AuthApiException` / `AuthUnknownException` -> `AuthFailure`, empty user ID -> `AuthFailure`, unexpected error -> `UnexpectedFailure`, concurrent call deduplication, `UnavailableAuthRepository`, `GoTrueAuthClient` defaults).
  - `test/core/supabase/supabase_bootstrap_test.dart` (default unbootstrapped providers, missing config -> `BackendStatus.unavailable`, SDK init failure -> `BackendStatus.unavailable`, reused session -> `BackendStatus.available` + `deviceIdProvider`, new anon sign-in, sign-in network failure -> `unavailable` + recovery + sign-out transition, startup sign-in timeout).
  - Verified `dart format lib test` (0 changes remaining), `flutter analyze` (0 issues), `flutter test` (25/25 passed).
- **Known limits:**
  - Live Supabase anonymous sign-in against a deployed project was not run here (no `env/dev.json` keys or emulator run; Chief handles device checks after T-003 project credentials are supplied).
  - If `env/dev.json` does not exist locally yet, VS Code launch configurations in `.vscode/launch.json` require copying `env/example.json` to `env/dev.json` first (since `--dart-define-from-file=env/dev.json` expects the file to exist), whereas CLI `flutter run` without that flag runs directly in manual-only/offline mode.

## Chief review
**Decision: Done — approved for merge (2026-12-09).**

Verified: `flutter analyze` 0 issues, `flutter test` 25/25 passed. Scope strictly within allowed files, Supabase isolated to `core/supabase/`, `SupabaseConfig.toString()` redacts `anonKey`, `env/*.json` git-ignored, offline/unconfigured fallback degrades cleanly to `BackendStatus.unavailable`. Live anonymous sign-in check remains pending until owner creates the Supabase project (T-003).

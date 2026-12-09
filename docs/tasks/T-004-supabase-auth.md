# T-004 Supabase client and anonymous auth
- Status: Backlog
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
- [ ] Config is read via `String.fromEnvironment('SUPABASE_URL')` / `('SUPABASE_ANON_KEY')`, supplied with `--dart-define-from-file=env/dev.json`. `env/dev.json` is git-ignored. `env/example.json` holds placeholders.
- [ ] `SupabaseBootstrap.initialize()` runs before `runApp`. If config is empty or initialization fails, the app still starts and `backendStatusProvider` reports `BackendStatus.unavailable`.
- [ ] `AuthRepository` interface plus `SupabaseAuthRepository`: `ensureSignedIn()` reuses an existing session, otherwise calls `signInAnonymously()`. It returns a typed `Failure` on error and never throws to the UI.
- [ ] `deviceIdProvider` (Riverpod) exposes the current `auth.uid()` as `String?`.
- [ ] Unit tests with a fake auth client cover: existing session reused, new anonymous sign-in, sign-in failure mapped to `NetworkFailure`, missing config mapped to unavailable.
- [ ] No keys appear in source, tests, or git history.
- [ ] `flutter analyze` and `flutter test` pass.

## Out of scope
- Any UI change (the backend status banner goes in T-005).
- Reading hazards or writing reports (T-006, T-007).

## Questions for Chief

## Worker report

## Chief review

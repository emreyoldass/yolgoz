# Çukur & Tümsek Haritası
Free app that maps potholes and speed bumps from phone sensors and manual reports.
Start here: `AGENTS.md`, `docs/ARCHITECTURE.md`, `docs/ROADMAP.md`.
Setup: Flutter SDK, `flutter create .` inside this folder (keep existing files), create a Supabase project, apply `supabase/migrations/`.

## Running locally

1. Copy `env/example.json` to `env/dev.json` (which is git-ignored) and fill in your Supabase Project URL and anon/publishable key. Never use or commit the service-role key.
2. Run with Supabase enabled:
   ```sh
   flutter run --dart-define-from-file=env/dev.json
   ```
3. Run offline or without Supabase config (manual-only mode):
   ```sh
   flutter run
   ```
4. VS Code configurations in `.vscode/launch.json` pass `--dart-define-from-file=env/dev.json` automatically, so ensure `env/dev.json` exists locally before launching from VS Code.

## Development

- **Flutter SDK:** `3.50.x` (`stable` channel).
- **Run locally:** Copy `env/example.json` to `env/dev.json` (git-ignored) and run `flutter run --dart-define-from-file=env/dev.json` (or `flutter run` for offline/manual-only mode).
- **Local checks:** Run the same checks as CI before opening a PR:
  ```sh
  flutter pub get
  dart format --output=none --set-exit-if-changed lib test
  flutter gen-l10n
  git diff --exit-code lib/app/l10n/generated
  flutter analyze
  flutter test
  ```
- **CI:** GitHub Actions (`.github/workflows/ci.yml`) runs on every `pull_request` and on `push` to `main`. It pins Flutter `3.50.x` (`stable`) with dependency caching and verifies formatting, up-to-date localization files in `lib/app/l10n/generated`, static analysis, and all tests.

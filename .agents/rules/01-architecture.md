---
trigger: always_on
description: Architecture and layering rules
---
# Architecture
- Feature-first layout under `lib/features/<feature>/{data,domain,presentation}`.
- Dependency direction: presentation -> domain <- data. `domain` is pure Dart (no Flutter, no Supabase imports).
- State management: Riverpod. Navigation: go_router. Models: immutable (freezed or plain `final` classes).
- Supabase is accessed ONLY from `data/` repositories and `core/supabase/`. UI never calls Supabase directly.
- Detection runs independently of UI (foreground service). It talks to the rest of the app through a repository interface and a local queue.
- Offline first: reports are written to a local queue (sqflite/drift) and synced when online.
- No hardcoded strings in UI; use localization (tr default, en secondary).
- Full picture: `docs/ARCHITECTURE.md`.

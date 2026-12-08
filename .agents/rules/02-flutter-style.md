---
trigger: glob
globs: "**/*.dart"
description: Dart/Flutter coding standards
---
# Dart / Flutter style
- Null-safe, strict analysis (`flutter_lints` + `strict-casts`). Zero analyzer warnings.
- Small widgets, `const` where possible; no business logic in `build()`.
- Files in `snake_case.dart`, classes `PascalCase`. One public class per file when practical.
- Never block the UI isolate with sensor math; heavy processing goes to an isolate or the service.
- Handle errors explicitly (typed failures in `core/errors`), never swallow exceptions silently.
- Public APIs get doc comments. Prefer composition over inheritance.
- Tests mirror `lib/` under `test/`. Use fakes/mocks for repositories.

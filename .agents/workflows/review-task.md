---
description: Chief reviews a worker's result
---
1. Read the task card and diff (`git diff main...HEAD`).
2. Check: scope (only allowed files), architecture rules, privacy rules, tests, analyzer, naming.
3. Run `flutter analyze` and `flutter test`.
4. Decide: `Done` (approve merge) or `Changes requested` with a numbered, concrete list.
5. Update `docs/ROADMAP.md`; record any decision in `docs/DECISIONS.md`.
6. Summarize result to the owner in Turkish, 3 lines max.

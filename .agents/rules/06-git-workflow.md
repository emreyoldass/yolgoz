---
trigger: always_on
description: Git, branches and commits
---
# Git
- Branch per task: `task/T-xxx-short-name`. Never commit to `main`.
- Conventional commits: `feat:`, `fix:`, `test:`, `docs:`, `chore:`; reference the task id.
- Small PRs. CI (`flutter analyze`, `flutter test`) must pass before the Chief reviews.
- Do not commit generated build output, `.env`, keystores, `google-services.json` with private data.

---
description: Worker finishes a task and hands over to Chief
---
1. Run `dart format .`, `flutter analyze`, `flutter test`. Fix failures inside the allowed files only.
2. Verify every acceptance criterion; tick them in the card.
3. Fill "Worker report": what changed, files touched, tests added, known limits.
4. Commit with a conventional message, push the branch, set card status to `Needs review`.
5. Do NOT merge. Hand over to the Chief with `/review-task`.

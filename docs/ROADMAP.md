# Roadmap
- [ ] M0 Setup: repo, Flutter project, CI, Supabase project, migrations applied
  - [x] T-001 Flutter project setup
  - [ ] T-002 GitHub repo and green CI
  - [ ] T-003 Supabase project and schema hardening (0002)
- [ ] M1 MVP: map screen, manual report, hazards display, anonymous auth
  - [x] T-004 Supabase client and anonymous auth
  - [x] T-005 Map screen (MapLibre + OpenFreeMap) and location permission
  - [ ] T-006 Hazards: load and display nearby hazards
  - [ ] T-007 Report domain, offline queue and sync
  - [ ] T-008 Manual report buttons with driver-safety warning
- [ ] M2 Detection: sensor pipeline, foreground service, replay-data tests, field test
- [ ] M3 Smart data: clustering, confidence, "still there?" confirmation, fixed status
- [ ] M4 Alerts & polish: proximity warning, battery tuning, KVKK notice, delete-my-data
- [ ] M5 Release: APK on GitHub; then Play Store; then iOS via cloud CI

## Sprint 1 order (M0 rest + M1)
| Wave | Cards (parallel within a wave) | Notes |
|---|---|---|
| 1 | T-002, T-003, T-004, T-005 | T-002/T-003 need owner actions first. T-004 code/tests do not need real keys. |
| 2 | T-006, T-007 | T-006 needs T-004 + T-005; T-007 needs T-004. |
| 3 | T-008 | Needs T-005 + T-007. |

Merge order inside a wave: the card that adds dependencies first (`pubspec.yaml` and ARB files are shared; rebase the later branch).

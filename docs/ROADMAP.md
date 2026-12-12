# Roadmap
- [x] M0 Setup: repo, Flutter project, CI, Supabase project, migrations applied
  - [x] T-001 Flutter project setup
  - [x] T-002 GitHub repo and green CI
  - [x] T-003 Supabase project and schema hardening (0002)
- [x] M1 MVP: map screen, manual report, hazards display, anonymous auth
  - [x] T-004 Supabase client and anonymous auth
  - [x] T-005 Map screen (MapLibre + OpenFreeMap) and location permission
  - [x] T-006 Hazards: load and display nearby hazards
  - [x] T-007 Report domain, offline queue and sync
  - [x] T-008 Manual report buttons with driver-safety warning
- [x] M2 Detection: sensor pipeline, foreground service, replay-data tests, field test
  - [x] T-009 Detection config, domain models, and pure-Dart signal pipeline
  - [x] T-010 Sensor and GPS stream adapters with report queue wiring
  - [x] T-011 Android foreground service for background detection
  - [x] T-012 Auto-detection toggle UI, permission rationale, and field-test recorder
- [ ] M3 Smart data: clustering, confidence, "still there?" confirmation, fixed status
  - [x] T-013 5-device confirmation threshold and smart-data schema (migration 0003)
  - [ ] T-014 Road-sign hazard icons and passive-until-5-confirmations display
  - [ ] T-015 Community confirmation UI ("Hâlâ orada" / "Onarıldı")
- [ ] M4 Alerts & polish: proximity warning, battery tuning, KVKK notice, delete-my-data
- [ ] M5 Release: APK on GitHub; then Play Store; then iOS via cloud CI

## Sprint 1 order (M0 + M1 — Done)
| Wave | Cards (parallel within a wave) | Notes |
|---|---|---|
| 1 | T-002, T-003, T-004, T-005 | All Done. |
| 2 | T-006, T-007 | All Done. |
| 3 | T-008 | Done. |

## Sprint 2 order (M2 Detection — Done)
| Wave | Cards | Owner / Worker | Notes |
|---|---|---|---|
| 4 | T-009 | Chief | Done. |
| 5 | T-010 | Strong coder worker | Done. |
| 6 | T-011 | Strong coder worker | Done. |
| 7 | T-012 | Fast/cheap worker (UI) | Done. |

## Sprint 3 order (M3 Smart data)
| Wave | Cards | Owner / Worker | Notes |
|---|---|---|---|
| 8 | T-013, T-014 | Chief (SQL) + Strong coder worker (UI/icons) | Parallel: `0003_smart_data.sql` + triangular road-sign icons & passive/active display. |
| 9 | T-015 | Fast/cheap worker (UI) | "Hâlâ orada" / "Onarıldı" buttons in `HazardDetailSheet`. |

Merge order inside a wave: the card that adds dependencies first (`pubspec.yaml` and ARB files are shared; rebase the later branch).

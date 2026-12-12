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
- [x] M3 Smart data: clustering, confidence, "still there?" confirmation, fixed status
  - [x] T-013 5-device confirmation threshold and smart-data schema (migration 0003)
  - [x] T-014 Road-sign hazard icons and passive-until-5-confirmations display
  - [x] T-015 Community confirmation UI ("Hâlâ orada" / "Onarıldı")
- [x] M4 Alerts & polish: proximity warning, battery tuning, KVKK notice, delete-my-data
  - [x] T-016 Proximity hazard warning engine and driver-safe alert banner
  - [x] T-017 Settings screen, KVKK privacy notice, and "Delete my data" action
  - [x] T-018 Navigation drawer menu, live auto-detection feedback, and instant map markers
  - [x] T-019 UI polish: road-sign bottom dock, 5-dot detail sheet, and launcher icon
  - [x] T-020 Driving dark/light theme, theme selector, and drawer polish
- [ ] M5 Release: APK on GitHub; then Play Store; then iOS via cloud CI
- [ ] M6 Driving experience & community data quality
  - [x] T-021 Spoken Turkish/English proximity voice alerts (`flutter_tts`, on-device, free)
  - [x] T-022 Dark map style synced with dark theme (night driving)
  - [x] T-023 Client-side map marker clustering for dense areas
  - [x] T-024 Hazard severity level (mild / deep pothole from sensor magnitude)
  - [ ] T-025 Long-press map pin manual reporting (when stationary)
  - [ ] T-026 Anonymous road-quality summary / density heatmap
- [ ] M7 v2 Route hazard summary (free tier, privacy-safe)
  - [ ] T-027 OpenRouteService free-tier A→B route hazard counter ("bu rotada kaç çukur/tümsek var?", RAM-only, never stored)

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

## Sprint 3 order (M3 Smart data — Done)
| Wave | Cards | Owner / Worker | Notes |
|---|---|---|---|
| 8 | T-013, T-014 | Chief (SQL) + Strong coder worker | Done. |
| 9 | T-015 | Fast/cheap worker (UI) | Done. |

## Sprint 4 order (M4 Alerts & polish)
| Wave | Cards (parallel) | Owner / Worker | Notes |
|---|---|---|---|
| 10 | T-016, T-017 | Strong coder worker + Fast/cheap worker | Merge T-016 first, rebase T-017 for shared ARB / `map_screen.dart`. |

Merge order inside a wave: the card that adds dependencies first (`pubspec.yaml` and ARB files are shared; rebase the later branch).

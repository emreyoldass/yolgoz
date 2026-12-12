# T-019 UI polish: road-sign bottom dock, 5-dot detail sheet, and launcher icon
- Status: Backlog
- Milestone: M4
- Suggested worker: fast/cheap worker (UI)
- Branch: task/T-019-ui-dock-sheet-icon
- Depends on: T-008, T-014, T-015

## Goal
Upgrade the manual report buttons into a cohesive rounded bottom driving dock using the triangular pothole/bump road-sign icons (#2), upgrade `HazardDetailSheet` with a 5-dot visual confirmation indicator (`● ● ○ ○ ○`) and larger road-sign header (#3), and replace the default Flutter Android launcher icon with a custom YolGöz road-sign icon (#6).

## Context / links
- `lib/features/report/presentation/manual_report_bar.dart`
- `lib/features/hazards/presentation/hazard_detail_sheet.dart`
- `assets/icons/hazard_pothole.png`, `assets/icons/hazard_bump.png`
- `android/app/src/main/res/mipmap-*/ic_launcher.png`

## Allowed files (only these may change)
- `lib/features/report/presentation/manual_report_bar.dart`
- `lib/features/hazards/presentation/hazard_detail_sheet.dart`
- `android/app/src/main/res/mipmap-mdpi/ic_launcher.png`
- `android/app/src/main/res/mipmap-hdpi/ic_launcher.png`
- `android/app/src/main/res/mipmap-xhdpi/ic_launcher.png`
- `android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png`
- `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png`
- `test/features/report/presentation/manual_report_bar_test.dart`
- `test/features/hazards/presentation/hazard_detail_sheet_test.dart`

## Acceptance criteria
- [ ] `ManualReportBar` wraps the two >= 64 dp buttons in a rounded, elevated driving bottom dock (`Material` with subtle border & shadow), displaying `assets/icons/hazard_pothole.png` (deep traffic red button) and `assets/icons/hazard_bump.png` (high-contrast amber/orange button) with graceful `Icon` errorBuilder fallback.
- [ ] `HazardDetailSheet` displays a 52x52 road-sign icon and, for `HazardStatus.unconfirmed` hazards, renders a clear 5-dot confirmation indicator (`Key('hazard_confirmation_dots')`) filling `uniqueDevices.clamp(0, 5)` dots out of 5 alongside the progress label.
- [ ] Custom anti-aliased YolGöz Android launcher icon (dark charcoal rounded badge + bold red triangular road-sign motif) generated cleanly for all 5 Android mipmap densities (`48`, `72`, `96`, `144`, `192` px) with zero temporary scripts left behind.
- [ ] Widget tests verify bottom dock button height >= 64 dp & road-sign images, and the 5-dot confirmation indicator in `HazardDetailSheet`.
- [ ] `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- AppBar changes, Theme/Drawer changes (T-020), ARB/l10n changes.

## Questions for Chief

## Worker report

## Chief review

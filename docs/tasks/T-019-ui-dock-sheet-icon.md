# T-019 UI polish: road-sign bottom dock, 5-dot detail sheet, and launcher icon
- Status: Done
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
- [x] `ManualReportBar` wraps the two >= 64 dp buttons in a rounded, elevated driving bottom dock (`Material` with subtle border & shadow), displaying `assets/icons/hazard_pothole.png` (deep traffic red button) and `assets/icons/hazard_bump.png` (high-contrast amber/orange button) with graceful `Icon` errorBuilder fallback.
- [x] `HazardDetailSheet` displays a 52x52 road-sign icon and, for `HazardStatus.unconfirmed` hazards, renders a clear 5-dot confirmation indicator (`Key('hazard_confirmation_dots')`) filling `uniqueDevices.clamp(0, 5)` dots out of 5 alongside the progress label.
- [x] Custom anti-aliased YolGöz Android launcher icon (dark charcoal rounded badge + bold red triangular road-sign motif) generated cleanly for all 5 Android mipmap densities (`48`, `72`, `96`, `144`, `192` px) with zero temporary scripts left behind.
- [x] Widget tests verify bottom dock button height >= 64 dp & road-sign images, and the 5-dot confirmation indicator in `HazardDetailSheet`.
- [x] `dart format`, `flutter analyze`, and `flutter test` pass.

## Out of scope
- AppBar changes, Theme/Drawer changes (T-020), ARB/l10n changes.

## Questions for Chief

## Worker report
- **What changed**:
  - Upgraded `ManualReportBar` (`lib/features/report/presentation/manual_report_bar.dart`) with a rounded elevated bottom driving dock (`ManualReportBar.dockKey`, `elevation: 6`, `BorderRadius.circular(20)`, subtle `outlineVariant` border, `surface` at 0.94 alpha), high-contrast traffic button colors (`#C62828` for Çukur, `#E65100` for Tümsek with white text), and `32x32` triangular road-sign PNG assets (`assets/icons/hazard_pothole.png`, `assets/icons/hazard_bump.png`) with `Icon` `errorBuilder` fallback and `0.45` disabled opacity while keeping all keys and `>= 64 dp` button height intact.
  - Upgraded `HazardDetailSheet` (`lib/features/hazards/presentation/hazard_detail_sheet.dart`) header road-sign icon to `52x52` and added a 5-dot confirmation indicator (`Key('hazard_confirmation_dots')`, `14x14` circular dots spaced `8` dp apart, filling `uniqueDevices.clamp(0, 5)` dots) for `HazardStatus.unconfirmed` hazards above the progress bar.
  - Generated 4x-supersampled anti-aliased custom YolGöz Android launcher icons (`#181C22` rounded-square charcoal badge with subtle warm rim, `#E53935` red triangular Turkish road sign, `#FFFFFF` interior, and `#1A1A1A` pothole-dip + speed-bump road profile) for all 5 mipmap densities (`mdpi` 48px, `hdpi` 72px, `xhdpi` 96px, `xxhdpi` 144px, `xxxhdpi` 192px). Temporary generator script deleted.
- **Files touched**:
  - `lib/features/report/presentation/manual_report_bar.dart`
  - `lib/features/hazards/presentation/hazard_detail_sheet.dart`
  - `android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png`
  - `test/features/report/presentation/manual_report_bar_test.dart`
  - `test/features/hazards/presentation/hazard_detail_sheet_test.dart`
  - `docs/tasks/T-019-ui-dock-sheet-icon.md`
- **Tests & checks**:
  - Updated `manual_report_bar_test.dart` to verify the elevated rounded dock, `>= 64 dp` button heights, and `32x32` road-sign asset images.
  - Updated `hazard_detail_sheet_test.dart` to verify the `52x52` header icon and the 5-dot confirmation indicator (shown with exact filled count for `unconfirmed`, absent for `active` and `possiblyFixed`).
  - `dart format lib test`: 0 changed.
  - `flutter analyze`: 0 issues.
  - `flutter test`: 209 tests passed.
- **Known limits**: None.

## Chief review
- Decision: **Done** (approved for merge).
- Visually verified crisp custom YolGöz Android launcher icon across all 5 mipmap densities (`mdpi`–`xxxhdpi`), rounded elevated bottom dock with triangular road-sign icons and >= 64 dp buttons, 52x52 detail-sheet header + 5-dot confirmation indicator (`hazard_confirmation_dots`), `dart format` (0 changed), `flutter analyze` (0 issues), and passing widget tests.

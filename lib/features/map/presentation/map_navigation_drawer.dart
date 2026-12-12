import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/app/locale_provider.dart';
import 'package:yolgoz/app/router/app_router.dart';
import 'package:yolgoz/app/theme/theme_mode_provider.dart';
import 'package:yolgoz/features/detection/domain/detection_status.dart';
import 'package:yolgoz/features/detection/presentation/detection_toggle_chip.dart';
import 'package:yolgoz/features/detection/presentation/detection_ui_providers.dart';
import 'package:yolgoz/features/hazards/presentation/road_quality_summary_sheet.dart';
import 'package:yolgoz/features/report/data/report_providers.dart';
import 'package:yolgoz/features/report/data/report_sync_service.dart';

/// Material 3 navigation drawer for [MapScreen].
///
/// Watches [reportSyncStateProvider] only while open so closed-drawer map
/// rendering never eagerly initializes SQLite or background sync services.
class MapNavigationDrawer extends ConsumerWidget {
  /// Creates a [MapNavigationDrawer].
  const MapNavigationDrawer({super.key});

  /// Widget key for the Map navigation item.
  static const Key mapItemKey = Key('drawer_map_item');

  /// Widget key for the Route Hazard Summary navigation item.
  static const Key routeSummaryItemKey = Key('drawer_route_summary_item');

  /// Widget key for the Auto-Detection status and toggle item.
  static const Key detectionItemKey = Key('drawer_detection_item');

  /// Widget key for the Report Queue summary item.
  static const Key reportQueueItemKey = Key('drawer_report_queue_item');

  /// Widget key for the "Sync now" action button inside the drawer.
  static const Key syncNowButtonKey = Key('drawer_sync_now_button');

  /// Widget key for the Area Road Quality summary item.
  static const Key roadQualityItemKey = Key('drawer_road_quality_item');

  /// Widget key for the Settings & KVKK navigation item.
  static const Key settingsItemKey = Key('drawer_settings_item');

  /// Widget key for the Theme mode switcher item.
  static const Key themeItemKey = Key('drawer_theme_item');

  /// Widget key for the Language switcher item.
  static const Key languageItemKey = Key('drawer_language_item');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final ThemeMode themeMode = ref.watch(themeModeProvider);
    final DetectionUiState detectionState = ref.watch(
      detectionUiControllerProvider,
    );
    final AsyncValue<ReportSyncState> syncAsync = ref.watch(
      reportSyncStateProvider,
    );
    final ReportSyncState syncState =
        syncAsync.asData?.value ?? const ReportSyncState();

    final (
      String statusLabel,
      IconData statusIcon,
    ) = switch (detectionState.status) {
      DetectionStatus.stopped => (
        l10n.drawerDetectionStatusOff,
        Icons.sensors_off_outlined,
      ),
      DetectionStatus.running => (
        l10n.drawerDetectionStatusActive,
        Icons.sensors_rounded,
      ),
      DetectionStatus.pausedStationary => (
        l10n.drawerDetectionStatusPaused,
        Icons.pause_circle_outline,
      ),
      DetectionStatus.unsupported => (
        l10n.drawerDetectionStatusUnsupported,
        Icons.sensors_off_outlined,
      ),
    };

    final (String themeModeLabel, IconData themeModeIcon) = switch (themeMode) {
      ThemeMode.system => (
        l10n.themeModeSystem,
        Icons.brightness_auto_outlined,
      ),
      ThemeMode.light => (l10n.themeModeLight, Icons.light_mode_outlined),
      ThemeMode.dark => (l10n.themeModeDark, Icons.dark_mode_outlined),
    };

    final bool canToggleDetection =
        !detectionState.isUnsupported && !detectionState.isBusy;

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 8),
          children: <Widget>[
            Container(
              margin: const EdgeInsets.fromLTRB(12, 6, 12, 2),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    colors.primaryContainer,
                    colors.surfaceContainerHigh,
                  ],
                ),
                border: Border.all(
                  color: colors.outlineVariant.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: <Widget>[
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: colors.primary,
                    child: Icon(
                      Icons.warning_amber_rounded,
                      color: colors.onPrimary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.appTitle,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.drawerSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _DrawerSectionHeader(title: l10n.drawerSectionDriving),
            ListTile(
              key: mapItemKey,
              dense: true,
              visualDensity: VisualDensity.compact,
              selected: true,
              leading: const Icon(Icons.map_outlined),
              title: Text(l10n.drawerMapTitle),
              onTap: () => Navigator.of(context).pop(),
            ),
            ListTile(
              key: routeSummaryItemKey,
              dense: true,
              visualDensity: VisualDensity.compact,
              leading: const Icon(Icons.alt_route_rounded),
              title: Text(l10n.drawerRouteSummaryTitle),
              onTap: () {
                Navigator.of(context).pop();
                unawaited(context.push(AppRoutes.routeSummary));
              },
            ),
            ListTile(
              key: detectionItemKey,
              dense: true,
              visualDensity: VisualDensity.compact,
              enabled: canToggleDetection,
              leading: detectionState.isBusy
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      statusIcon,
                      color: detectionState.isActive ? colors.primary : null,
                    ),
              title: Text(l10n.drawerAutoDetectionTitle),
              subtitle: Text(
                l10n.drawerDetectionSummary(
                  statusLabel,
                  detectionState.sessionDetectedCount,
                ),
              ),
              onTap: canToggleDetection
                  ? () => unawaited(toggleDetectionWithRationale(context, ref))
                  : null,
            ),
            const Divider(indent: 16, endIndent: 16, height: 4),
            _DrawerSectionHeader(title: l10n.drawerSectionData),
            ListTile(
              key: reportQueueItemKey,
              dense: true,
              visualDensity: VisualDensity.compact,
              leading: const Icon(Icons.cloud_upload_outlined),
              title: Text(l10n.drawerReportQueueTitle),
              subtitle: Text(
                l10n.drawerReportQueueSummary(
                  syncState.pendingCount,
                  syncState.uploadedCount,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(56, 0, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.tonalIcon(
                  key: syncNowButtonKey,
                  onPressed: syncState.isSyncing
                      ? null
                      : () => unawaited(
                          ref.read(reportSyncServiceProvider).syncNow(),
                        ),
                  icon: syncState.isSyncing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync, size: 18),
                  label: Text(
                    syncState.isSyncing
                        ? l10n.drawerSyncingLabel
                        : l10n.drawerSyncNowAction,
                  ),
                ),
              ),
            ),
            ListTile(
              key: roadQualityItemKey,
              dense: true,
              visualDensity: VisualDensity.compact,
              leading: const Icon(Icons.insights_outlined),
              title: Text(l10n.drawerRoadQualityTitle),
              onTap: () {
                final BuildContext hostContext = Scaffold.of(context).context;
                Navigator.of(context).pop();
                unawaited(showRoadQualitySummarySheet(hostContext));
              },
            ),
            const Divider(indent: 16, endIndent: 16, height: 4),
            _DrawerSectionHeader(title: l10n.drawerSectionApp),
            ListTile(
              key: settingsItemKey,
              dense: true,
              visualDensity: VisualDensity.compact,
              leading: const Icon(Icons.settings_outlined),
              title: Text(l10n.drawerSettingsTitle),
              onTap: () {
                Navigator.of(context).pop();
                unawaited(context.push(AppRoutes.settings));
              },
            ),
            ListTile(
              key: themeItemKey,
              dense: true,
              visualDensity: VisualDensity.compact,
              leading: Icon(themeModeIcon),
              title: Text(l10n.drawerThemeTitle),
              trailing: Text(
                themeModeLabel,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onTap: () => unawaited(
                ref.read(themeModeProvider.notifier).cycleThemeMode(),
              ),
            ),
            ListTile(
              key: languageItemKey,
              dense: true,
              visualDensity: VisualDensity.compact,
              leading: const Icon(Icons.language),
              title: Text(l10n.drawerLanguageTitle),
              trailing: Text(
                l10n.currentLanguageLabel,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onTap: () => ref.read(localeProvider.notifier).toggleLocale(),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerSectionHeader extends StatelessWidget {
  const _DrawerSectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
      child: Text(
        title,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

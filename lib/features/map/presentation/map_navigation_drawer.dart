import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/app/locale_provider.dart';
import 'package:yolgoz/app/router/app_router.dart';
import 'package:yolgoz/features/detection/domain/detection_status.dart';
import 'package:yolgoz/features/detection/presentation/detection_toggle_chip.dart';
import 'package:yolgoz/features/detection/presentation/detection_ui_providers.dart';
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

  /// Widget key for the Auto-Detection status and toggle item.
  static const Key detectionItemKey = Key('drawer_detection_item');

  /// Widget key for the Report Queue summary item.
  static const Key reportQueueItemKey = Key('drawer_report_queue_item');

  /// Widget key for the "Sync now" action button inside the drawer.
  static const Key syncNowButtonKey = Key('drawer_sync_now_button');

  /// Widget key for the Settings & KVKK navigation item.
  static const Key settingsItemKey = Key('drawer_settings_item');

  /// Widget key for the Language switcher item.
  static const Key languageItemKey = Key('drawer_language_item');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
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

    final bool canToggleDetection =
        !detectionState.isUnsupported && !detectionState.isBusy;

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Row(
                children: <Widget>[
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: colors.primaryContainer,
                    child: Icon(
                      Icons.warning_amber_rounded,
                      color: colors.onPrimaryContainer,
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
            const Divider(height: 1),
            const SizedBox(height: 8),
            ListTile(
              key: mapItemKey,
              selected: true,
              leading: const Icon(Icons.map_outlined),
              title: Text(l10n.drawerMapTitle),
              onTap: () => Navigator.of(context).pop(),
            ),
            ListTile(
              key: detectionItemKey,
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
            ListTile(
              key: reportQueueItemKey,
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
              padding: const EdgeInsets.fromLTRB(56, 0, 16, 8),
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
            const Divider(),
            ListTile(
              key: settingsItemKey,
              leading: const Icon(Icons.settings_outlined),
              title: Text(l10n.drawerSettingsTitle),
              onTap: () {
                Navigator.of(context).pop();
                unawaited(context.push(AppRoutes.settings));
              },
            ),
            ListTile(
              key: languageItemKey,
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

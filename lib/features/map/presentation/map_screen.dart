import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/app/locale_provider.dart';
import 'package:yolgoz/app/router/app_router.dart';
import 'package:yolgoz/features/alerts/presentation/proximity_alert_banner.dart';
import 'package:yolgoz/features/detection/presentation/auto_detected_banner.dart';
import 'package:yolgoz/features/detection/presentation/detection_toggle_chip.dart';
import 'package:yolgoz/features/detection/presentation/field_test_recorder.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/hazards/presentation/hazard_detail_sheet.dart';
import 'package:yolgoz/features/hazards/presentation/hazards_providers.dart';
import 'package:yolgoz/features/hazards/presentation/offline_status_chip.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/domain/map_constants.dart';
import 'package:yolgoz/features/map/presentation/location_denied_banner.dart';
import 'package:yolgoz/features/map/presentation/location_rationale_sheet.dart';
import 'package:yolgoz/features/map/presentation/map_navigation_drawer.dart';
import 'package:yolgoz/features/map/presentation/map_providers.dart';
import 'package:yolgoz/features/map/presentation/map_view_builder.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/presentation/driver_safety_warning_dialog.dart';
import 'package:yolgoz/features/report/presentation/manual_report_bar.dart';
import 'package:yolgoz/features/report/presentation/manual_report_providers.dart';
import 'package:yolgoz/features/report/presentation/map_pin_report_sheet.dart';

/// Full-screen map screen with permission rationale, Türkiye fallback, and hazards.
class MapScreen extends ConsumerStatefulWidget {
  /// Creates a [MapScreen].
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen>
    with WidgetsBindingObserver {
  MapViewportController? _viewportController;
  int _appliedCameraMoveId = 0;
  bool _isRationaleSheetOpen = false;
  bool _isPinReportSheetOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(ref.read(mapControllerProvider.notifier).initialize());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(
        ref.read(mapControllerProvider.notifier).refreshPermissionOnResume(),
      );
    }
  }

  void _handleMapCreated(MapViewportController controller) {
    _viewportController = controller;
    final MapViewState state = ref.read(mapControllerProvider);
    if (state.pendingCameraMoveId > _appliedCameraMoveId) {
      _appliedCameraMoveId = state.pendingCameraMoveId;
      unawaited(
        controller.animateTo(state.cameraTarget, zoom: state.cameraZoom),
      );
    }

    final List<Hazard> hazards = ref.read(hazardsControllerProvider).hazards;
    if (hazards.isNotEmpty) {
      unawaited(controller.setHazards(hazards));
    }
  }

  void _handleCameraIdle(MapViewportSnapshot snapshot) {
    if (!mounted) {
      return;
    }
    ref
        .read(hazardsControllerProvider.notifier)
        .onViewportIdle(
          center: snapshot.center,
          zoom: snapshot.zoom,
          bounds: snapshot.bounds,
        );
  }

  void _handleHazardTapped(Hazard hazard) {
    if (!mounted) {
      return;
    }
    unawaited(showHazardDetailSheet(context, hazard));
  }

  Future<void> _handleMapLongPressed(LatLngPoint point) async {
    if (_isPinReportSheetOpen || !mounted) {
      return;
    }
    _isPinReportSheetOpen = true;
    final HazardType? selectedType;
    try {
      selectedType = await showMapPinReportSheet(context);
    } finally {
      _isPinReportSheetOpen = false;
    }
    if (!mounted || selectedType == null) {
      return;
    }

    final ManualReportController controller = ref.read(
      manualReportControllerProvider.notifier,
    );
    if (ref.read(manualReportControllerProvider).isSubmitting) {
      return;
    }

    final bool hasSeenWarning = await controller.hasSeenSafetyWarning();
    if (!mounted) {
      return;
    }

    if (!hasSeenWarning) {
      final bool acknowledged = await showDriverSafetyWarningDialog(context);
      if (!mounted || !acknowledged) {
        return;
      }
      await controller.markSafetyWarningSeen();
      if (!mounted) {
        return;
      }
    }

    final ManualReportOutcome outcome = await controller.submitManualReportAt(
      selectedType,
      point,
    );
    if (!mounted) {
      return;
    }

    _showPinReportOutcomeFeedback(outcome);
  }

  void _showPinReportOutcomeFeedback(ManualReportOutcome outcome) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    switch (outcome) {
      case ManualReportQueued(:final Report report):
        final String localHazardId = 'local_${report.localId}';
        ref
            .read(hazardsControllerProvider.notifier)
            .recordLocalHazard(
              Hazard(
                id: localHazardId,
                type: report.type,
                position: LatLngPoint(
                  latitude: report.latitude,
                  longitude: report.longitude,
                ),
                confidence: 0.2,
                status: HazardStatus.unconfirmed,
                uniqueDevices: 1,
              ),
            );
        final String message = report.type == HazardType.pothole
            ? l10n.manualReportPotholeSuccess
            : l10n.manualReportBumpSuccess;
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(12, 0, 80, 108),
              duration: const Duration(seconds: 5),
              persist: false,
              content: Text(message),
              action: SnackBarAction(
                label: l10n.manualReportUndoAction,
                onPressed: () {
                  ref
                      .read(hazardsControllerProvider.notifier)
                      .removeLocalHazard(localHazardId);
                  unawaited(
                    ref
                        .read(manualReportControllerProvider.notifier)
                        .undoReport(report),
                  );
                },
              ),
            ),
          );
      case ManualReportThrottled():
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(12, 0, 80, 108),
              content: Text(l10n.manualReportThrottledMessage),
            ),
          );
      case ManualReportFailed():
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(12, 0, 80, 108),
              content: Text(l10n.manualReportFailedMessage),
            ),
          );
      case ManualReportLocationFailed():
      case ManualReportBusy():
        break;
    }
  }

  Future<void> _showRationaleSheet() async {
    if (_isRationaleSheetOpen || !mounted) {
      return;
    }
    _isRationaleSheetOpen = true;
    try {
      final bool accepted = await showLocationRationaleSheet(context);
      if (!mounted) {
        return;
      }
      if (accepted) {
        await ref
            .read(mapControllerProvider.notifier)
            .requestPermissionAfterRationale();
      }
    } finally {
      _isRationaleSheetOpen = false;
    }
  }

  void _showLocationError(LocationFailureReason reason) {
    if (!mounted) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String message = switch (reason) {
      LocationFailureReason.serviceDisabled =>
        l10n.locationServiceDisabledMessage,
      LocationFailureReason.permissionDenied =>
        l10n.locationDeniedBannerMessage,
      LocationFailureReason.unavailable => l10n.locationUnavailableMessage,
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;
    final MapViewState state = ref.watch(mapControllerProvider);
    final HazardsViewState hazardsState = ref.watch(hazardsControllerProvider);
    final MapViewBuilder mapViewBuilder = ref.watch(mapViewBuilderProvider);
    final bool showOfflineChip = !hazardsState.isBackendAvailable;

    ref.listen<MapViewState>(mapControllerProvider, (
      MapViewState? previous,
      MapViewState next,
    ) {
      final int prevRationale = previous?.rationaleRequestCount ?? 0;
      if (next.rationaleRequestCount > prevRationale) {
        unawaited(_showRationaleSheet());
      }

      if (next.pendingCameraMoveId > _appliedCameraMoveId &&
          _viewportController != null) {
        _appliedCameraMoveId = next.pendingCameraMoveId;
        unawaited(
          _viewportController!.animateTo(
            next.cameraTarget,
            zoom: next.cameraZoom,
          ),
        );
      }

      final int prevErrors = previous?.errorEventCount ?? 0;
      if (next.errorEventCount > prevErrors && next.errorReason != null) {
        _showLocationError(next.errorReason!);
      }
    });

    ref.listen<HazardsViewState>(hazardsControllerProvider, (
      HazardsViewState? previous,
      HazardsViewState next,
    ) {
      if (_viewportController != null && previous?.hazards != next.hazards) {
        unawaited(_viewportController!.setHazards(next.hazards));
      }
    });

    return Scaffold(
      drawer: const MapNavigationDrawer(),
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: <Widget>[
          Tooltip(
            message: l10n.switchLanguageTooltip,
            child: TextButton.icon(
              onPressed: () => ref.read(localeProvider.notifier).toggleLocale(),
              icon: const Icon(Icons.language),
              label: Text(l10n.currentLanguageLabel),
              style: TextButton.styleFrom(foregroundColor: colors.onSurface),
            ),
          ),
          IconButton(
            onPressed: () => unawaited(context.push(AppRoutes.settings)),
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.settingsTooltip,
          ),
        ],
      ),
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: mapViewBuilder(
              MapViewConfig(
                initialTarget: MapConstants.turkiyeCenter,
                initialZoom: MapConstants.turkiyeDefaultZoom,
                styleUrl: MapConstants.styleUrlForBrightness(isDark),
                myLocationEnabled: state.myLocationEnabled,
                onMapCreated: _handleMapCreated,
                onCameraIdle: _handleCameraIdle,
                onHazardTapped: _handleHazardTapped,
                onMapLongPressed: (LatLngPoint point) =>
                    unawaited(_handleMapLongPressed(point)),
              ),
            ),
          ),
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: SafeArea(
              bottom: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const ProximityAlertBanner(),
                  const AutoDetectedBanner(),
                  if (state.showDeniedBanner) ...<Widget>[
                    LocationDeniedBanner(
                      onOpenSettings: () => unawaited(
                        ref
                            .read(mapControllerProvider.notifier)
                            .openAppSettings(),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            DetectionToggleChip(),
                            FieldTestRecorderChip(),
                          ],
                        ),
                      ),
                      if (showOfflineChip) ...<Widget>[
                        const SizedBox(width: 8),
                        const OfflineStatusChip(),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Align(
                    alignment: Alignment.centerRight,
                    child: FloatingActionButton(
                      onPressed: state.isLocating
                          ? null
                          : () => unawaited(
                              ref
                                  .read(mapControllerProvider.notifier)
                                  .recenterOnUser(),
                            ),
                      tooltip: l10n.myLocationTooltip,
                      child: state.isLocating
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                              ),
                            )
                          : const Icon(Icons.my_location),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const ManualReportBar(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

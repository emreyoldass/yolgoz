import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/app/locale_provider.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/domain/map_constants.dart';
import 'package:yolgoz/features/map/presentation/location_denied_banner.dart';
import 'package:yolgoz/features/map/presentation/location_rationale_sheet.dart';
import 'package:yolgoz/features/map/presentation/map_providers.dart';
import 'package:yolgoz/features/map/presentation/map_view_builder.dart';

/// Full-screen map screen with permission rationale and Türkiye fallback.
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
    final MapViewState state = ref.watch(mapControllerProvider);
    final MapViewBuilder mapViewBuilder = ref.watch(mapViewBuilderProvider);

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

    return Scaffold(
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
        ],
      ),
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: mapViewBuilder(
              MapViewConfig(
                initialTarget: MapConstants.turkiyeCenter,
                initialZoom: MapConstants.turkiyeDefaultZoom,
                styleUrl: MapConstants.openFreeMapStyleUrl,
                myLocationEnabled: state.myLocationEnabled,
                onMapCreated: _handleMapCreated,
              ),
            ),
          ),
          if (state.showDeniedBanner)
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: SafeArea(
                bottom: false,
                child: LocationDeniedBanner(
                  onOpenSettings: () => unawaited(
                    ref.read(mapControllerProvider.notifier).openAppSettings(),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: state.isLocating
            ? null
            : () => unawaited(
                ref.read(mapControllerProvider.notifier).recenterOnUser(),
              ),
        tooltip: l10n.myLocationTooltip,
        child: state.isLocating
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            : const Icon(Icons.my_location),
      ),
    );
  }
}

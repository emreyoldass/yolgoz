import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yolgoz/features/map/data/geolocator_location_repository.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/domain/location_repository.dart';
import 'package:yolgoz/features/map/domain/map_constants.dart';
import 'package:yolgoz/features/map/presentation/map_view_builder.dart';

/// Provides the [LocationRepository] implementation.
final Provider<LocationRepository> locationRepositoryProvider =
    Provider<LocationRepository>((Ref ref) {
      return const GeolocatorLocationRepository();
    });

/// Provides the [MapViewBuilder] seam so tests can swap out MapLibre.
final Provider<MapViewBuilder> mapViewBuilderProvider =
    Provider<MapViewBuilder>((Ref ref) => buildMapLibreMapView);

/// Immutable state for the map screen and location permission flow.
final class MapViewState {
  /// Creates a [MapViewState].
  const MapViewState({
    this.permissionStatus,
    this.cameraTarget = MapConstants.turkiyeCenter,
    this.cameraZoom = MapConstants.turkiyeDefaultZoom,
    this.isLocating = false,
    this.rationaleRequestCount = 0,
    this.errorReason,
    this.errorEventCount = 0,
    this.pendingCameraMoveId = 0,
  });

  /// Latest foreground location permission, or `null` before first check.
  final LocationPermissionStatus? permissionStatus;

  /// Current target coordinate for the map camera.
  final LatLngPoint cameraTarget;

  /// Current zoom level for the map camera.
  final double cameraZoom;

  /// Whether a one-shot location fix is currently running.
  final bool isLocating;

  /// Incremented whenever the UI should show the permission rationale sheet.
  final int rationaleRequestCount;

  /// Most recent location failure reason, if any.
  final LocationFailureReason? errorReason;

  /// Incremented whenever a new non-blocking error message should be shown.
  final int errorEventCount;

  /// Incremented whenever the camera should animate to [cameraTarget]/[cameraZoom].
  final int pendingCameraMoveId;

  /// Whether the native user-location puck layer should be enabled.
  bool get myLocationEnabled =>
      permissionStatus == LocationPermissionStatus.granted;

  /// Whether the non-blocking denied-permission banner should be displayed.
  bool get showDeniedBanner =>
      permissionStatus == LocationPermissionStatus.denied ||
      permissionStatus == LocationPermissionStatus.deniedForever;

  /// Returns a copy of this state with updated fields.
  MapViewState copyWith({
    LocationPermissionStatus? permissionStatus,
    LatLngPoint? cameraTarget,
    double? cameraZoom,
    bool? isLocating,
    int? rationaleRequestCount,
    LocationFailureReason? errorReason,
    bool clearError = false,
    int? errorEventCount,
    int? pendingCameraMoveId,
  }) {
    return MapViewState(
      permissionStatus: permissionStatus ?? this.permissionStatus,
      cameraTarget: cameraTarget ?? this.cameraTarget,
      cameraZoom: cameraZoom ?? this.cameraZoom,
      isLocating: isLocating ?? this.isLocating,
      rationaleRequestCount:
          rationaleRequestCount ?? this.rationaleRequestCount,
      errorReason: clearError ? null : (errorReason ?? this.errorReason),
      errorEventCount: errorEventCount ?? this.errorEventCount,
      pendingCameraMoveId: pendingCameraMoveId ?? this.pendingCameraMoveId,
    );
  }
}

/// Manages map permission flow, fallback camera, and user centering.
final class MapController extends Notifier<MapViewState> {
  late LocationRepository _repository;
  bool _initialized = false;
  bool _isInitializing = false;
  bool _isRequestingPermission = false;

  @override
  MapViewState build() {
    _repository = ref.watch(locationRepositoryProvider);
    _initialized = false;
    _isInitializing = false;
    _isRequestingPermission = false;
    return const MapViewState();
  }

  /// Checks permission on startup and either centers or prompts with rationale.
  Future<void> initialize() async {
    if (_initialized || _isInitializing) {
      return;
    }
    _isInitializing = true;
    try {
      final LocationPermissionStatus status = await _repository
          .checkPermission();
      if (!ref.mounted) {
        return;
      }
      _initialized = true;
      switch (status) {
        case LocationPermissionStatus.granted:
          state = state.copyWith(permissionStatus: status);
          await _centerOnCurrentLocation();
        case LocationPermissionStatus.denied:
          state = state.copyWith(
            permissionStatus: status,
            rationaleRequestCount: state.rationaleRequestCount + 1,
          );
        case LocationPermissionStatus.deniedForever:
          state = state.copyWith(permissionStatus: status);
      }
    } finally {
      _isInitializing = false;
    }
  }

  /// Triggers the in-app permission rationale sheet when permission is missing.
  void openPermissionRationale() {
    if (state.permissionStatus == LocationPermissionStatus.granted) {
      return;
    }
    state = state.copyWith(
      rationaleRequestCount: state.rationaleRequestCount + 1,
    );
  }

  /// Requests OS location permission after the user accepts the rationale.
  Future<void> requestPermissionAfterRationale() async {
    if (_isRequestingPermission) {
      return;
    }
    _isRequestingPermission = true;
    try {
      final LocationPermissionStatus status = await _repository
          .requestPermission();
      if (!ref.mounted) {
        return;
      }
      state = state.copyWith(permissionStatus: status);
      if (status == LocationPermissionStatus.granted) {
        await _centerOnCurrentLocation();
      }
    } finally {
      _isRequestingPermission = false;
    }
  }

  /// Handles taps on the "My Location" FAB across all permission states.
  Future<void> recenterOnUser() async {
    switch (state.permissionStatus) {
      case LocationPermissionStatus.granted:
        await _centerOnCurrentLocation();
      case LocationPermissionStatus.denied || null:
        openPermissionRationale();
      case LocationPermissionStatus.deniedForever:
        await openAppSettings();
    }
  }

  /// Opens the operating system's settings page for YolGöz.
  Future<void> openAppSettings() async {
    await _repository.openAppSettings();
  }

  /// Re-checks permission when returning from OS settings.
  Future<void> refreshPermissionOnResume() async {
    if (!_initialized || _isInitializing || _isRequestingPermission) {
      return;
    }
    final LocationPermissionStatus current = await _repository
        .checkPermission();
    if (!ref.mounted || current == state.permissionStatus) {
      return;
    }
    state = state.copyWith(permissionStatus: current);
    if (current == LocationPermissionStatus.granted) {
      await _centerOnCurrentLocation();
    }
  }

  Future<void> _centerOnCurrentLocation() async {
    if (state.isLocating) {
      return;
    }
    state = state.copyWith(isLocating: true, clearError: true);
    final LocationFixResult result = await _repository.getCurrentPosition();
    if (!ref.mounted) {
      return;
    }
    switch (result) {
      case LocationFixSuccess(:final LatLngPoint point):
        state = state.copyWith(
          isLocating: false,
          cameraTarget: point,
          cameraZoom: MapConstants.userLocationZoom,
          pendingCameraMoveId: state.pendingCameraMoveId + 1,
          clearError: true,
        );
      case LocationFixFailure(:final LocationFailureReason reason):
        state = state.copyWith(
          isLocating: false,
          errorReason: reason,
          errorEventCount: state.errorEventCount + 1,
        );
    }
  }
}

/// Provides the [MapController] and its [MapViewState].
final NotifierProvider<MapController, MapViewState> mapControllerProvider =
    NotifierProvider<MapController, MapViewState>(MapController.new);

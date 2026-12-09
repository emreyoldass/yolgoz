import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/domain/location_repository.dart';

/// [LocationRepository] implementation backed by the `geolocator` plugin.
final class GeolocatorLocationRepository implements LocationRepository {
  /// Creates a [GeolocatorLocationRepository].
  ///
  /// An optional [platform] override may be supplied for unit testing.
  const GeolocatorLocationRepository({
    GeolocatorPlatform? platform,
    this.positionTimeout = const Duration(seconds: 10),
  }) : _platformOverride = platform;

  final GeolocatorPlatform? _platformOverride;

  /// Timeout applied when acquiring a fresh GPS position fix.
  final Duration positionTimeout;

  GeolocatorPlatform get _platform =>
      _platformOverride ?? GeolocatorPlatform.instance;

  @override
  Future<LocationPermissionStatus> checkPermission() async {
    final LocationPermission permission = await _platform.checkPermission();
    return _mapPermission(permission);
  }

  @override
  Future<LocationPermissionStatus> requestPermission() async {
    try {
      final LocationPermission permission = await _platform.requestPermission();
      return _mapPermission(permission);
    } on PermissionRequestInProgressException {
      return checkPermission();
    }
  }

  @override
  Future<bool> isLocationServiceEnabled() {
    return _platform.isLocationServiceEnabled();
  }

  @override
  Future<LocationFixResult> getCurrentPosition() async {
    final bool serviceEnabled = await _platform.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return const LocationFixFailure(
        reason: LocationFailureReason.serviceDisabled,
        failure: UnexpectedFailure('Location services are disabled.'),
      );
    }

    final LocationPermissionStatus permission = await checkPermission();
    if (permission != LocationPermissionStatus.granted) {
      return const LocationFixFailure(
        reason: LocationFailureReason.permissionDenied,
        failure: UnexpectedFailure('Foreground location permission is denied.'),
      );
    }

    try {
      final Position position = await _platform.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: positionTimeout,
        ),
      );
      return LocationFixSuccess(
        LatLngPoint(latitude: position.latitude, longitude: position.longitude),
      );
    } on LocationServiceDisabledException catch (error) {
      return LocationFixFailure(
        reason: LocationFailureReason.serviceDisabled,
        failure: UnexpectedFailure(
          'Location services were disabled during lookup.',
          cause: error,
        ),
      );
    } on PermissionDeniedException catch (error) {
      return LocationFixFailure(
        reason: LocationFailureReason.permissionDenied,
        failure: UnexpectedFailure(
          'Location permission was denied during lookup.',
          cause: error,
        ),
      );
    } on TimeoutException catch (error) {
      final LatLngPoint? fallback = await _tryLastKnownPosition();
      if (fallback != null) {
        return LocationFixSuccess(fallback);
      }
      return LocationFixFailure(
        reason: LocationFailureReason.unavailable,
        failure: UnexpectedFailure('Location lookup timed out.', cause: error),
      );
    } catch (error) {
      return LocationFixFailure(
        reason: LocationFailureReason.unavailable,
        failure: UnexpectedFailure('Failed to acquire location.', cause: error),
      );
    }
  }

  @override
  Future<bool> openAppSettings() {
    return _platform.openAppSettings();
  }

  Future<LatLngPoint?> _tryLastKnownPosition() async {
    try {
      final Position? lastKnown = await _platform.getLastKnownPosition();
      if (lastKnown == null) {
        return null;
      }
      return LatLngPoint(
        latitude: lastKnown.latitude,
        longitude: lastKnown.longitude,
      );
    } catch (_) {
      return null;
    }
  }

  LocationPermissionStatus _mapPermission(LocationPermission permission) {
    return switch (permission) {
      LocationPermission.whileInUse ||
      LocationPermission.always => LocationPermissionStatus.granted,
      LocationPermission.deniedForever =>
        LocationPermissionStatus.deniedForever,
      LocationPermission.denied ||
      LocationPermission.unableToDetermine => LocationPermissionStatus.denied,
    };
  }
}

import 'package:yolgoz/features/map/domain/location_permission_status.dart';

/// Pure-Dart abstraction for foreground location permission and one-shot fixes.
abstract interface class LocationRepository {
  /// Checks the current foreground location permission without prompting.
  Future<LocationPermissionStatus> checkPermission();

  /// Requests foreground location permission from the operating system.
  Future<LocationPermissionStatus> requestPermission();

  /// Returns whether device-wide location services are enabled.
  Future<bool> isLocationServiceEnabled();

  /// Retrieves a single current location fix without continuous tracking.
  Future<LocationFixResult> getCurrentPosition();

  /// Opens the operating system's settings page for this application.
  Future<bool> openAppSettings();
}

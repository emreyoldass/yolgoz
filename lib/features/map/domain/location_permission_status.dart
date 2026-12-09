import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

/// Foreground location permission state in pure Dart.
enum LocationPermissionStatus {
  /// Permission has not been granted yet and may still be requested.
  denied,

  /// Permission was permanently denied; user must enable it in app settings.
  deniedForever,

  /// Foreground location access is granted.
  granted,
}

/// Categorizes why a one-shot location fix could not be retrieved.
enum LocationFailureReason {
  /// Device-wide location services (GPS) are turned off.
  serviceDisabled,

  /// App does not hold foreground location permission.
  permissionDenied,

  /// Position lookup timed out or failed unexpectedly.
  unavailable,
}

/// Outcome of a one-shot device location lookup.
sealed class LocationFixResult {
  /// Base constructor for [LocationFixResult].
  const LocationFixResult();
}

/// A current position fix was resolved successfully.
final class LocationFixSuccess extends LocationFixResult {
  /// Creates a [LocationFixSuccess] carrying [point].
  const LocationFixSuccess(this.point);

  /// Current device position.
  final LatLngPoint point;
}

/// Reading a current position fix did not succeed.
final class LocationFixFailure extends LocationFixResult {
  /// Creates a [LocationFixFailure] with a structured [reason] and [failure].
  const LocationFixFailure({required this.reason, required this.failure});

  /// Structured category for localized UI feedback.
  final LocationFailureReason reason;

  /// Underlying typed failure for explicit error handling.
  final Failure failure;
}

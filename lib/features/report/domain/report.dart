import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/report/domain/report_source.dart';

const Object _unset = Object();

/// Immutable discrete road hazard report queued locally before backend sync.
final class Report {
  /// Creates an immutable [Report].
  const Report({
    required this.localId,
    required this.type,
    required this.source,
    required this.latitude,
    required this.longitude,
    required this.createdAt,
    this.magnitude,
    this.speedKmh,
  });

  /// Minimum valid WGS84 latitude in degrees.
  static const double minLatitude = -90.0;

  /// Maximum valid WGS84 latitude in degrees.
  static const double maxLatitude = 90.0;

  /// Minimum valid WGS84 longitude in degrees.
  static const double minLongitude = -180.0;

  /// Maximum valid WGS84 longitude in degrees.
  static const double maxLongitude = 180.0;

  /// Maximum accepted vehicle speed in km/h matching backend check constraints.
  static const double maxSpeedKmh = 250.0;

  /// Client-generated unique identifier used for local queue management and undo.
  final String localId;

  /// Hazard category (`pothole` or `bump`).
  final HazardType type;

  /// Whether this report originated from sensors or a manual user tap.
  final ReportSource source;

  /// WGS84 latitude in decimal degrees (`-90..90`).
  final double latitude;

  /// WGS84 longitude in decimal degrees (`-180..180`).
  final double longitude;

  /// Optional vertical acceleration spike magnitude for sensor detections.
  final double? magnitude;

  /// Optional vehicle speed in km/h at the moment of the report.
  final double? speedKmh;

  /// Timestamp when the report was created on the device.
  final DateTime createdAt;

  /// Validates domain and backend input invariants without throwing.
  ///
  /// Returns `null` when valid, or a [ValidationFailure] without exposing
  /// raw coordinates.
  ValidationFailure? validate() {
    if (localId.trim().isEmpty) {
      return const ValidationFailure('Report localId must not be empty.');
    }
    if (!latitude.isFinite ||
        latitude < minLatitude ||
        latitude > maxLatitude) {
      return const ValidationFailure(
        'Report latitude must be a finite value between -90 and 90.',
      );
    }
    if (!longitude.isFinite ||
        longitude < minLongitude ||
        longitude > maxLongitude) {
      return const ValidationFailure(
        'Report longitude must be a finite value between -180 and 180.',
      );
    }
    final double? mag = magnitude;
    if (mag != null && (!mag.isFinite || mag < 0)) {
      return const ValidationFailure(
        'Report magnitude must be non-negative and finite.',
      );
    }
    final double? speed = speedKmh;
    if (speed != null &&
        (!speed.isFinite || speed < 0 || speed > maxSpeedKmh)) {
      return const ValidationFailure(
        'Report speedKmh must be between 0 and 250.',
      );
    }
    return null;
  }

  /// Returns a copy of this [Report] with the given fields replaced.
  Report copyWith({
    String? localId,
    HazardType? type,
    ReportSource? source,
    double? latitude,
    double? longitude,
    Object? magnitude = _unset,
    Object? speedKmh = _unset,
    DateTime? createdAt,
  }) {
    return Report(
      localId: localId ?? this.localId,
      type: type ?? this.type,
      source: source ?? this.source,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      magnitude: identical(magnitude, _unset)
          ? this.magnitude
          : magnitude as double?,
      speedKmh: identical(speedKmh, _unset)
          ? this.speedKmh
          : speedKmh as double?,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is Report &&
        other.localId == localId &&
        other.type == type &&
        other.source == source &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.magnitude == magnitude &&
        other.speedKmh == speedKmh &&
        other.createdAt.toUtc().microsecondsSinceEpoch ==
            createdAt.toUtc().microsecondsSinceEpoch;
  }

  @override
  int get hashCode => Object.hash(
    localId,
    type,
    source,
    latitude,
    longitude,
    magnitude,
    speedKmh,
    createdAt.toUtc().microsecondsSinceEpoch,
  );

  /// Redacts coordinates to uphold location privacy rules.
  @override
  String toString() =>
      'Report(localId: $localId, type: ${type.wireValue}, '
      'source: ${source.wireValue}, createdAt: ${createdAt.toUtc().toIso8601String()})';
}

import 'dart:math' as math;

import 'package:yolgoz/core/config/alert_config.dart';
import 'package:yolgoz/features/alerts/domain/proximity_alert.dart';
import 'package:yolgoz/features/detection/domain/gps_fix.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';

/// Pure-Dart proximity & forward-bearing engine for driver hazard warnings.
///
/// Evaluates a transient [GpsFix] against known [Hazard]s without storing any
/// route history or continuous location trace.
final class ProximityAlertEngine {
  /// Creates a [ProximityAlertEngine] governed by [config].
  ProximityAlertEngine({this.config = AlertConfig.defaults});

  static const double _earthRadiusM = 6371000.0;

  /// Thresholds controlling distance, speed, heading cone, and cooldown.
  final AlertConfig config;

  final Map<String, DateTime> _lastAlertedAt = <String, DateTime>{};

  /// Evaluates [position] against [hazards] and returns the closest eligible
  /// [ProximityAlert], or `null` if no hazard should warn the driver.
  ///
  /// When [headingDeg] is provided and finite (0° = North, clockwise), only
  /// hazards within `±config.maxHeadingDeltaDeg` ahead are eligible.
  ProximityAlert? evaluate({
    required GpsFix position,
    required List<Hazard> hazards,
    double? headingDeg,
  }) {
    if (!position.isValid || position.speedKmh < config.minSpeedKmh) {
      return null;
    }

    final DateTime now = position.timestamp.toUtc();
    final bool filterByHeading = headingDeg != null && headingDeg.isFinite;

    Hazard? closestHazard;
    double closestDistanceM = double.infinity;

    for (final Hazard hazard in hazards) {
      if (config.onlyConfirmedHazards && hazard.status != HazardStatus.active) {
        continue;
      }

      if (_isInCooldown(hazard.id, now)) {
        continue;
      }

      final double distanceM = haversineDistanceMeters(
        position.latitude,
        position.longitude,
        hazard.position.latitude,
        hazard.position.longitude,
      );
      if (!distanceM.isFinite || distanceM > config.alertRadiusM) {
        continue;
      }

      if (filterByHeading && distanceM > 0.0) {
        final double bearingDeg = initialBearingDegrees(
          position.latitude,
          position.longitude,
          hazard.position.latitude,
          hazard.position.longitude,
        );
        final double deltaDeg = angularDifferenceDegrees(
          headingDeg,
          bearingDeg,
        );
        if (deltaDeg > config.maxHeadingDeltaDeg) {
          continue;
        }
      }

      if (distanceM < closestDistanceM) {
        closestDistanceM = distanceM;
        closestHazard = hazard;
      }
    }

    if (closestHazard == null) {
      return null;
    }

    _lastAlertedAt[closestHazard.id] = now;
    return ProximityAlert(
      hazard: closestHazard,
      distanceMeters: closestDistanceM,
      triggeredAt: now,
    );
  }

  /// Clears per-hazard cooldown memory.
  void reset() {
    _lastAlertedAt.clear();
  }

  bool _isInCooldown(String hazardId, DateTime now) {
    final DateTime? lastAlerted = _lastAlertedAt[hazardId];
    if (lastAlerted == null) {
      return false;
    }
    return now.difference(lastAlerted) < config.cooldownDuration;
  }

  /// Computes great-circle distance in meters between two WGS84 coordinates.
  static double haversineDistanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    final double dLat = _toRadians(lat2 - lat1);
    final double dLng = _toRadians(lng2 - lng1);
    final double rLat1 = _toRadians(lat1);
    final double rLat2 = _toRadians(lat2);

    final double sinHalfLat = math.sin(dLat / 2.0);
    final double sinHalfLng = math.sin(dLng / 2.0);
    final double a =
        sinHalfLat * sinHalfLat +
        math.cos(rLat1) * math.cos(rLat2) * sinHalfLng * sinHalfLng;
    final double clampedA = a.clamp(0.0, 1.0);
    final double c =
        2.0 * math.atan2(math.sqrt(clampedA), math.sqrt(1.0 - clampedA));
    return _earthRadiusM * c;
  }

  /// Computes initial forward bearing in degrees `[0, 360)` from point 1 to 2.
  static double initialBearingDegrees(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    final double rLat1 = _toRadians(lat1);
    final double rLat2 = _toRadians(lat2);
    final double dLng = _toRadians(lng2 - lng1);

    final double y = math.sin(dLng) * math.cos(rLat2);
    final double x =
        math.cos(rLat1) * math.sin(rLat2) -
        math.sin(rLat1) * math.cos(rLat2) * math.cos(dLng);
    final double bearingDeg = _toDegrees(math.atan2(y, x));
    return (bearingDeg + 360.0) % 360.0;
  }

  /// Computes the smallest angular difference in degrees `[0, 180]`.
  static double angularDifferenceDegrees(double headingDeg, double bearingDeg) {
    final double normalized =
        ((headingDeg - bearingDeg) % 360.0 + 360.0) % 360.0;
    return normalized > 180.0 ? 360.0 - normalized : normalized;
  }

  static double _toRadians(double degrees) => degrees * math.pi / 180.0;

  static double _toDegrees(double radians) => radians * 180.0 / math.pi;
}

import 'dart:collection';
import 'dart:math' as math;

import 'package:yolgoz/core/config/detection_config.dart';
import 'package:yolgoz/features/detection/domain/accel_sample.dart';
import 'package:yolgoz/features/detection/domain/classifier/hazard_classifier.dart';
import 'package:yolgoz/features/detection/domain/detected_hazard_event.dart';
import 'package:yolgoz/features/detection/domain/filters/vertical_accel_filter.dart';
import 'package:yolgoz/features/detection/domain/gps_fix.dart';

/// Stateful pure-Dart pipeline converting accelerometer + GPS streams into hazards.
///
/// Enforces:
/// 1. Gravity removal + orientation-independent vertical projection.
/// 2. Sliding ~1 s window classification (pothole vs speed bump).
/// 3. Speed (`>= 15 km/h`), GPS accuracy (`<= 25 m`), and GPS freshness gates.
/// 4. Spatial + temporal debounce (`2 s` and `10 m`).
final class DetectionPipeline {
  /// Creates a [DetectionPipeline] configured by [config].
  DetectionPipeline({this.config = DetectionConfig.defaults})
    : _filter = VerticalAccelFilter(config: config),
      _classifier = HazardWindowClassifier(config: config);

  static const double _earthRadiusM = 6371000.0;

  /// Thresholds governing filtering, classification, gating, and debounce.
  final DetectionConfig config;

  final VerticalAccelFilter _filter;
  final HazardWindowClassifier _classifier;
  final Queue<FilteredAccelSample> _window = Queue<FilteredAccelSample>();

  DetectedHazardEvent? _lastEvent;

  /// Feeds one [sample] and the latest [gpsFix] through the detection pipeline.
  ///
  /// Returns a [DetectedHazardEvent] when a hazard passes all gates, else `null`.
  DetectedHazardEvent? process(AccelSample sample, {GpsFix? gpsFix}) {
    final FilteredAccelSample? filtered = _filter.apply(sample);
    if (filtered == null) {
      return null;
    }

    final DateTime now = filtered.timestamp;
    _window.addLast(filtered);
    final DateTime windowStart = now.subtract(config.windowDuration);
    while (_window.isNotEmpty &&
        _window.first.timestamp.isBefore(windowStart)) {
      _window.removeFirst();
    }

    if (gpsFix == null || !_passesGpsGates(gpsFix, now)) {
      return null;
    }

    final HazardClassification? classification = _classifier.classifyWindow(
      _window.toList(growable: false),
    );
    if (classification == null) {
      return null;
    }

    if (_isDebounced(gpsFix: gpsFix, now: now)) {
      return null;
    }

    final DetectedHazardEvent event = DetectedHazardEvent(
      type: classification.type,
      magnitude: classification.magnitude,
      speedKmh: gpsFix.speedKmh,
      latitude: gpsFix.latitude,
      longitude: gpsFix.longitude,
      accuracyM: gpsFix.accuracyM,
      timestamp: now,
    );
    _lastEvent = event;
    _window.clear();
    return event;
  }

  /// Resets filter state, sliding window, and debounce memory.
  void reset() {
    _filter.reset();
    _window.clear();
    _lastEvent = null;
  }

  bool _passesGpsGates(GpsFix fix, DateTime sampleTime) {
    if (!fix.isValid) {
      return false;
    }
    if (fix.speedKmh < config.minSpeedKmh) {
      return false;
    }
    if (fix.accuracyM > config.maxGpsAccuracyM) {
      return false;
    }
    final Duration fixAge = sampleTime.difference(fix.timestamp.toUtc()).abs();
    if (fixAge > config.maxGpsAge) {
      return false;
    }
    return true;
  }

  bool _isDebounced({required GpsFix gpsFix, required DateTime now}) {
    final DetectedHazardEvent? previous = _lastEvent;
    if (previous == null) {
      return false;
    }
    final Duration elapsed = now.difference(previous.timestamp);
    if (elapsed < config.debounceDuration) {
      return true;
    }
    final double distanceM = haversineDistanceMeters(
      previous.latitude,
      previous.longitude,
      gpsFix.latitude,
      gpsFix.longitude,
    );
    return distanceM < config.debounceDistanceM;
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
    final double c = 2.0 * math.atan2(math.sqrt(a), math.sqrt(1.0 - a));
    return _earthRadiusM * c;
  }

  static double _toRadians(double degrees) => degrees * math.pi / 180.0;
}

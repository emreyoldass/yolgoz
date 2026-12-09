import 'dart:async';

import 'package:yolgoz/core/config/detection_config.dart';
import 'package:yolgoz/features/detection/domain/gps_fix.dart';

/// Motion/vehicle activity gate used to pause high-rate sensing when stationary.
abstract interface class ActivityGate {
  /// Whether the device is currently considered moving in a vehicle.
  bool get isInVehicle;

  /// Broadcast stream emitting transitions of [isInVehicle].
  Stream<bool> get inVehicleStream;

  /// Evaluates the latest transient [fix] to update motion state.
  ///
  /// Implementations must never persist or log raw coordinates from [fix].
  void evaluate(GpsFix fix);

  /// Resets internal motion tracking state.
  void reset();

  /// Releases internal resources.
  Future<void> dispose();
}

/// Default speed-based battery gate that pauses sensing while stationary.
///
/// Pauses (`isInVehicle == false`) once speed remains below [minSpeedKmh] for
/// at least [stationaryIdleWindow], and resumes immediately when speed reaches
/// or exceeds [minSpeedKmh].
final class SpeedStationaryActivityGate implements ActivityGate {
  /// Creates a [SpeedStationaryActivityGate].
  SpeedStationaryActivityGate({
    double? minSpeedKmh,
    this.stationaryIdleWindow = const Duration(seconds: 15),
    bool initiallyInVehicle = true,
  }) : minSpeedKmh = minSpeedKmh ?? DetectionConfig.defaults.minSpeedKmh,
       _initiallyInVehicle = initiallyInVehicle,
       _isInVehicle = initiallyInVehicle;

  /// Minimum speed in km/h required to be considered moving in a vehicle.
  final double minSpeedKmh;

  /// Continuous duration below [minSpeedKmh] before pausing accelerometer use.
  final Duration stationaryIdleWindow;

  final bool _initiallyInVehicle;
  final StreamController<bool> _controller = StreamController<bool>.broadcast();

  bool _isInVehicle;
  DateTime? _stationarySince;
  bool _disposed = false;

  @override
  bool get isInVehicle => _isInVehicle;

  @override
  Stream<bool> get inVehicleStream => _controller.stream;

  @override
  void evaluate(GpsFix fix) {
    if (_disposed || !fix.isValid) {
      return;
    }

    final DateTime fixTime = fix.timestamp.toUtc();
    if (fix.speedKmh >= minSpeedKmh) {
      _stationarySince = null;
      _setInVehicle(true);
      return;
    }

    final DateTime? since = _stationarySince;
    if (since == null || fixTime.isBefore(since)) {
      _stationarySince = fixTime;
      if (stationaryIdleWindow == Duration.zero) {
        _setInVehicle(false);
      }
      return;
    }

    if (fixTime.difference(since) >= stationaryIdleWindow) {
      _setInVehicle(false);
    }
  }

  @override
  void reset() {
    _stationarySince = null;
    _isInVehicle = _initiallyInVehicle;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    await _controller.close();
  }

  void _setInVehicle(bool next) {
    if (_isInVehicle == next || _disposed) {
      return;
    }
    _isInVehicle = next;
    _controller.add(next);
  }
}

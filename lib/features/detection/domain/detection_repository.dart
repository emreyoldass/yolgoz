import 'package:yolgoz/features/detection/domain/detected_hazard_event.dart';
import 'package:yolgoz/features/detection/domain/detection_status.dart';

/// Pure-Dart contract for controlling automatic hazard detection.
abstract interface class DetectionRepository {
  /// Current lifecycle status of automatic detection.
  DetectionStatus get currentStatus;

  /// Stream of [DetectionStatus] transitions.
  Stream<DetectionStatus> get statusStream;

  /// Broadcast stream of confirmed road hazard events emitted while running.
  Stream<DetectedHazardEvent> get detectedEventsStream;

  /// Starts automatic detection if permitted and supported.
  Future<void> start();

  /// Stops automatic detection and releases all sensor/GPS subscriptions.
  Future<void> stop();
}

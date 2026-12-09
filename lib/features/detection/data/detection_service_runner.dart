import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

/// Immutable notification content shown while the detection foreground service runs.
///
/// UI callers should pass localized strings (for example from `AppLocalizations`)
/// so no user-facing copy is hardcoded in the data layer.
final class DetectionNotificationConfig {
  /// Creates a [DetectionNotificationConfig].
  const DetectionNotificationConfig({
    required this.title,
    required this.text,
    this.channelName = defaultChannelName,
    this.channelDescription,
  });

  /// Default Android notification channel name when not supplied by UI.
  static const String defaultChannelName = 'YolGöz';

  /// Fallback notification configuration when detection is started without
  /// explicit localized copy from the UI layer.
  static const DetectionNotificationConfig fallback =
      DetectionNotificationConfig(title: 'YolGöz', text: '');

  /// Ongoing notification title.
  final String title;

  /// Ongoing notification body text.
  final String text;

  /// Android notification channel display name.
  final String channelName;

  /// Optional Android notification channel description.
  final String? channelDescription;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DetectionNotificationConfig &&
          title == other.title &&
          text == other.text &&
          channelName == other.channelName &&
          channelDescription == other.channelDescription;

  @override
  int get hashCode => Object.hash(title, text, channelName, channelDescription);
}

/// Platform abstraction for starting and stopping the background detection service.
abstract interface class DetectionServiceRunner {
  /// Whether this platform supports running a foreground detection service.
  bool get isSupported;

  /// Whether the foreground service is currently active.
  bool get isRunning;

  /// Reactive stream of foreground service running state transitions.
  Stream<bool> get isRunningStream;

  /// Starts the foreground service with [notification] content.
  ///
  /// Returns `true` if the service is active after the call, or `false` if the
  /// platform is unsupported or startup failed.
  Future<bool> start(DetectionNotificationConfig notification);

  /// Stops the foreground service and clears its notification and resources.
  Future<void> stop();

  /// Releases stream resources held by this runner.
  Future<void> dispose();
}

/// Android foreground service runner backed by `flutter_foreground_task`.
///
/// Configures a silent, low-importance notification channel (`yolgoz_detection`),
/// disables boot/update auto-start and wake locks, and stops with task removal.
/// On non-Android platforms (Windows/web/iOS) all operations are graceful no-ops.
final class ForegroundTaskDetectionRunner implements DetectionServiceRunner {
  /// Creates a [ForegroundTaskDetectionRunner].
  ///
  /// [isSupported] defaults to `true` only on Android.
  ForegroundTaskDetectionRunner({bool? isSupported})
    : _isSupported = isSupported ?? _defaultIsSupported;

  /// Android notification channel ID for automatic hazard detection.
  static const String notificationChannelId = 'yolgoz_detection';

  /// Stable foreground notification ID for detection service updates.
  static const int serviceId = 1001;

  static bool get _defaultIsSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  final bool _isSupported;
  final StreamController<bool> _runningController =
      StreamController<bool>.broadcast();

  bool _isRunning = false;
  bool _disposed = false;

  @override
  bool get isSupported => _isSupported;

  @override
  bool get isRunning => _isRunning;

  @override
  Stream<bool> get isRunningStream => _runningController.stream;

  @override
  Future<bool> start(DetectionNotificationConfig notification) async {
    if (_disposed || !_isSupported) {
      return false;
    }
    if (_isRunning) {
      return true;
    }

    try {
      if (await FlutterForegroundTask.isRunningService) {
        _setRunning(true);
        return true;
      }

      FlutterForegroundTask.init(
        androidNotificationOptions: AndroidNotificationOptions(
          channelId: notificationChannelId,
          channelName: notification.channelName,
          channelDescription: notification.channelDescription,
          channelImportance: NotificationChannelImportance.LOW,
          priority: NotificationPriority.LOW,
          enableVibration: false,
          playSound: false,
          onlyAlertOnce: true,
        ),
        iosNotificationOptions: const IOSNotificationOptions(
          showNotification: false,
          playSound: false,
        ),
        foregroundTaskOptions: ForegroundTaskOptions(
          eventAction: ForegroundTaskEventAction.nothing(),
          autoRunOnBoot: false,
          autoRunOnMyPackageReplaced: false,
          allowWakeLock: false,
          allowWifiLock: false,
          allowAutoRestart: false,
          stopWithTask: true,
        ),
      );

      final ServiceRequestResult result =
          await FlutterForegroundTask.startService(
            serviceId: serviceId,
            serviceTypes: const <ForegroundServiceTypes>[
              ForegroundServiceTypes.location,
            ],
            notificationTitle: notification.title,
            notificationText: notification.text,
          );

      final bool started = result is ServiceRequestSuccess;
      _setRunning(started);
      return started;
    } catch (_) {
      _setRunning(false);
      return false;
    }
  }

  @override
  Future<void> stop() async {
    if (_disposed || !_isSupported) {
      return;
    }

    try {
      if (_isRunning || await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.stopService();
      }
    } catch (_) {
      // Best-effort shutdown; state is reset in finally.
    } finally {
      _setRunning(false);
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    await stop();
    _disposed = true;
    await _runningController.close();
  }

  void _setRunning(bool next) {
    if (_isRunning == next || _disposed) {
      return;
    }
    _isRunning = next;
    _runningController.add(next);
  }
}

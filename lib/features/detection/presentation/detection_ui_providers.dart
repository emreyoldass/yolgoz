import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yolgoz/features/detection/data/detection_providers.dart';
import 'package:yolgoz/features/detection/data/detection_service_runner.dart';
import 'package:yolgoz/features/detection/data/foreground_detection_repository.dart';
import 'package:yolgoz/features/detection/domain/detection_repository.dart';
import 'package:yolgoz/features/detection/domain/detection_status.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/domain/location_repository.dart';
import 'package:yolgoz/features/map/presentation/map_providers.dart';

/// Callback that checks or requests OS notification permission for the
/// foreground detection service.
typedef NotificationPermissionRequester = Future<bool> Function();

/// Provides whether automatic background detection is supported on this platform.
///
/// Evaluated without eagerly instantiating [detectionRepositoryProvider] so
/// initial map rendering does not spin up report-sync or sensor dependencies.
final Provider<bool> detectionPlatformSupportedProvider = Provider<bool>((
  Ref ref,
) {
  return !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
});

/// Provides the notification permission requester used before starting
/// automatic background detection.
///
/// Defaults gracefully to granted so platforms without runtime notification
/// prompts and widget tests without overrides behave predictably.
final Provider<NotificationPermissionRequester>
notificationPermissionRequesterProvider =
    Provider<NotificationPermissionRequester>((Ref ref) {
      return () async => true;
    });

/// Outcome of attempting to toggle automatic hazard detection.
sealed class DetectionToggleOutcome {
  const DetectionToggleOutcome();
}

/// Automatic detection started (either actively running or paused stationary).
final class DetectionToggleStarted extends DetectionToggleOutcome {
  /// Creates a [DetectionToggleStarted] outcome.
  const DetectionToggleStarted();
}

/// Automatic detection stopped cleanly.
final class DetectionToggleStopped extends DetectionToggleOutcome {
  /// Creates a [DetectionToggleStopped] outcome.
  const DetectionToggleStopped();
}

/// Location permission was denied or permanently denied; detection stayed off.
final class DetectionToggleLocationDenied extends DetectionToggleOutcome {
  /// Creates a [DetectionToggleLocationDenied] outcome.
  const DetectionToggleLocationDenied(this.permissionStatus);

  /// The resulting OS location permission state.
  final LocationPermissionStatus permissionStatus;
}

/// Notification permission was denied; detection stayed off.
final class DetectionToggleNotificationDenied extends DetectionToggleOutcome {
  /// Creates a [DetectionToggleNotificationDenied] outcome.
  const DetectionToggleNotificationDenied();
}

/// Automatic background detection is not supported on this platform.
final class DetectionToggleUnsupported extends DetectionToggleOutcome {
  /// Creates a [DetectionToggleUnsupported] outcome.
  const DetectionToggleUnsupported();
}

/// Starting or stopping automatic detection failed unexpectedly.
final class DetectionToggleFailed extends DetectionToggleOutcome {
  /// Creates a [DetectionToggleFailed] outcome.
  const DetectionToggleFailed();
}

/// A toggle transition is already in progress.
final class DetectionToggleBusy extends DetectionToggleOutcome {
  /// Creates a [DetectionToggleBusy] outcome.
  const DetectionToggleBusy();
}

/// Immutable UI state for the automatic detection toggle chip.
final class DetectionUiState {
  /// Creates a [DetectionUiState].
  const DetectionUiState({
    this.status = DetectionStatus.stopped,
    this.isBusy = false,
  });

  /// Current lifecycle status of automatic detection.
  final DetectionStatus status;

  /// Whether a permission check or start/stop transition is running.
  final bool isBusy;

  /// Whether automatic detection is currently enabled (running or paused).
  bool get isActive =>
      status == DetectionStatus.running ||
      status == DetectionStatus.pausedStationary;

  /// Whether automatic detection is unsupported on this platform.
  bool get isUnsupported => status == DetectionStatus.unsupported;

  /// Returns a copy of this state with updated fields.
  DetectionUiState copyWith({DetectionStatus? status, bool? isBusy}) {
    return DetectionUiState(
      status: status ?? this.status,
      isBusy: isBusy ?? this.isBusy,
    );
  }
}

/// Coordinates permission checks and start/stop lifecycle for auto-detection.
///
/// Off by default on fresh launch; [detectionRepositoryProvider] is read lazily
/// only when the user enables detection so initial map render stays lightweight.
final class DetectionUiController extends Notifier<DetectionUiState> {
  StreamSubscription<DetectionStatus>? _statusSubscription;

  @override
  DetectionUiState build() {
    final bool isSupported = ref.watch(detectionPlatformSupportedProvider);
    ref.onDispose(() {
      unawaited(_statusSubscription?.cancel());
      _statusSubscription = null;
    });
    return DetectionUiState(
      status: isSupported
          ? DetectionStatus.stopped
          : DetectionStatus.unsupported,
    );
  }

  /// Checks location & notification permissions and starts automatic detection
  /// using localized [notification] copy.
  Future<DetectionToggleOutcome> enableDetection(
    DetectionNotificationConfig notification,
  ) async {
    if (state.isBusy) {
      return const DetectionToggleBusy();
    }
    if (state.isUnsupported) {
      return const DetectionToggleUnsupported();
    }

    state = state.copyWith(isBusy: true);
    try {
      final LocationRepository locationRepository = ref.read(
        locationRepositoryProvider,
      );
      LocationPermissionStatus permission = await locationRepository
          .checkPermission();
      if (!ref.mounted) {
        return const DetectionToggleFailed();
      }

      if (permission == LocationPermissionStatus.denied) {
        permission = await locationRepository.requestPermission();
        if (!ref.mounted) {
          return const DetectionToggleFailed();
        }
      }

      if (permission != LocationPermissionStatus.granted) {
        return DetectionToggleLocationDenied(permission);
      }

      final NotificationPermissionRequester requestNotification = ref.read(
        notificationPermissionRequesterProvider,
      );
      final bool notificationGranted = await requestNotification();
      if (!ref.mounted) {
        return const DetectionToggleFailed();
      }
      if (!notificationGranted) {
        return const DetectionToggleNotificationDenied();
      }

      final DetectionRepository repository = ref.read(
        detectionRepositoryProvider,
      );
      if (repository.currentStatus == DetectionStatus.unsupported) {
        state = state.copyWith(status: DetectionStatus.unsupported);
        return const DetectionToggleUnsupported();
      }

      _subscribeToStatus(repository);

      if (repository is ForegroundDetectionRepository) {
        await repository.startWithNotification(notification);
      } else {
        await repository.start();
      }
      if (!ref.mounted) {
        return const DetectionToggleFailed();
      }

      final DetectionStatus nextStatus = repository.currentStatus;
      state = state.copyWith(status: nextStatus);

      return switch (nextStatus) {
        DetectionStatus.running ||
        DetectionStatus.pausedStationary => const DetectionToggleStarted(),
        DetectionStatus.unsupported => const DetectionToggleUnsupported(),
        DetectionStatus.stopped => const DetectionToggleFailed(),
      };
    } catch (_) {
      return const DetectionToggleFailed();
    } finally {
      if (ref.mounted) {
        state = state.copyWith(isBusy: false);
      }
    }
  }

  /// Stops automatic detection and returns status to [DetectionStatus.stopped].
  Future<DetectionToggleOutcome> disableDetection() async {
    if (state.isBusy) {
      return const DetectionToggleBusy();
    }
    if (state.isUnsupported) {
      return const DetectionToggleUnsupported();
    }

    state = state.copyWith(isBusy: true);
    try {
      final DetectionRepository repository = ref.read(
        detectionRepositoryProvider,
      );
      await repository.stop();
      if (!ref.mounted) {
        return const DetectionToggleFailed();
      }
      state = state.copyWith(status: repository.currentStatus);
      return const DetectionToggleStopped();
    } catch (_) {
      return const DetectionToggleFailed();
    } finally {
      if (ref.mounted) {
        state = state.copyWith(isBusy: false);
      }
    }
  }

  void _subscribeToStatus(DetectionRepository repository) {
    unawaited(_statusSubscription?.cancel());
    _statusSubscription = repository.statusStream.listen((
      DetectionStatus next,
    ) {
      if (!ref.mounted) {
        return;
      }
      state = state.copyWith(status: next);
    });
  }
}

/// Provides the [DetectionUiController] and its [DetectionUiState].
final NotifierProvider<DetectionUiController, DetectionUiState>
detectionUiControllerProvider =
    NotifierProvider<DetectionUiController, DetectionUiState>(
      DetectionUiController.new,
    );

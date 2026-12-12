import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/domain/location_repository.dart';
import 'package:yolgoz/features/map/presentation/map_providers.dart';
import 'package:yolgoz/features/report/data/report_providers.dart';
import 'package:yolgoz/features/report/domain/enqueue_report.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_repository.dart';
import 'package:yolgoz/features/report/domain/report_result.dart';
import 'package:yolgoz/features/report/domain/report_source.dart';
import 'package:yolgoz/features/report/presentation/safety_warning_store.dart';

/// Provides the persistence store for the one-time driver-safety warning.
final Provider<SafetyWarningStore> safetyWarningStoreProvider =
    Provider<SafetyWarningStore>((Ref ref) {
      return SharedPreferencesSafetyWarningStore();
    });

/// Provides the UTC clock used for client-side report throttling.
final Provider<DateTime Function()> manualReportClockProvider =
    Provider<DateTime Function()>(
      (Ref ref) =>
          () => DateTime.now().toUtc(),
    );

/// Outcome of attempting to file a manual hazard report.
sealed class ManualReportOutcome {
  const ManualReportOutcome();
}

/// Report was validated and added to the local queue.
final class ManualReportQueued extends ManualReportOutcome {
  /// Creates a [ManualReportQueued] outcome.
  const ManualReportQueued(this.report);

  /// The queued report, including its `localId` for undo.
  final Report report;
}

/// Report was blocked by the 10-second client-side per-type throttle.
final class ManualReportThrottled extends ManualReportOutcome {
  /// Creates a [ManualReportThrottled] outcome.
  const ManualReportThrottled(this.type);

  /// The hazard type that is currently throttled.
  final HazardType type;
}

/// One-shot GPS position lookup failed.
final class ManualReportLocationFailed extends ManualReportOutcome {
  /// Creates a [ManualReportLocationFailed] outcome.
  const ManualReportLocationFailed(this.reason);

  /// Reason why the current position could not be obtained.
  final LocationFailureReason reason;
}

/// Queueing the report failed unexpectedly.
final class ManualReportFailed extends ManualReportOutcome {
  /// Creates a [ManualReportFailed] outcome.
  const ManualReportFailed();
}

/// Another manual report submission is already in progress.
final class ManualReportBusy extends ManualReportOutcome {
  /// Creates a [ManualReportBusy] outcome.
  const ManualReportBusy();
}

/// Immutable UI state for the manual report buttons.
final class ManualReportState {
  /// Creates a [ManualReportState].
  const ManualReportState({this.isSubmitting = false, this.submittingType});

  /// Whether a one-shot fix and enqueue operation is currently running.
  final bool isSubmitting;

  /// The hazard type currently being submitted, if any.
  final HazardType? submittingType;
}

/// Coordinates manual hazard reporting, safety-warning persistence, undo, and throttle.
final class ManualReportController extends Notifier<ManualReportState> {
  /// Minimum interval before the same [HazardType] can be reported again.
  static const Duration throttleDuration = Duration(seconds: 10);

  final Map<HazardType, DateTime> _lastReportedAt = <HazardType, DateTime>{};

  @override
  ManualReportState build() {
    _lastReportedAt.clear();
    return const ManualReportState();
  }

  /// Returns `true` if the one-time driver-safety dialog was already accepted.
  Future<bool> hasSeenSafetyWarning() {
    return ref.read(safetyWarningStoreProvider).hasSeenWarning();
  }

  /// Persists that the user acknowledged the driver-safety warning.
  Future<void> markSafetyWarningSeen() {
    return ref.read(safetyWarningStoreProvider).markWarningSeen();
  }

  /// Reads a one-shot GPS fix and enqueues a manual [Report] for [type].
  Future<ManualReportOutcome> submitManualReport(HazardType type) async {
    if (state.isSubmitting) {
      return const ManualReportBusy();
    }

    final DateTime Function() clock = ref.read(manualReportClockProvider);
    final DateTime now = clock();
    final DateTime? lastReported = _lastReportedAt[type];
    if (lastReported != null &&
        now.difference(lastReported) < throttleDuration) {
      return ManualReportThrottled(type);
    }

    state = ManualReportState(isSubmitting: true, submittingType: type);
    try {
      final LocationRepository locationRepository = ref.read(
        locationRepositoryProvider,
      );
      final LocationFixResult fixResult = await locationRepository
          .getCurrentPosition();
      if (!ref.mounted) {
        return const ManualReportFailed();
      }

      switch (fixResult) {
        case LocationFixFailure(:final LocationFailureReason reason):
          return ManualReportLocationFailed(reason);
        case LocationFixSuccess(:final LatLngPoint point):
          final EnqueueReport enqueueReport = ref.read(enqueueReportProvider);
          final ReportResult<Report> enqueueResult = await enqueueReport(
            type: type,
            source: ReportSource.manual,
            latitude: point.latitude,
            longitude: point.longitude,
          );
          if (!ref.mounted) {
            return const ManualReportFailed();
          }

          switch (enqueueResult) {
            case ReportSuccess<Report>(value: final Report saved):
              _lastReportedAt[type] = clock();
              return ManualReportQueued(saved);
            case ReportError<Report>():
              return const ManualReportFailed();
          }
      }
    } finally {
      if (ref.mounted) {
        state = const ManualReportState();
      }
    }
  }

  /// Enqueues a manual [Report] for [type] at an explicit map [point] without
  /// requiring a GPS fix.
  Future<ManualReportOutcome> submitManualReportAt(
    HazardType type,
    LatLngPoint point,
  ) async {
    if (state.isSubmitting) {
      return const ManualReportBusy();
    }

    final DateTime Function() clock = ref.read(manualReportClockProvider);
    final DateTime now = clock();
    final DateTime? lastReported = _lastReportedAt[type];
    if (lastReported != null &&
        now.difference(lastReported) < throttleDuration) {
      return ManualReportThrottled(type);
    }

    state = ManualReportState(isSubmitting: true, submittingType: type);
    try {
      final EnqueueReport enqueueReport = ref.read(enqueueReportProvider);
      final ReportResult<Report> enqueueResult = await enqueueReport(
        type: type,
        source: ReportSource.manual,
        latitude: point.latitude,
        longitude: point.longitude,
      );
      if (!ref.mounted) {
        return const ManualReportFailed();
      }

      switch (enqueueResult) {
        case ReportSuccess<Report>(value: final Report saved):
          _lastReportedAt[type] = clock();
          return ManualReportQueued(saved);
        case ReportError<Report>():
          return const ManualReportFailed();
      }
    } finally {
      if (ref.mounted) {
        state = const ManualReportState();
      }
    }
  }

  /// Removes a recently queued [report] from the local queue (undo action).
  Future<bool> undoReport(Report report) async {
    final ReportRepository repository = ref.read(reportRepositoryProvider);
    final ReportResult<bool> result = await repository.remove(report.localId);
    if (!ref.mounted) {
      return false;
    }
    if (result case ReportSuccess<bool>(value: true)) {
      _lastReportedAt.remove(report.type);
      return true;
    }
    return false;
  }
}

/// Provides the [ManualReportController] and its [ManualReportState].
final NotifierProvider<ManualReportController, ManualReportState>
manualReportControllerProvider =
    NotifierProvider<ManualReportController, ManualReportState>(
      ManualReportController.new,
    );

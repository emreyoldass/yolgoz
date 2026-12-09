import 'dart:async';

import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/report/domain/report_repository.dart';
import 'package:yolgoz/features/report/domain/report_result.dart';

const Object _unset = Object();

/// Immutable snapshot of [ReportSyncService] progress and retry scheduling.
final class ReportSyncState {
  /// Creates a [ReportSyncState].
  const ReportSyncState({
    this.isSyncing = false,
    this.pendingCount = 0,
    this.uploadedCount = 0,
    this.droppedCount = 0,
    this.purgedCount = 0,
    this.consecutiveFailures = 0,
    this.nextRetryDelay,
    this.nextRetryAt,
    this.lastFailure,
  });

  /// Whether a synchronization pass is currently running.
  final bool isSyncing;

  /// Latest known count of queued reports waiting for upload.
  final int pendingCount;

  /// Cumulative number of reports uploaded since service start.
  final int uploadedCount;

  /// Cumulative number of server-rejected reports (`P0001`/`23514`) dropped.
  final int droppedCount;

  /// Cumulative number of stale (> 7 days) reports purged locally.
  final int purgedCount;

  /// Consecutive transient sync failures since the last clean sync.
  final int consecutiveFailures;

  /// Delay before the currently scheduled retry, or `null` if none is scheduled.
  final Duration? nextRetryDelay;

  /// Scheduled UTC timestamp of the next retry, or `null` if none is scheduled.
  final DateTime? nextRetryAt;

  /// Most recent transient failure, cleared once a sync finishes cleanly.
  final Failure? lastFailure;

  /// Returns a copy of this state with specified fields updated.
  ReportSyncState copyWith({
    bool? isSyncing,
    int? pendingCount,
    int? uploadedCount,
    int? droppedCount,
    int? purgedCount,
    int? consecutiveFailures,
    Object? nextRetryDelay = _unset,
    Object? nextRetryAt = _unset,
    Object? lastFailure = _unset,
  }) {
    return ReportSyncState(
      isSyncing: isSyncing ?? this.isSyncing,
      pendingCount: pendingCount ?? this.pendingCount,
      uploadedCount: uploadedCount ?? this.uploadedCount,
      droppedCount: droppedCount ?? this.droppedCount,
      purgedCount: purgedCount ?? this.purgedCount,
      consecutiveFailures: consecutiveFailures ?? this.consecutiveFailures,
      nextRetryDelay: identical(nextRetryDelay, _unset)
          ? this.nextRetryDelay
          : nextRetryDelay as Duration?,
      nextRetryAt: identical(nextRetryAt, _unset)
          ? this.nextRetryAt
          : nextRetryAt as DateTime?,
      lastFailure: identical(lastFailure, _unset)
          ? this.lastFailure
          : lastFailure as Failure?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ReportSyncState &&
        other.isSyncing == isSyncing &&
        other.pendingCount == pendingCount &&
        other.uploadedCount == uploadedCount &&
        other.droppedCount == droppedCount &&
        other.purgedCount == purgedCount &&
        other.consecutiveFailures == consecutiveFailures &&
        other.nextRetryDelay == nextRetryDelay &&
        other.nextRetryAt == nextRetryAt &&
        other.lastFailure == lastFailure;
  }

  @override
  int get hashCode => Object.hash(
    isSyncing,
    pendingCount,
    uploadedCount,
    droppedCount,
    purgedCount,
    consecutiveFailures,
    nextRetryDelay,
    nextRetryAt,
    lastFailure,
  );
}

/// Schedules and executes offline report synchronization with exponential backoff.
///
/// Sync runs on [start], after each [onReportEnqueued], and retries transient
/// failures using exponential backoff capped at [maxBackoff] (default 5 min).
final class ReportSyncService {
  /// Creates a [ReportSyncService] backed by [_repository].
  ReportSyncService(
    this._repository, {
    this.initialBackoff = defaultInitialBackoff,
    this.maxBackoff = defaultMaxBackoff,
    DateTime Function()? now,
    Timer Function(Duration, void Function())? timerFactory,
  }) : assert(
         initialBackoff > Duration.zero,
         'initialBackoff must be positive',
       ),
       assert(maxBackoff >= initialBackoff, 'maxBackoff >= initialBackoff'),
       _now = now ?? _defaultNowUtc,
       _timerFactory = timerFactory ?? Timer.new;

  /// Initial backoff delay after the first transient failure.
  static const Duration defaultInitialBackoff = Duration(seconds: 5);

  /// Upper bound for exponential backoff retries.
  static const Duration defaultMaxBackoff = Duration(minutes: 5);

  final ReportRepository _repository;
  final Duration initialBackoff;
  final Duration maxBackoff;
  final DateTime Function() _now;
  final Timer Function(Duration, void Function()) _timerFactory;

  final StreamController<ReportSyncState> _stateController =
      StreamController<ReportSyncState>.broadcast();

  ReportSyncState _state = const ReportSyncState();
  Timer? _retryTimer;
  Future<ReportResult<ReportSyncSummary>>? _activeSync;
  bool _resyncRequested = false;
  bool _started = false;
  bool _disposed = false;

  /// Current immutable sync state snapshot.
  ReportSyncState get state => _state;

  /// Broadcast stream of [ReportSyncState] transitions.
  Stream<ReportSyncState> get stateChanges => _stateController.stream;

  /// Whether a retry timer is currently active.
  bool get hasScheduledRetry => _retryTimer?.isActive ?? false;

  /// Computes the exponential backoff delay for a 1-based [failureCount].
  Duration computeBackoffDelay(int failureCount) {
    if (failureCount <= 0) {
      return Duration.zero;
    }
    final int maxMs = maxBackoff.inMilliseconds;
    int delayMs = initialBackoff.inMilliseconds;
    for (
      int attempt = 1;
      attempt < failureCount && delayMs < maxMs;
      attempt++
    ) {
      delayMs *= 2;
      if (delayMs >= maxMs) {
        return maxBackoff;
      }
    }
    return Duration(milliseconds: delayMs < maxMs ? delayMs : maxMs);
  }

  /// Triggers the startup synchronization pass once.
  Future<ReportResult<ReportSyncSummary>> start() {
    if (_disposed) {
      return Future<ReportResult<ReportSyncSummary>>.value(
        const ReportError<ReportSyncSummary>(
          UnexpectedFailure('ReportSyncService has been disposed.'),
        ),
      );
    }
    if (_started) {
      return _activeSync ??
          Future<ReportResult<ReportSyncSummary>>.value(
            ReportSuccess<ReportSyncSummary>(
              ReportSyncSummary(
                uploadedCount: _state.uploadedCount,
                droppedCount: _state.droppedCount,
                purgedCount: _state.purgedCount,
                remainingCount: _state.pendingCount,
              ),
            ),
          );
    }
    _started = true;
    return syncNow();
  }

  /// Notifies the service that a new report was added to the local queue.
  void onReportEnqueued() {
    if (_disposed) {
      return;
    }
    _cancelRetryTimer();
    unawaited(syncNow());
  }

  /// Runs an immediate synchronization pass, coalescing overlapping calls.
  Future<ReportResult<ReportSyncSummary>> syncNow() {
    if (_disposed) {
      return Future<ReportResult<ReportSyncSummary>>.value(
        const ReportError<ReportSyncSummary>(
          UnexpectedFailure('ReportSyncService has been disposed.'),
        ),
      );
    }

    _cancelRetryTimer();
    final Future<ReportResult<ReportSyncSummary>>? active = _activeSync;
    if (active != null) {
      _resyncRequested = true;
      return active;
    }

    final Future<ReportResult<ReportSyncSummary>> syncCall = _executeSyncLoop();
    _activeSync = syncCall;
    return syncCall.whenComplete(() {
      if (identical(_activeSync, syncCall)) {
        _activeSync = null;
      }
    });
  }

  Future<ReportResult<ReportSyncSummary>> _executeSyncLoop() async {
    _emitState(_state.copyWith(isSyncing: true));

    while (!_disposed) {
      _resyncRequested = false;
      final ReportResult<ReportSyncSummary> result = await _repository
          .syncPending();
      if (_disposed) {
        break;
      }

      switch (result) {
        case ReportSuccess<ReportSyncSummary>(
          value: final ReportSyncSummary summary,
        ):
          final bool runAgain = _resyncRequested;
          _emitState(
            _state.copyWith(
              isSyncing: runAgain,
              pendingCount: summary.remainingCount,
              uploadedCount: _state.uploadedCount + summary.uploadedCount,
              droppedCount: _state.droppedCount + summary.droppedCount,
              purgedCount: _state.purgedCount + summary.purgedCount,
              consecutiveFailures: 0,
              nextRetryDelay: null,
              nextRetryAt: null,
              lastFailure: null,
            ),
          );
          if (runAgain) {
            continue;
          }
          return result;

        case ReportError<ReportSyncSummary>(
          :final Failure failure,
          :final ReportSyncSummary? partialValue,
        ):
          _resyncRequested = false;
          final int remaining =
              partialValue?.remainingCount ?? await _safePendingCount();
          if (_disposed) {
            break;
          }

          final int uploaded =
              _state.uploadedCount + (partialValue?.uploadedCount ?? 0);
          final int dropped =
              _state.droppedCount + (partialValue?.droppedCount ?? 0);
          final int purged =
              _state.purgedCount + (partialValue?.purgedCount ?? 0);

          if (remaining == 0) {
            _emitState(
              _state.copyWith(
                isSyncing: false,
                pendingCount: 0,
                uploadedCount: uploaded,
                droppedCount: dropped,
                purgedCount: purged,
                consecutiveFailures: 0,
                nextRetryDelay: null,
                nextRetryAt: null,
                lastFailure: null,
              ),
            );
            return ReportSuccess<ReportSyncSummary>(
              ReportSyncSummary(
                uploadedCount: partialValue?.uploadedCount ?? 0,
                droppedCount: partialValue?.droppedCount ?? 0,
                purgedCount: partialValue?.purgedCount ?? 0,
                remainingCount: 0,
              ),
            );
          }

          final int nextFailures = _state.consecutiveFailures + 1;
          final Duration delay = computeBackoffDelay(nextFailures);
          final DateTime retryAt = _now().toUtc().add(delay);
          _scheduleRetry(delay);

          _emitState(
            _state.copyWith(
              isSyncing: false,
              pendingCount: remaining,
              uploadedCount: uploaded,
              droppedCount: dropped,
              purgedCount: purged,
              consecutiveFailures: nextFailures,
              nextRetryDelay: delay,
              nextRetryAt: retryAt,
              lastFailure: failure,
            ),
          );
          return result;
      }
    }

    return const ReportError<ReportSyncSummary>(
      UnexpectedFailure('ReportSyncService has been disposed.'),
    );
  }

  Future<int> _safePendingCount() async {
    final ReportResult<int> result = await _repository.pendingCount();
    return result.valueOrNull ?? _state.pendingCount;
  }

  void _scheduleRetry(Duration delay) {
    _cancelRetryTimer();
    if (_disposed) {
      return;
    }
    _retryTimer = _timerFactory(delay, _onRetryTimerFired);
  }

  void _onRetryTimerFired() {
    _retryTimer = null;
    if (_disposed) {
      return;
    }
    unawaited(syncNow());
  }

  void _cancelRetryTimer() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  void _emitState(ReportSyncState next) {
    _state = next;
    if (!_disposed && !_stateController.isClosed) {
      _stateController.add(next);
    }
  }

  /// Stops pending retry timers and releases internal stream resources.
  Future<void> dispose() async {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _cancelRetryTimer();
    await _stateController.close();
  }

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();
}

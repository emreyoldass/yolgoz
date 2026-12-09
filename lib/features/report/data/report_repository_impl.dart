import 'dart:async';

import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/core/supabase/auth_repository.dart';
import 'package:yolgoz/features/report/data/report_remote.dart';
import 'package:yolgoz/features/report/data/sqflite_report_queue.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_repository.dart';
import 'package:yolgoz/features/report/domain/report_result.dart';

/// [ReportRepository] backed by [SqfliteReportQueue] and [ReportRemote].
final class ReportRepositoryImpl implements ReportRepository {
  /// Creates a [ReportRepositoryImpl].
  ReportRepositoryImpl({
    required this._queue,
    required this._remote,
    required this._getDeviceId,
    this._ensureSignedIn,
    DateTime Function()? now,
    int batchSize = defaultBatchSize,
    this._maxAge = defaultMaxAge,
  }) : assert(batchSize > 0, 'batchSize must be positive'),
       _now = now ?? _defaultNowUtc,
       _batchSize = batchSize;

  /// Maximum number of reports uploaded per batch.
  static const int defaultBatchSize = 50;

  /// Maximum retention duration for unsynced local reports.
  static const Duration defaultMaxAge = Duration(days: 7);

  final SqfliteReportQueue _queue;
  final ReportRemote? _remote;
  final String? Function() _getDeviceId;
  final Future<AuthResult> Function()? _ensureSignedIn;
  final DateTime Function() _now;
  final int _batchSize;
  final Duration _maxAge;

  Future<ReportResult<ReportSyncSummary>>? _inFlightSync;

  @override
  Future<ReportResult<Report>> enqueue(Report report) async {
    final ValidationFailure? validationError = report.validate();
    if (validationError != null) {
      return ReportError<Report>(validationError);
    }

    try {
      await _queue.enqueue(report);
      return ReportSuccess<Report>(report);
    } catch (error) {
      return ReportError<Report>(
        StorageFailure('Failed to enqueue report locally.', cause: error),
      );
    }
  }

  @override
  Future<ReportResult<bool>> remove(String localId) async {
    if (localId.trim().isEmpty) {
      return const ReportError<bool>(
        ValidationFailure('Report localId must not be empty.'),
      );
    }

    try {
      final bool removed = await _queue.remove(localId);
      return ReportSuccess<bool>(removed);
    } catch (error) {
      return ReportError<bool>(
        StorageFailure('Failed to remove queued report.', cause: error),
      );
    }
  }

  @override
  Future<ReportResult<int>> pendingCount() async {
    try {
      final int count = await _queue.pendingCount();
      return ReportSuccess<int>(count);
    } catch (error) {
      return ReportError<int>(
        StorageFailure('Failed to count pending reports.', cause: error),
      );
    }
  }

  @override
  Future<ReportResult<ReportSyncSummary>> syncPending() {
    final Future<ReportResult<ReportSyncSummary>>? existing = _inFlightSync;
    if (existing != null) {
      return existing;
    }

    final Future<ReportResult<ReportSyncSummary>> syncCall = _runSync();
    _inFlightSync = syncCall;
    return syncCall.whenComplete(() {
      if (identical(_inFlightSync, syncCall)) {
        _inFlightSync = null;
      }
    });
  }

  Future<ReportResult<ReportSyncSummary>> _runSync() async {
    int purgedCount = 0;
    int uploadedCount = 0;
    int droppedCount = 0;

    try {
      final DateTime cutoff = _now().toUtc().subtract(_maxAge);
      purgedCount = await _queue.purgeOlderThan(cutoff);

      List<Report> batch = await _queue.peekBatch(limit: _batchSize);
      if (batch.isEmpty) {
        return ReportSuccess<ReportSyncSummary>(
          ReportSyncSummary(purgedCount: purgedCount, remainingCount: 0),
        );
      }

      final ReportRemote? remote = _remote;
      if (remote == null) {
        final int remaining = await _queue.pendingCount();
        return ReportError<ReportSyncSummary>(
          const BackendUnavailableFailure(
            'Supabase client is unavailable for report sync.',
          ),
          partialValue: ReportSyncSummary(
            purgedCount: purgedCount,
            remainingCount: remaining,
          ),
        );
      }

      final ({String? deviceId, Failure? failure}) auth =
          await _resolveDeviceId();
      final String? deviceId = auth.deviceId;
      if (deviceId == null) {
        final int remaining = await _queue.pendingCount();
        return ReportError<ReportSyncSummary>(
          auth.failure ??
              const AuthFailure('Device is not authenticated for report sync.'),
          partialValue: ReportSyncSummary(
            purgedCount: purgedCount,
            remainingCount: remaining,
          ),
        );
      }

      while (batch.isNotEmpty) {
        final ReportResult<void> batchResult = await remote.uploadBatch(
          deviceId: deviceId,
          reports: batch,
        );

        if (batchResult.isSuccess) {
          final List<String> uploadedIds = batch
              .map((Report r) => r.localId)
              .toList(growable: false);
          await _queue.removeBatch(uploadedIds);
          uploadedCount += batch.length;
        } else {
          final Failure failure = batchResult.failureOrNull!;
          if (failure is ServerRejectionFailure) {
            if (batch.length == 1) {
              await _queue.remove(batch.first.localId);
              droppedCount += 1;
            } else {
              final Failure? itemFailure = await _uploadItemsIndividually(
                remote: remote,
                deviceId: deviceId,
                batch: batch,
                onUploaded: () => uploadedCount += 1,
                onDropped: () => droppedCount += 1,
              );
              if (itemFailure != null) {
                final int remaining = await _queue.pendingCount();
                return ReportError<ReportSyncSummary>(
                  itemFailure,
                  partialValue: ReportSyncSummary(
                    uploadedCount: uploadedCount,
                    droppedCount: droppedCount,
                    purgedCount: purgedCount,
                    remainingCount: remaining,
                  ),
                );
              }
            }
          } else {
            final int remaining = await _queue.pendingCount();
            return ReportError<ReportSyncSummary>(
              failure,
              partialValue: ReportSyncSummary(
                uploadedCount: uploadedCount,
                droppedCount: droppedCount,
                purgedCount: purgedCount,
                remainingCount: remaining,
              ),
            );
          }
        }

        batch = await _queue.peekBatch(limit: _batchSize);
      }

      final int remaining = await _queue.pendingCount();
      return ReportSuccess<ReportSyncSummary>(
        ReportSyncSummary(
          uploadedCount: uploadedCount,
          droppedCount: droppedCount,
          purgedCount: purgedCount,
          remainingCount: remaining,
        ),
      );
    } catch (error) {
      return ReportError<ReportSyncSummary>(
        StorageFailure('Local report queue error during sync.', cause: error),
        partialValue: ReportSyncSummary(
          uploadedCount: uploadedCount,
          droppedCount: droppedCount,
          purgedCount: purgedCount,
        ),
      );
    }
  }

  Future<Failure?> _uploadItemsIndividually({
    required ReportRemote remote,
    required String deviceId,
    required List<Report> batch,
    required void Function() onUploaded,
    required void Function() onDropped,
  }) async {
    for (final Report report in batch) {
      final ReportResult<void> itemResult = await remote.uploadBatch(
        deviceId: deviceId,
        reports: <Report>[report],
      );
      if (itemResult.isSuccess) {
        await _queue.remove(report.localId);
        onUploaded();
      } else if (itemResult.failureOrNull is ServerRejectionFailure) {
        await _queue.remove(report.localId);
        onDropped();
      } else {
        return itemResult.failureOrNull;
      }
    }
    return null;
  }

  Future<({String? deviceId, Failure? failure})> _resolveDeviceId() async {
    final String? current = _getDeviceId();
    if (current != null && current.isNotEmpty) {
      return (deviceId: current, failure: null);
    }

    final Future<AuthResult> Function()? signIn = _ensureSignedIn;
    if (signIn == null) {
      return (
        deviceId: null,
        failure: const AuthFailure('Device is not authenticated.'),
      );
    }

    final AuthResult result = await signIn();
    final String? signedInId = result.userIdOrNull;
    if (signedInId != null && signedInId.isNotEmpty) {
      return (deviceId: signedInId, failure: null);
    }
    return (
      deviceId: null,
      failure:
          result.failureOrNull ??
          const AuthFailure('Anonymous sign-in did not yield a device ID.'),
    );
  }

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();
}

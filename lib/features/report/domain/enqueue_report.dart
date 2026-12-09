import 'dart:math';

import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_repository.dart';
import 'package:yolgoz/features/report/domain/report_result.dart';
import 'package:yolgoz/features/report/domain/report_source.dart';

/// Callback invoked after a report is successfully added to the local queue.
typedef OnReportEnqueued = void Function(Report report);

/// Use case that validates and queues a road hazard [Report] for offline-first sync.
final class EnqueueReport {
  /// Creates an [EnqueueReport] use case backed by [_repository].
  EnqueueReport(
    this._repository, {
    this._onEnqueued,
    String Function()? generateLocalId,
    DateTime Function()? now,
  }) : _generateLocalId = generateLocalId ?? _defaultGenerateUuidV4,
       _now = now ?? _defaultNowUtc;

  static final Random _secureRandom = Random.secure();

  final ReportRepository _repository;
  final OnReportEnqueued? _onEnqueued;
  final String Function() _generateLocalId;
  final DateTime Function() _now;

  /// Creates, validates, and enqueues a new [Report] from raw detection or UI fields.
  ///
  /// Returns [ReportSuccess] containing the persisted [Report] (including its
  /// generated `localId` for undo) or [ReportError] wrapping a typed [Failure].
  Future<ReportResult<Report>> call({
    required HazardType type,
    required ReportSource source,
    required double latitude,
    required double longitude,
    double? magnitude,
    double? speedKmh,
    String? localId,
    DateTime? createdAt,
  }) {
    final Report report = Report(
      localId: localId ?? _generateLocalId(),
      type: type,
      source: source,
      latitude: latitude,
      longitude: longitude,
      magnitude: magnitude,
      speedKmh: speedKmh,
      createdAt: (createdAt ?? _now()).toUtc(),
    );
    return enqueue(report);
  }

  /// Validates and enqueues a pre-constructed [report].
  Future<ReportResult<Report>> enqueue(Report report) async {
    final ValidationFailure? validationError = report.validate();
    if (validationError != null) {
      return ReportError<Report>(validationError);
    }

    final ReportResult<Report> result = await _repository.enqueue(report);
    if (result case ReportSuccess<Report>(value: final Report saved)) {
      _onEnqueued?.call(saved);
    }
    return result;
  }

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();

  static String _defaultGenerateUuidV4() {
    final List<int> bytes = List<int>.generate(
      16,
      (int _) => _secureRandom.nextInt(256),
      growable: false,
    );
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < bytes.length; i++) {
      if (i == 4 || i == 6 || i == 8 || i == 10) {
        buffer.write('-');
      }
      buffer.write(bytes[i].toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}

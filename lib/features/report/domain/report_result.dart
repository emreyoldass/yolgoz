import 'package:yolgoz/core/errors/failure.dart';

/// Summary of a synchronization pass over the local report queue.
final class ReportSyncSummary {
  /// Creates a [ReportSyncSummary].
  const ReportSyncSummary({
    this.uploadedCount = 0,
    this.droppedCount = 0,
    this.purgedCount = 0,
    this.remainingCount = 0,
  });

  /// Number of reports successfully uploaded and deleted from the local queue.
  final int uploadedCount;

  /// Number of reports permanently rejected by the server (`P0001`/`23514`) and dropped.
  final int droppedCount;

  /// Number of expired reports (older than 7 days) purged locally.
  final int purgedCount;

  /// Number of reports still remaining in the local queue after the pass.
  final int remainingCount;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ReportSyncSummary &&
        other.uploadedCount == uploadedCount &&
        other.droppedCount == droppedCount &&
        other.purgedCount == purgedCount &&
        other.remainingCount == remainingCount;
  }

  @override
  int get hashCode =>
      Object.hash(uploadedCount, droppedCount, purgedCount, remainingCount);
}

/// Result of a report queue or sync operation that never throws across layers.
sealed class ReportResult<T> {
  const ReportResult();

  /// Whether this operation succeeded.
  bool get isSuccess => this is ReportSuccess<T>;

  /// Resulting value if [isSuccess], else `null`.
  T? get valueOrNull => switch (this) {
    ReportSuccess<T>(:final T value) => value,
    ReportError<T>() => null,
  };

  /// Typed [Failure] if this operation failed, else `null`.
  Failure? get failureOrNull => switch (this) {
    ReportSuccess<T>() => null,
    ReportError<T>(:final Failure failure) => failure,
  };
}

/// Successful [ReportResult] carrying [value].
final class ReportSuccess<T> extends ReportResult<T> {
  /// Creates a [ReportSuccess].
  const ReportSuccess(this.value);

  /// Result produced by the operation.
  final T value;
}

/// Failed [ReportResult] carrying a typed [failure] and optional [partialValue].
final class ReportError<T> extends ReportResult<T> {
  /// Creates a [ReportError].
  const ReportError(this.failure, {this.partialValue});

  /// Typed failure explaining why the operation failed.
  final Failure failure;

  /// Optional partial progress completed before [failure] occurred.
  final T? partialValue;
}

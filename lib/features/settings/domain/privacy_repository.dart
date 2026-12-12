import 'package:yolgoz/core/errors/failure.dart';

/// Result of a "delete my data" operation that never throws across layers.
sealed class DeleteDataResult {
  const DeleteDataResult();

  /// Whether deletion completed successfully.
  bool get isSuccess => this is DeleteDataSuccess;

  /// Total number of deleted records if [isSuccess], else `null`.
  int? get deletedCountOrNull => switch (this) {
    DeleteDataSuccess(:final int deletedCount) => deletedCount,
    DeleteDataFailure() => null,
  };

  /// Typed [Failure] if deletion failed, else `null`.
  Failure? get failureOrNull => switch (this) {
    DeleteDataSuccess() => null,
    DeleteDataFailure(:final Failure failure) => failure,
  };
}

/// Successful deletion of user data.
final class DeleteDataSuccess extends DeleteDataResult {
  /// Creates a [DeleteDataSuccess] with the total [deletedCount].
  const DeleteDataSuccess(this.deletedCount);

  /// Number of deleted records (server reports + local queued reports).
  final int deletedCount;
}

/// Failed deletion carrying a typed [Failure].
final class DeleteDataFailure extends DeleteDataResult {
  /// Creates a [DeleteDataFailure].
  const DeleteDataFailure(this.failure);

  /// Typed failure describing why deletion failed.
  final Failure failure;
}

/// Pure Dart contract for KVKK privacy actions such as deleting device data.
abstract interface class PrivacyRepository {
  /// Deletes all server-side data for this anonymous device and clears
  /// any locally queued pending reports.
  ///
  /// Never throws; errors are returned as [DeleteDataFailure].
  Future<DeleteDataResult> deleteMyData();
}

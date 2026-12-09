/// Base typed failure for explicit error handling across layers.
sealed class Failure {
  /// Creates a typed [Failure] with a human-readable diagnostic [message].
  const Failure(this.message, {this.cause});

  /// Diagnostic message describing what failed.
  final String message;

  /// Optional underlying exception or error object.
  final Object? cause;
}

/// Failure caused by an unexpected runtime error.
final class UnexpectedFailure extends Failure {
  /// Creates an [UnexpectedFailure].
  const UnexpectedFailure(super.message, {super.cause});
}

/// Failure caused by invalid input or domain rule violation.
final class ValidationFailure extends Failure {
  /// Creates a [ValidationFailure].
  const ValidationFailure(super.message, {super.cause});
}

/// Failure caused by local storage read/write errors.
final class StorageFailure extends Failure {
  /// Creates a [StorageFailure].
  const StorageFailure(super.message, {super.cause});
}

/// Failure caused by network or remote backend errors.
final class NetworkFailure extends Failure {
  /// Creates a [NetworkFailure].
  const NetworkFailure(super.message, {super.cause});
}

/// Failure caused by authentication or authorization errors.
final class AuthFailure extends Failure {
  /// Creates an [AuthFailure].
  const AuthFailure(super.message, {super.cause});
}

/// Failure caused by a missing or uninitialized backend configuration.
final class BackendUnavailableFailure extends Failure {
  /// Creates a [BackendUnavailableFailure].
  const BackendUnavailableFailure(super.message, {super.cause});
}

/// Failure caused by a permanent backend rejection (such as rate limits or constraint checks).
final class ServerRejectionFailure extends Failure {
  /// Creates a [ServerRejectionFailure] with an optional Postgres/PostgREST [code].
  const ServerRejectionFailure(super.message, {this.code, super.cause});

  /// Database or API error code (for example `P0001` or `23514`), if present.
  final String? code;
}

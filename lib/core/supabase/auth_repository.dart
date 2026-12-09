import 'package:yolgoz/core/errors/failure.dart';

/// Result of an authentication operation that never throws across layers.
sealed class AuthResult {
  const AuthResult();

  /// Whether authentication succeeded and produced a user ID.
  bool get isSuccess => this is AuthSuccess;

  /// The authenticated user ID (`auth.uid()`) if [isSuccess], else `null`.
  String? get userIdOrNull => switch (this) {
    AuthSuccess(:final String userId) => userId,
    AuthError() => null,
  };

  /// The typed [Failure] if this operation failed, else `null`.
  Failure? get failureOrNull => switch (this) {
    AuthSuccess() => null,
    AuthError(:final Failure failure) => failure,
  };
}

/// Successful authentication carrying the active anonymous [userId].
final class AuthSuccess extends AuthResult {
  /// Creates an [AuthSuccess].
  const AuthSuccess({required this.userId, this.reusedSession = false});

  /// Current Supabase `auth.uid()`, used as `device_id`.
  final String userId;

  /// Whether an existing local session was reused without signing in again.
  final bool reusedSession;
}

/// Failed authentication carrying a typed [Failure].
final class AuthError extends AuthResult {
  /// Creates an [AuthError].
  const AuthError(this.failure);

  /// Typed failure describing why authentication failed.
  final Failure failure;
}

/// Pure Dart contract for anonymous device authentication.
abstract interface class AuthRepository {
  /// Returns the current authenticated user ID (`auth.uid()`), or `null` if signed out.
  String? get currentUserId;

  /// Emits the current user ID (`auth.uid()` or `null`) whenever auth state changes.
  Stream<String?> get userIdChanges;

  /// Reuses an existing session if present, otherwise signs in anonymously.
  ///
  /// Never throws; all errors are returned as [AuthError] wrapping a typed [Failure].
  Future<AuthResult> ensureSignedIn();
}

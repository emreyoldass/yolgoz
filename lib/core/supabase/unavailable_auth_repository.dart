import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/core/supabase/auth_repository.dart';

/// Fallback [AuthRepository] used when Supabase is not configured or failed to initialize.
final class UnavailableAuthRepository implements AuthRepository {
  /// Creates an [UnavailableAuthRepository] with an optional startup [failure].
  const UnavailableAuthRepository({this.failure});

  /// Diagnostic startup failure that caused backend unavailability, if any.
  final Failure? failure;

  @override
  String? get currentUserId => null;

  @override
  Stream<String?> get userIdChanges => const Stream<String?>.empty();

  @override
  Future<AuthResult> ensureSignedIn() async {
    return AuthError(
      failure ??
          const BackendUnavailableFailure(
            'Supabase is not configured or unavailable.',
          ),
    );
  }
}

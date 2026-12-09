import 'package:supabase_flutter/supabase_flutter.dart';

/// Thin injectable seam over Supabase's authentication client.
///
/// Keeping this contract minimal allows unit tests to supply a fake without
/// instantiating [SupabaseClient] or performing network requests.
abstract interface class SupabaseAuthClient {
  /// Whether a local auth session is currently present.
  bool get hasSession;

  /// Current authenticated user ID (`auth.uid()`), or `null` when signed out.
  String? get currentUserId;

  /// Broadcast stream of user IDs (`auth.uid()` or `null`) on auth changes.
  Stream<String?> get userIdChanges;

  /// Signs in anonymously and returns the resulting user ID (`auth.uid()`).
  Future<String?> signInAnonymously();
}

/// Production [SupabaseAuthClient] backed by Supabase [GoTrueClient].
final class GoTrueAuthClient implements SupabaseAuthClient {
  /// Creates a [GoTrueAuthClient] wrapping [_auth].
  GoTrueAuthClient(this._auth);

  final GoTrueClient _auth;

  @override
  bool get hasSession => _auth.currentSession != null;

  @override
  String? get currentUserId => _auth.currentUser?.id;

  @override
  Stream<String?> get userIdChanges => _auth.onAuthStateChange
      .map((AuthState data) => data.session?.user.id)
      .handleError((Object _, StackTrace _) {
        // Ignore offline token-refresh errors on the auth stream so Riverpod
        // stream listeners never crash on unhandled zone errors.
      });

  @override
  Future<String?> signInAnonymously() async {
    final AuthResponse response = await _auth.signInAnonymously();
    return response.user?.id ?? response.session?.user.id;
  }
}

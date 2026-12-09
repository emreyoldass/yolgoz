import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/core/supabase/auth_repository.dart';
import 'package:yolgoz/core/supabase/supabase_auth_client.dart';

/// [AuthRepository] implementation backed by Supabase anonymous auth.
final class SupabaseAuthRepository implements AuthRepository {
  /// Creates a [SupabaseAuthRepository] using the injectable [_authClient] seam.
  SupabaseAuthRepository(this._authClient);

  final SupabaseAuthClient _authClient;
  Future<AuthResult>? _inFlightSignIn;

  @override
  String? get currentUserId => _authClient.currentUserId;

  @override
  Stream<String?> get userIdChanges => _authClient.userIdChanges;

  @override
  Future<AuthResult> ensureSignedIn() {
    final String? existingUserId = _authClient.currentUserId;
    if (_authClient.hasSession &&
        existingUserId != null &&
        existingUserId.isNotEmpty) {
      return Future<AuthResult>.value(
        AuthSuccess(userId: existingUserId, reusedSession: true),
      );
    }

    final Future<AuthResult>? existingCall = _inFlightSignIn;
    if (existingCall != null) {
      return existingCall;
    }

    final Future<AuthResult> signInCall = _performAnonymousSignIn();
    _inFlightSignIn = signInCall;
    return signInCall.whenComplete(() {
      if (identical(_inFlightSignIn, signInCall)) {
        _inFlightSignIn = null;
      }
    });
  }

  Future<AuthResult> _performAnonymousSignIn() async {
    try {
      final String? userId = await _authClient.signInAnonymously();
      if (userId == null || userId.isEmpty) {
        return const AuthError(
          AuthFailure('Anonymous sign-in did not return a user ID.'),
        );
      }
      return AuthSuccess(userId: userId);
    } on AuthRetryableFetchException catch (error) {
      return AuthError(
        NetworkFailure('Unable to reach authentication service.', cause: error),
      );
    } on SocketException catch (error) {
      return AuthError(
        NetworkFailure(
          'Network connection failed during anonymous sign-in.',
          cause: error,
        ),
      );
    } on TimeoutException catch (error) {
      return AuthError(
        NetworkFailure('Anonymous sign-in timed out.', cause: error),
      );
    } on AuthUnknownException catch (error) {
      final int? status = int.tryParse(error.statusCode ?? '');
      if (status != null && status >= 500) {
        return AuthError(
          NetworkFailure(
            'Authentication service temporarily unavailable.',
            cause: error,
          ),
        );
      }
      return AuthError(AuthFailure(error.message, cause: error));
    } on AuthException catch (error) {
      return AuthError(AuthFailure(error.message, cause: error));
    } catch (error) {
      return AuthError(
        UnexpectedFailure(
          'Unexpected error during anonymous sign-in.',
          cause: error,
        ),
      );
    }
  }
}

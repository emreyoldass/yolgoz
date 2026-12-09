import 'dart:async';

import 'package:yolgoz/core/supabase/supabase_auth_client.dart';

/// In-memory fake [SupabaseAuthClient] for unit testing auth and bootstrap flows.
final class FakeSupabaseAuthClient implements SupabaseAuthClient {
  FakeSupabaseAuthClient({
    this.hasSession = false,
    this.currentUserId,
    this.nextAnonymousUserId = 'anon-user-1',
    this.signInError,
    this.signInCompleter,
  });

  final StreamController<String?> _controller =
      StreamController<String?>.broadcast(sync: true);

  @override
  bool hasSession;

  @override
  String? currentUserId;

  String? nextAnonymousUserId;
  Object? signInError;
  Completer<String?>? signInCompleter;
  int signInCallCount = 0;

  @override
  Stream<String?> get userIdChanges => _controller.stream;

  @override
  Future<String?> signInAnonymously() async {
    signInCallCount++;
    if (signInCompleter != null) {
      final String? userId = await signInCompleter!.future;
      if (userId != null && userId.isNotEmpty) {
        hasSession = true;
        currentUserId = userId;
        _controller.add(userId);
      }
      return userId;
    }
    final Object? error = signInError;
    if (error != null) {
      throw error;
    }
    final String? userId = nextAnonymousUserId;
    if (userId != null && userId.isNotEmpty) {
      hasSession = true;
      currentUserId = userId;
      _controller.add(userId);
    }
    return userId;
  }

  void emitSignedOut() {
    hasSession = false;
    currentUserId = null;
    _controller.add(null);
  }

  void emitUserId(String? userId) {
    hasSession = userId != null;
    currentUserId = userId;
    _controller.add(userId);
  }

  Future<void> dispose() => _controller.close();
}

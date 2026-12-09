import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/core/supabase/auth_repository.dart';
import 'package:yolgoz/core/supabase/supabase_auth_client.dart';
import 'package:yolgoz/core/supabase/supabase_auth_repository.dart';
import 'package:yolgoz/core/supabase/unavailable_auth_repository.dart';

import 'fake_supabase_auth_client.dart';

void main() {
  late FakeSupabaseAuthClient fakeClient;
  late SupabaseAuthRepository repository;

  setUp(() {
    fakeClient = FakeSupabaseAuthClient();
    repository = SupabaseAuthRepository(fakeClient);
  });

  tearDown(() async {
    await fakeClient.dispose();
  });

  test('reuses existing session without calling signInAnonymously', () async {
    await fakeClient.dispose();
    fakeClient = FakeSupabaseAuthClient(
      hasSession: true,
      currentUserId: 'existing-device-id',
    );
    repository = SupabaseAuthRepository(fakeClient);

    final AuthResult result = await repository.ensureSignedIn();

    expect(fakeClient.signInCallCount, 0);
    expect(result, isA<AuthSuccess>());
    final AuthSuccess success = result as AuthSuccess;
    expect(success.userId, 'existing-device-id');
    expect(success.reusedSession, isTrue);
    expect(repository.currentUserId, 'existing-device-id');
  });

  test('signs in anonymously when no existing session is present', () async {
    fakeClient.nextAnonymousUserId = 'new-anon-uid';

    final AuthResult result = await repository.ensureSignedIn();

    expect(fakeClient.signInCallCount, 1);
    expect(result, isA<AuthSuccess>());
    final AuthSuccess success = result as AuthSuccess;
    expect(success.userId, 'new-anon-uid');
    expect(success.reusedSession, isFalse);
    expect(repository.currentUserId, 'new-anon-uid');
  });

  test(
    'maps AuthRetryableFetchException to NetworkFailure without throwing',
    () async {
      fakeClient.signInError = AuthRetryableFetchException(
        message: 'Failed host lookup',
      );

      final AuthResult result = await repository.ensureSignedIn();

      expect(fakeClient.signInCallCount, 1);
      expect(result, isA<AuthError>());
      expect(result.failureOrNull, isA<NetworkFailure>());
      expect(result.userIdOrNull, isNull);
    },
  );

  test('maps SocketException and TimeoutException to NetworkFailure', () async {
    fakeClient.signInError = const SocketException('Network unreachable');
    final AuthResult socketResult = await repository.ensureSignedIn();
    expect(socketResult.failureOrNull, isA<NetworkFailure>());

    fakeClient.signInError = TimeoutException('Timed out');
    final AuthResult timeoutResult = await repository.ensureSignedIn();
    expect(timeoutResult.failureOrNull, isA<NetworkFailure>());
  });

  test(
    'maps AuthUnknownException without HTTP 5xx status to AuthFailure',
    () async {
      fakeClient.signInError = AuthUnknownException(
        message: 'Failed to decode error response',
        originalError: const FormatException('Unexpected character'),
      );

      final AuthResult result = await repository.ensureSignedIn();
      expect(result.failureOrNull, isA<AuthFailure>());
      expect(result.isSuccess, isFalse);
    },
  );

  test('maps AuthApiException to AuthFailure without throwing', () async {
    fakeClient.signInError = const AuthApiException(
      'Anonymous sign-ins are disabled',
      statusCode: '422',
      code: 'anonymous_provider_disabled',
    );

    final AuthResult result = await repository.ensureSignedIn();

    expect(result, isA<AuthError>());
    expect(result.failureOrNull, isA<AuthFailure>());
  });

  test(
    'returns AuthFailure when signInAnonymously yields null or empty ID',
    () async {
      fakeClient.nextAnonymousUserId = '';

      final AuthResult result = await repository.ensureSignedIn();

      expect(result, isA<AuthError>());
      expect(result.failureOrNull, isA<AuthFailure>());
    },
  );

  test(
    'maps unexpected errors to UnexpectedFailure without throwing',
    () async {
      fakeClient.signInError = StateError('unexpected state');

      final AuthResult result = await repository.ensureSignedIn();

      expect(result, isA<AuthError>());
      expect(result.failureOrNull, isA<UnexpectedFailure>());
    },
  );

  test('deduplicates concurrent ensureSignedIn calls', () async {
    final Completer<String?> completer = Completer<String?>();
    fakeClient.signInCompleter = completer;

    final Future<AuthResult> first = repository.ensureSignedIn();
    final Future<AuthResult> second = repository.ensureSignedIn();

    expect(fakeClient.signInCallCount, 1);

    completer.complete('shared-anon-id');
    final List<AuthResult> results = await Future.wait(<Future<AuthResult>>[
      first,
      second,
    ]);

    expect(results[0].userIdOrNull, 'shared-anon-id');
    expect(results[1].userIdOrNull, 'shared-anon-id');
  });

  test('UnavailableAuthRepository returns BackendUnavailableFailure', () async {
    const UnavailableAuthRepository unavailable = UnavailableAuthRepository();

    expect(unavailable.currentUserId, isNull);
    final AuthResult result = await unavailable.ensureSignedIn();
    expect(result, isA<AuthError>());
    expect(result.failureOrNull, isA<BackendUnavailableFailure>());
  });

  test('GoTrueAuthClient reports signed-out defaults and broadcast stream', () {
    final GoTrueClient goTrue = GoTrueClient(autoRefreshToken: false);
    addTearDown(goTrue.dispose);

    final GoTrueAuthClient adapter = GoTrueAuthClient(goTrue);

    expect(adapter.hasSession, isFalse);
    expect(adapter.currentUserId, isNull);
    expect(adapter.userIdChanges.isBroadcast, isTrue);
  });
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yolgoz/core/config/supabase_config.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/core/supabase/auth_repository.dart';
import 'package:yolgoz/core/supabase/backend_status.dart';
import 'package:yolgoz/core/supabase/supabase_bootstrap.dart';
import 'package:yolgoz/core/supabase/supabase_providers.dart';

import 'fake_supabase_auth_client.dart';

void main() {
  const SupabaseConfig validConfig = SupabaseConfig(
    url: 'https://placeholder.supabase.co',
    anonKey: 'placeholder-anon-value',
  );

  test(
    'default providers safely report unavailable when bootstrap did not run',
    () {
      final ProviderContainer container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(backendStatusProvider), BackendStatus.unavailable);
      expect(container.read(deviceIdProvider), isNull);
      expect(container.read(supabaseClientProvider), isNull);
    },
  );

  test(
    'missing config maps to BackendStatus.unavailable without calling SDK',
    () async {
      bool initializerCalled = false;

      final SupabaseBootstrapResult result = await SupabaseBootstrap.initialize(
        config: const SupabaseConfig(url: '', anonKey: ''),
        sdkInitializer: (SupabaseConfig _) async {
          initializerCalled = true;
          throw UnimplementedError();
        },
      );

      expect(initializerCalled, isFalse);
      expect(result.isInitialized, isFalse);
      expect(result.status, BackendStatus.unavailable);
      expect(result.failure, isA<BackendUnavailableFailure>());

      final ProviderContainer container = ProviderContainer(
        overrides: result.providerOverrides(),
      );
      addTearDown(container.dispose);

      expect(container.read(backendStatusProvider), BackendStatus.unavailable);
      expect(container.read(deviceIdProvider), isNull);
      expect(container.read(supabaseClientProvider), isNull);

      final AuthResult authResult = await container
          .read(authRepositoryProvider)
          .ensureSignedIn();
      expect(authResult.failureOrNull, isA<BackendUnavailableFailure>());
    },
  );

  test(
    'SDK initialization failure maps to BackendStatus.unavailable cleanly',
    () async {
      final SupabaseBootstrapResult result = await SupabaseBootstrap.initialize(
        config: validConfig,
        sdkInitializer: (SupabaseConfig _) async {
          throw StateError('storage unavailable');
        },
      );

      expect(result.isInitialized, isFalse);
      expect(result.status, BackendStatus.unavailable);
      expect(result.failure, isA<BackendUnavailableFailure>());

      final ProviderContainer container = ProviderContainer(
        overrides: result.providerOverrides(),
      );
      addTearDown(container.dispose);

      expect(container.read(backendStatusProvider), BackendStatus.unavailable);
      expect(container.read(deviceIdProvider), isNull);
    },
  );

  test('existing session is reused and exposes deviceIdProvider', () async {
    final FakeSupabaseAuthClient fakeClient = FakeSupabaseAuthClient(
      hasSession: true,
      currentUserId: 'persisted-uid',
    );
    addTearDown(fakeClient.dispose);

    final SupabaseBootstrapResult result = await SupabaseBootstrap.initialize(
      config: validConfig,
      sdkInitializer: (SupabaseConfig _) async =>
          (client: null, authClient: fakeClient),
    );

    expect(fakeClient.signInCallCount, 0);
    expect(result.isInitialized, isTrue);
    expect(result.status, BackendStatus.available);

    final ProviderContainer container = ProviderContainer(
      overrides: result.providerOverrides(),
    );
    addTearDown(container.dispose);

    expect(container.read(backendStatusProvider), BackendStatus.available);
    expect(container.read(deviceIdProvider), 'persisted-uid');
  });

  test('new anonymous sign-in succeeds and updates deviceIdProvider', () async {
    final FakeSupabaseAuthClient fakeClient = FakeSupabaseAuthClient(
      nextAnonymousUserId: 'fresh-anon-uid',
    );
    addTearDown(fakeClient.dispose);

    final SupabaseBootstrapResult result = await SupabaseBootstrap.initialize(
      config: validConfig,
      sdkInitializer: (SupabaseConfig _) async =>
          (client: null, authClient: fakeClient),
    );

    expect(fakeClient.signInCallCount, 1);
    expect(result.isInitialized, isTrue);
    expect(result.status, BackendStatus.available);

    final ProviderContainer container = ProviderContainer(
      overrides: result.providerOverrides(),
    );
    addTearDown(container.dispose);

    expect(container.read(backendStatusProvider), BackendStatus.available);
    expect(container.read(deviceIdProvider), 'fresh-anon-uid');
  });

  test('sign-in network failure maps to unavailable and recovers when signed in later', () async {
    final FakeSupabaseAuthClient fakeClient = FakeSupabaseAuthClient(
      signInError: AuthRetryableFetchException(message: 'offline'),
      nextAnonymousUserId: 'recovered-uid',
    );
    addTearDown(fakeClient.dispose);

    final SupabaseBootstrapResult result = await SupabaseBootstrap.initialize(
      config: validConfig,
      sdkInitializer: (SupabaseConfig _) async =>
          (client: null, authClient: fakeClient),
    );

    expect(result.isInitialized, isTrue);
    expect(result.status, BackendStatus.unavailable);
    expect(result.failure, isA<NetworkFailure>());

    final ProviderContainer container = ProviderContainer(
      overrides: result.providerOverrides(),
    );
    addTearDown(container.dispose);

    expect(container.read(backendStatusProvider), BackendStatus.unavailable);
    expect(container.read(deviceIdProvider), isNull);

    // Later, connectivity returns and sync retries sign-in.
    final List<BackendStatus> observedStatuses = <BackendStatus>[];
    final ProviderSubscription<BackendStatus> sub = container.listen(
      backendStatusProvider,
      (BackendStatus? _, BackendStatus next) => observedStatuses.add(next),
    );
    addTearDown(sub.close);

    fakeClient.signInError = null;
    final AuthResult retryResult = await container
        .read(authRepositoryProvider)
        .ensureSignedIn();

    expect(retryResult.isSuccess, isTrue);
    expect(container.read(deviceIdProvider), 'recovered-uid');
    expect(container.read(backendStatusProvider), BackendStatus.available);
    expect(observedStatuses, <BackendStatus>[BackendStatus.available]);

    // Session sign-out transitions back to unavailable cleanly.
    fakeClient.emitSignedOut();
    expect(container.read(deviceIdProvider), isNull);
    expect(container.read(backendStatusProvider), BackendStatus.unavailable);
  });

  test(
    'startup sign-in timeout maps to BackendStatus.unavailable without hanging',
    () async {
      final Completer<String?> hangingCompleter = Completer<String?>();
      final FakeSupabaseAuthClient fakeClient = FakeSupabaseAuthClient(
        signInCompleter: hangingCompleter,
      );
      addTearDown(() async {
        if (!hangingCompleter.isCompleted) {
          hangingCompleter.complete(null);
        }
        await fakeClient.dispose();
      });

      final SupabaseBootstrapResult result = await SupabaseBootstrap.initialize(
        config: validConfig,
        sdkInitializer: (SupabaseConfig _) async =>
            (client: null, authClient: fakeClient),
        signInTimeout: const Duration(milliseconds: 10),
      );

      expect(result.isInitialized, isTrue);
      expect(result.status, BackendStatus.unavailable);
      expect(result.failure, isA<NetworkFailure>());
    },
  );
}

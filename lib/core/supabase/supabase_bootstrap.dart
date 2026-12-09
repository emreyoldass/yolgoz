import 'package:flutter_riverpod/misc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yolgoz/core/config/supabase_config.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/core/supabase/auth_repository.dart';
import 'package:yolgoz/core/supabase/backend_status.dart';
import 'package:yolgoz/core/supabase/supabase_auth_client.dart';
import 'package:yolgoz/core/supabase/supabase_auth_repository.dart';
import 'package:yolgoz/core/supabase/supabase_providers.dart';
import 'package:yolgoz/core/supabase/unavailable_auth_repository.dart';

/// Callback that initializes the underlying Supabase SDK for [config].
typedef SupabaseSdkInitializer =
    Future<({SupabaseClient? client, SupabaseAuthClient authClient})> Function(
      SupabaseConfig config,
    );

/// Outcome of initializing Supabase at app startup.
final class SupabaseBootstrapResult {
  /// Creates a [SupabaseBootstrapResult].
  const SupabaseBootstrapResult({
    required this.isInitialized,
    required this.status,
    required this.authRepository,
    this.client,
    this.failure,
  });

  /// Creates an unavailable [SupabaseBootstrapResult] for offline/unconfigured mode.
  factory SupabaseBootstrapResult.unavailable({Failure? failure}) {
    return SupabaseBootstrapResult(
      isInitialized: false,
      status: BackendStatus.unavailable,
      authRepository: UnavailableAuthRepository(failure: failure),
      failure: failure,
    );
  }

  /// Whether the Supabase SDK initialized successfully.
  final bool isInitialized;

  /// Initial backend availability status determined during startup.
  final BackendStatus status;

  /// Authentication repository wired for the app session.
  final AuthRepository authRepository;

  /// Initialized [SupabaseClient], or `null` when unavailable or mocked in tests.
  final SupabaseClient? client;

  /// Optional failure explaining why startup ended in [BackendStatus.unavailable].
  final Failure? failure;

  /// Riverpod overrides for wiring this bootstrap result into [ProviderScope].
  List<Override> providerOverrides() => <Override>[
    supabaseBootstrapProvider.overrideWithValue(this),
  ];
}

/// Initializes Supabase and ensures anonymous device authentication before `runApp`.
final class SupabaseBootstrap {
  const SupabaseBootstrap._();

  static const Duration _defaultSignInTimeout = Duration(seconds: 5);

  /// Initializes Supabase from [config] and signs the install in anonymously.
  ///
  /// Never throws. Missing config, SDK initialization failures, and network
  /// errors result in [BackendStatus.unavailable] so the app still launches in
  /// manual-only/offline mode.
  static Future<SupabaseBootstrapResult> initialize({
    SupabaseConfig config = const SupabaseConfig.fromEnvironment(),
    SupabaseSdkInitializer? sdkInitializer,
    Duration signInTimeout = _defaultSignInTimeout,
  }) async {
    if (!config.isConfigured) {
      return SupabaseBootstrapResult.unavailable(
        failure: const BackendUnavailableFailure(
          'Supabase configuration is missing or invalid.',
        ),
      );
    }

    final ({SupabaseClient? client, SupabaseAuthClient authClient}) sdk;
    try {
      sdk = await (sdkInitializer ?? _defaultSdkInitializer)(config);
    } catch (error) {
      return SupabaseBootstrapResult.unavailable(
        failure: BackendUnavailableFailure(
          'Failed to initialize Supabase.',
          cause: error,
        ),
      );
    }

    final SupabaseAuthRepository authRepository = SupabaseAuthRepository(
      sdk.authClient,
    );
    final AuthResult authResult = await authRepository.ensureSignedIn().timeout(
      signInTimeout,
      onTimeout: () => const AuthError(
        NetworkFailure('Anonymous sign-in timed out during startup.'),
      ),
    );

    return switch (authResult) {
      AuthSuccess() => SupabaseBootstrapResult(
        isInitialized: true,
        status: BackendStatus.available,
        authRepository: authRepository,
        client: sdk.client,
      ),
      AuthError(:final Failure failure) => SupabaseBootstrapResult(
        isInitialized: true,
        status: BackendStatus.unavailable,
        authRepository: authRepository,
        client: sdk.client,
        failure: failure,
      ),
    };
  }

  static Future<({SupabaseClient? client, SupabaseAuthClient authClient})>
  _defaultSdkInitializer(SupabaseConfig config) async {
    await Supabase.initialize(
      url: config.url.trim(),
      publishableKey: config.anonKey.trim(),
    );
    final SupabaseClient client = Supabase.instance.client;
    return (client: client, authClient: GoTrueAuthClient(client.auth));
  }
}

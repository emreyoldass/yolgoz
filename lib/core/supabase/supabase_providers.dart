import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yolgoz/core/supabase/auth_repository.dart';
import 'package:yolgoz/core/supabase/backend_status.dart';
import 'package:yolgoz/core/supabase/supabase_bootstrap.dart';

/// Holds the startup [SupabaseBootstrapResult], defaulting to unavailable.
final Provider<SupabaseBootstrapResult> supabaseBootstrapProvider =
    Provider<SupabaseBootstrapResult>(
      (Ref ref) => SupabaseBootstrapResult.unavailable(),
    );

/// Exposes the initialized [SupabaseClient], or `null` when unavailable.
final Provider<SupabaseClient?> supabaseClientProvider =
    Provider<SupabaseClient?>(
      (Ref ref) => ref.watch(supabaseBootstrapProvider).client,
    );

/// Exposes the active [AuthRepository] for anonymous authentication.
final Provider<AuthRepository> authRepositoryProvider =
    Provider<AuthRepository>(
      (Ref ref) => ref.watch(supabaseBootstrapProvider).authRepository,
    );

/// Exposes the current anonymous `auth.uid()` (used as `device_id`), or `null`.
final Provider<String?> deviceIdProvider = Provider<String?>((Ref ref) {
  final AuthRepository repository = ref.watch(authRepositoryProvider);
  final String? currentUserId = repository.currentUserId;
  final StreamSubscription<String?> subscription = repository.userIdChanges
      .listen(
        (String? userId) {
          if (userId != currentUserId) {
            ref.invalidateSelf();
          }
        },
        onError: (Object _, StackTrace _) {
          // Ignore stream errors; auth errors are returned via AuthResult.
        },
      );
  ref.onDispose(subscription.cancel);
  return currentUserId;
});

/// Exposes current Supabase backend availability for UI indicators and sync logic.
final Provider<BackendStatus> backendStatusProvider = Provider<BackendStatus>((
  Ref ref,
) {
  final SupabaseBootstrapResult bootstrap = ref.watch(
    supabaseBootstrapProvider,
  );
  if (!bootstrap.isInitialized) {
    return BackendStatus.unavailable;
  }
  final String? deviceId = ref.watch(deviceIdProvider);
  return deviceId != null ? BackendStatus.available : BackendStatus.unavailable;
});

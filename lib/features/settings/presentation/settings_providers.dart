import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/core/supabase/auth_repository.dart';
import 'package:yolgoz/core/supabase/supabase_providers.dart';
import 'package:yolgoz/features/report/data/report_providers.dart';
import 'package:yolgoz/features/report/data/sqflite_report_queue.dart';
import 'package:yolgoz/features/settings/data/supabase_privacy_repository.dart';
import 'package:yolgoz/features/settings/domain/privacy_repository.dart';

/// SharedPreferences key storing the proximity-alerts preference.
const String proximityAlertsPreferenceKey = 'yolgoz_proximity_alerts_enabled';

/// Provides the [PrivacyRepository] wired to Supabase and the local SQLite queue.
final Provider<PrivacyRepository> privacyRepositoryProvider =
    Provider<PrivacyRepository>((Ref ref) {
      final SupabaseClient? client = ref.watch(supabaseClientProvider);
      final SqfliteReportQueue queue = ref.watch(reportQueueProvider);
      final AuthRepository authRepository = ref.watch(authRepositoryProvider);
      return SupabasePrivacyRepository.fromClient(
        client: client,
        queue: queue,
        ensureSignedIn: client == null ? null : authRepository.ensureSignedIn,
      );
    });

/// Controls the proximity-alerts toggle, persisted in [SharedPreferences].
///
/// Defaults to `true` and falls back to in-memory state if platform channels
/// are unavailable (for example, in widget tests without mocked preferences).
final class SettingsAlertsEnabledController extends Notifier<bool> {
  bool _hasUserOverride = false;

  @override
  bool build() {
    _hasUserOverride = false;
    unawaited(_loadPersistedValue());
    return true;
  }

  Future<void> _loadPersistedValue() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final bool? stored = prefs.getBool(proximityAlertsPreferenceKey);
      if (stored != null && ref.mounted && !_hasUserOverride) {
        state = stored;
      }
    } on Object {
      // Keep default in-memory value when SharedPreferences is unavailable.
    }
  }

  /// Updates and persists whether proximity alerts are [enabled].
  Future<void> setEnabled(bool enabled) async {
    _hasUserOverride = true;
    state = enabled;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setBool(proximityAlertsPreferenceKey, enabled);
    } on Object {
      // Fallback state already updated in memory.
    }
  }
}

/// Exposes whether proximity alerts are enabled (default `true`).
final NotifierProvider<SettingsAlertsEnabledController, bool>
settingsAlertsEnabledProvider =
    NotifierProvider<SettingsAlertsEnabledController, bool>(
      SettingsAlertsEnabledController.new,
    );

/// Immutable UI state for the "Delete my data" action.
final class DeleteMyDataState {
  /// Creates a [DeleteMyDataState].
  const DeleteMyDataState({this.isDeleting = false, this.lastResult});

  /// Whether a delete request is currently running.
  final bool isDeleting;

  /// Most recent completed [DeleteDataResult], if any.
  final DeleteDataResult? lastResult;
}

/// Coordinates the KVKK "Delete my data" workflow and its loading state.
final class DeleteMyDataController extends Notifier<DeleteMyDataState> {
  @override
  DeleteMyDataState build() => const DeleteMyDataState();

  /// Deletes all server-side data for this anonymous device and clears
  /// the local pending queue.
  Future<DeleteDataResult> deleteMyData() async {
    if (state.isDeleting) {
      return state.lastResult ??
          const DeleteDataFailure(
            UnexpectedFailure('Data deletion is already in progress.'),
          );
    }

    state = const DeleteMyDataState(isDeleting: true);
    final DeleteDataResult result = await ref
        .read(privacyRepositoryProvider)
        .deleteMyData();
    if (ref.mounted) {
      state = DeleteMyDataState(isDeleting: false, lastResult: result);
    }
    return result;
  }
}

/// Provides the [DeleteMyDataController] and its [DeleteMyDataState].
final NotifierProvider<DeleteMyDataController, DeleteMyDataState>
deleteMyDataControllerProvider =
    NotifierProvider<DeleteMyDataController, DeleteMyDataState>(
      DeleteMyDataController.new,
    );

import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/core/supabase/auth_repository.dart';
import 'package:yolgoz/features/report/data/sqflite_report_queue.dart';
import 'package:yolgoz/features/settings/domain/privacy_repository.dart';

/// Callback invoking Supabase's `delete_my_reports()` RPC.
typedef DeleteRemoteReportsRpc = Future<dynamic> Function();

/// Callback clearing all locally queued pending reports.
typedef ClearLocalReportsQueue = Future<int> Function();

/// Callback ensuring the anonymous device session is authenticated.
typedef EnsurePrivacyAuth = Future<AuthResult> Function();

/// [PrivacyRepository] backed by Supabase `delete_my_reports()` RPC and
/// [SqfliteReportQueue].
final class SupabasePrivacyRepository implements PrivacyRepository {
  /// Creates a [SupabasePrivacyRepository] with injectable callbacks.
  ///
  /// When [deleteRemoteReports] is `null`, the backend is treated as
  /// unavailable: local queued reports are still cleared, and a
  /// [BackendUnavailableFailure] is returned so the caller knows server-side
  /// deletion could not run.
  const SupabasePrivacyRepository({
    required this._clearLocalQueue,
    this._deleteRemoteReports,
    this._ensureSignedIn,
    this.timeout = const Duration(seconds: 10),
  });

  /// Creates a production [SupabasePrivacyRepository] wired to [client] and [queue].
  factory SupabasePrivacyRepository.fromClient({
    required SupabaseClient? client,
    required SqfliteReportQueue queue,
    EnsurePrivacyAuth? ensureSignedIn,
    Duration timeout = const Duration(seconds: 10),
  }) {
    return SupabasePrivacyRepository(
      clearLocalQueue: queue.clearAll,
      deleteRemoteReports: client == null
          ? null
          : () => client.rpc<dynamic>('delete_my_reports'),
      ensureSignedIn: client == null ? null : ensureSignedIn,
      timeout: timeout,
    );
  }

  final ClearLocalReportsQueue _clearLocalQueue;
  final DeleteRemoteReportsRpc? _deleteRemoteReports;
  final EnsurePrivacyAuth? _ensureSignedIn;

  /// Timeout applied to the remote RPC request.
  final Duration timeout;

  @override
  Future<DeleteDataResult> deleteMyData() async {
    final DeleteRemoteReportsRpc? remoteCall = _deleteRemoteReports;
    if (remoteCall == null) {
      final Failure? localError = await _clearLocalOnly();
      if (localError != null) {
        return DeleteDataFailure(localError);
      }
      return const DeleteDataFailure(
        BackendUnavailableFailure(
          'Backend is unavailable; local queue cleared, but server data could not be deleted.',
        ),
      );
    }

    final EnsurePrivacyAuth? ensureSignedIn = _ensureSignedIn;
    if (ensureSignedIn != null) {
      final AuthResult authResult = await ensureSignedIn();
      if (authResult case AuthError(:final Failure failure)) {
        return DeleteDataFailure(failure);
      }
    }

    final int remoteDeleted;
    try {
      final dynamic response = await remoteCall().timeout(timeout);
      final int? parsedCount = _parseDeletedCount(response);
      if (parsedCount == null) {
        return const DeleteDataFailure(
          UnexpectedFailure(
            'Unexpected RPC response shape for delete_my_reports.',
          ),
        );
      }
      remoteDeleted = parsedCount;
    } on PostgrestException catch (error) {
      final String? code = error.code;
      final String message = error.message;
      if (code == '401' ||
          code == '403' ||
          code == '42501' ||
          code == 'PGRST301' ||
          (code == 'P0001' && message.contains('not_authenticated'))) {
        return DeleteDataFailure(
          AuthFailure('Not authorized to delete device data.', cause: error),
        );
      }
      return DeleteDataFailure(
        NetworkFailure(
          message.isNotEmpty ? message : 'Failed to delete server data.',
          cause: error,
        ),
      );
    } on SocketException catch (error) {
      return DeleteDataFailure(
        NetworkFailure(
          'Network connection failed while deleting data.',
          cause: error,
        ),
      );
    } on TimeoutException catch (error) {
      return DeleteDataFailure(
        NetworkFailure('Deleting server data timed out.', cause: error),
      );
    } on AuthRetryableFetchException catch (error) {
      return DeleteDataFailure(
        NetworkFailure('Unable to reach backend service.', cause: error),
      );
    } on AuthException catch (error) {
      return DeleteDataFailure(AuthFailure(error.message, cause: error));
    } catch (error) {
      return DeleteDataFailure(
        UnexpectedFailure(
          'Unexpected error while deleting server data.',
          cause: error,
        ),
      );
    }

    try {
      final int localDeleted = await _clearLocalQueue();
      final int safeLocal = localDeleted < 0 ? 0 : localDeleted;
      return DeleteDataSuccess(remoteDeleted + safeLocal);
    } catch (error) {
      return DeleteDataFailure(
        StorageFailure(
          'Server data deleted, but failed to clear local pending queue.',
          cause: error,
        ),
      );
    }
  }

  Future<Failure?> _clearLocalOnly() async {
    try {
      await _clearLocalQueue();
      return null;
    } catch (error) {
      return StorageFailure(
        'Failed to clear local pending report queue.',
        cause: error,
      );
    }
  }

  static int? _parseDeletedCount(Object? rawValue) {
    if (rawValue is int && rawValue >= 0) {
      return rawValue;
    }
    if (rawValue is num && rawValue.isFinite && rawValue >= 0) {
      return rawValue.toInt();
    }
    return null;
  }
}

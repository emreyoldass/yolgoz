import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/core/supabase/auth_repository.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/report/data/sqflite_report_queue.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_source.dart';
import 'package:yolgoz/features/settings/data/supabase_privacy_repository.dart';
import 'package:yolgoz/features/settings/domain/privacy_repository.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  group('SupabasePrivacyRepository', () {
    test('deletes remote reports and clears local queue on success', () async {
      bool rpcCalled = false;
      bool localCleared = false;

      final SupabasePrivacyRepository repo = SupabasePrivacyRepository(
        deleteRemoteReports: () async {
          rpcCalled = true;
          return 4;
        },
        clearLocalQueue: () async {
          localCleared = true;
          return 2;
        },
      );

      final DeleteDataResult result = await repo.deleteMyData();

      expect(rpcCalled, isTrue);
      expect(localCleared, isTrue);
      expect(result, isA<DeleteDataSuccess>());
      expect(result.isSuccess, isTrue);
      expect(result.deletedCountOrNull, 6);
      expect(result.failureOrNull, isNull);
    });

    test('integrates with SqfliteReportQueue.clearAll()', () async {
      final SqfliteReportQueue queue = SqfliteReportQueue(
        databaseFactory: databaseFactoryFfi,
        databasePath: inMemoryDatabasePath,
      );
      addTearDown(queue.close);

      await queue.enqueue(
        Report(
          localId: 'local-1',
          type: HazardType.pothole,
          source: ReportSource.manual,
          latitude: 41.0082,
          longitude: 28.9784,
          createdAt: DateTime.utc(2026, 4, 1, 10),
        ),
      );
      await queue.enqueue(
        Report(
          localId: 'local-2',
          type: HazardType.bump,
          source: ReportSource.sensor,
          latitude: 41.0085,
          longitude: 28.9789,
          createdAt: DateTime.utc(2026, 4, 1, 10, 5),
        ),
      );
      expect(await queue.pendingCount(), 2);

      final SupabasePrivacyRepository repo = SupabasePrivacyRepository(
        deleteRemoteReports: () async => 3,
        clearLocalQueue: queue.clearAll,
      );

      final DeleteDataResult result = await repo.deleteMyData();

      expect(result, isA<DeleteDataSuccess>());
      expect(result.deletedCountOrNull, 5);
      expect(await queue.pendingCount(), 0);
    });

    test(
      'clears local queue and returns BackendUnavailableFailure when offline',
      () async {
        bool localCleared = false;
        final SupabasePrivacyRepository repo = SupabasePrivacyRepository(
          deleteRemoteReports: null,
          clearLocalQueue: () async {
            localCleared = true;
            return 1;
          },
        );

        final DeleteDataResult result = await repo.deleteMyData();

        expect(localCleared, isTrue);
        expect(result, isA<DeleteDataFailure>());
        expect(result.failureOrNull, isA<BackendUnavailableFailure>());
      },
    );

    test(
      'returns StorageFailure when offline and local clear throws',
      () async {
        final SupabasePrivacyRepository repo = SupabasePrivacyRepository(
          deleteRemoteReports: null,
          clearLocalQueue: () async => throw Exception('sqlite disk full'),
        );

        final DeleteDataResult result = await repo.deleteMyData();

        expect(result, isA<DeleteDataFailure>());
        expect(result.failureOrNull, isA<StorageFailure>());
      },
    );

    test('returns AuthFailure when ensureSignedIn fails', () async {
      bool rpcCalled = false;
      final SupabasePrivacyRepository repo = SupabasePrivacyRepository(
        ensureSignedIn: () async =>
            const AuthError(AuthFailure('anonymous sign-in failed')),
        deleteRemoteReports: () async {
          rpcCalled = true;
          return 0;
        },
        clearLocalQueue: () async => 0,
      );

      final DeleteDataResult result = await repo.deleteMyData();

      expect(rpcCalled, isFalse);
      expect(result.failureOrNull, isA<AuthFailure>());
    });

    test(
      'maps PostgrestException P0001 not_authenticated to AuthFailure',
      () async {
        bool localCleared = false;
        final SupabasePrivacyRepository repo = SupabasePrivacyRepository(
          deleteRemoteReports: () async => throw const PostgrestException(
            message: 'not_authenticated',
            code: 'P0001',
          ),
          clearLocalQueue: () async {
            localCleared = true;
            return 0;
          },
        );

        final DeleteDataResult result = await repo.deleteMyData();

        expect(localCleared, isFalse);
        expect(result.failureOrNull, isA<AuthFailure>());
      },
    );

    test('maps PostgrestException 403 to AuthFailure', () async {
      final SupabasePrivacyRepository repo = SupabasePrivacyRepository(
        deleteRemoteReports: () async =>
            const PostgrestException(message: 'forbidden', code: '403'),
        clearLocalQueue: () async => 0,
      );

      final DeleteDataResult result = await repo.deleteMyData();
      expect(result.failureOrNull, isA<UnexpectedFailure>());

      final SupabasePrivacyRepository repoThrows = SupabasePrivacyRepository(
        deleteRemoteReports: () async =>
            throw const PostgrestException(message: 'forbidden', code: '403'),
        clearLocalQueue: () async => 0,
      );

      final DeleteDataResult authResult = await repoThrows.deleteMyData();
      expect(authResult.failureOrNull, isA<AuthFailure>());
    });

    test('maps generic PostgrestException to NetworkFailure', () async {
      final SupabasePrivacyRepository repo = SupabasePrivacyRepository(
        deleteRemoteReports: () async => throw const PostgrestException(
          message: 'gateway error',
          code: '500',
        ),
        clearLocalQueue: () async => 0,
      );

      final DeleteDataResult result = await repo.deleteMyData();
      expect(result.failureOrNull, isA<NetworkFailure>());
    });

    test(
      'maps SocketException and TimeoutException to NetworkFailure',
      () async {
        final SupabasePrivacyRepository socketRepo = SupabasePrivacyRepository(
          deleteRemoteReports: () async =>
              throw const SocketException('no route'),
          clearLocalQueue: () async => 0,
        );
        expect(
          (await socketRepo.deleteMyData()).failureOrNull,
          isA<NetworkFailure>(),
        );

        final SupabasePrivacyRepository timeoutRepo = SupabasePrivacyRepository(
          deleteRemoteReports: () async => throw TimeoutException('timed out'),
          clearLocalQueue: () async => 0,
        );
        expect(
          (await timeoutRepo.deleteMyData()).failureOrNull,
          isA<NetworkFailure>(),
        );
      },
    );

    test('maps AuthException to AuthFailure', () async {
      final SupabasePrivacyRepository repo = SupabasePrivacyRepository(
        deleteRemoteReports: () async => throw const AuthException('expired'),
        clearLocalQueue: () async => 0,
      );

      final DeleteDataResult result = await repo.deleteMyData();
      expect(result.failureOrNull, isA<AuthFailure>());
    });

    test(
      'maps StorageFailure when local queue clear fails after RPC',
      () async {
        final SupabasePrivacyRepository repo = SupabasePrivacyRepository(
          deleteRemoteReports: () async => 2,
          clearLocalQueue: () async => throw StateError('db closed'),
        );

        final DeleteDataResult result = await repo.deleteMyData();
        expect(result.failureOrNull, isA<StorageFailure>());
      },
    );

    test('maps unexpected RPC shape to UnexpectedFailure', () async {
      final SupabasePrivacyRepository repo = SupabasePrivacyRepository(
        deleteRemoteReports: () async => 'not-an-int',
        clearLocalQueue: () async => 0,
      );

      final DeleteDataResult result = await repo.deleteMyData();
      expect(result.failureOrNull, isA<UnexpectedFailure>());
    });
  });
}

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/hazards/data/hazard_rpc_client.dart';
import 'package:yolgoz/features/hazards/data/supabase_hazard_repository.dart';
import 'package:yolgoz/features/hazards/data/unavailable_hazard_repository.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_repository.dart';
import 'package:yolgoz/features/hazards/domain/hazard_severity.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/hazards/domain/hazard_verdict.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

class _FakeHazardRpcClient implements HazardRpcClient {
  String? lastFn;
  Map<String, dynamic>? lastParams;
  int callCount = 0;

  dynamic nextResponse = const <dynamic>[];
  Object? nextError;

  @override
  Future<dynamic> rpc(String fn, {Map<String, dynamic>? params}) async {
    callCount += 1;
    lastFn = fn;
    lastParams = params;
    final Object? error = nextError;
    if (error != null) {
      throw error;
    }
    return nextResponse;
  }
}

void main() {
  const LatLngPoint istanbul = LatLngPoint(
    latitude: 41.0082,
    longitude: 28.9784,
  );

  late _FakeHazardRpcClient fakeRpc;
  late SupabaseHazardRepository repository;

  setUp(() {
    fakeRpc = _FakeHazardRpcClient();
    repository = SupabaseHazardRepository(fakeRpc);
  });

  test(
    'calls nearby_hazards RPC with lat, lng, radius_m and maps valid rows',
    () async {
      fakeRpc.nextResponse = <dynamic>[
        <String, dynamic>{
          'id': '11111111-1111-1111-1111-111111111111',
          'type': 'pothole',
          'lat': 41.0082,
          'lng': 28.9784,
          'confidence': 0.8,
          'status': 'active',
        },
        <String, dynamic>{
          'id': '22222222-2222-2222-2222-222222222222',
          'type': 'bump',
          'lat': 41,
          'lng': 29,
          'confidence': 1.5, // clamped to 1.0
          'status': 'possibly_fixed',
        },
      ];

      final HazardsResult result = await repository.nearby(istanbul, 2500.0);

      expect(fakeRpc.callCount, 1);
      expect(fakeRpc.lastFn, 'nearby_hazards');
      expect(fakeRpc.lastParams, <String, dynamic>{
        'lat': 41.0082,
        'lng': 28.9784,
        'radius_m': 2500.0,
      });

      expect(result, isA<HazardsSuccess>());
      final List<Hazard> hazards = result.hazardsOrNull!;
      expect(hazards, hasLength(2));
      expect(
        hazards[0],
        const Hazard(
          id: '11111111-1111-1111-1111-111111111111',
          type: HazardType.pothole,
          position: LatLngPoint(latitude: 41.0082, longitude: 28.9784),
          confidence: 0.8,
          status: HazardStatus.active,
        ),
      );
      expect(
        hazards[1],
        const Hazard(
          id: '22222222-2222-2222-2222-222222222222',
          type: HazardType.bump,
          position: LatLngPoint(latitude: 41.0, longitude: 29.0),
          confidence: 1.0,
          status: HazardStatus.possiblyFixed,
        ),
      );
    },
  );

  test(
    'parses unconfirmed status and unique_devices with safe fallback to 1',
    () async {
      fakeRpc.nextResponse = <dynamic>[
        <String, dynamic>{
          'id': '33333333-3333-3333-3333-333333333333',
          'type': 'pothole',
          'lat': 41.01,
          'lng': 28.98,
          'confidence': 0.5,
          'status': 'unconfirmed',
          'unique_devices': 3,
        },
        <String, dynamic>{
          'id': '44444444-4444-4444-4444-444444444444',
          'type': 'bump',
          'lat': 41.02,
          'lng': 28.99,
          'confidence': 0.9,
          'status': 'active',
          'unique_devices': 7,
        },
        <String, dynamic>{
          'id': '55555555-5555-5555-5555-555555555555',
          'type': 'pothole',
          'lat': 41.03,
          'lng': 28.97,
          'confidence': 0.2,
          'status': 'unconfirmed',
          // unique_devices omitted (rollout compatibility)
        },
        <String, dynamic>{
          'id': '66666666-6666-6666-6666-666666666666',
          'type': 'bump',
          'lat': 41.04,
          'lng': 28.96,
          'confidence': 0.2,
          'status': 'unconfirmed',
          'unique_devices': 0,
        },
      ];

      final HazardsResult result = await repository.nearby(istanbul, 2500.0);

      expect(result, isA<HazardsSuccess>());
      final List<Hazard> hazards = result.hazardsOrNull!;
      expect(hazards, hasLength(4));
      expect(hazards[0].status, HazardStatus.unconfirmed);
      expect(hazards[0].uniqueDevices, 3);
      expect(hazards[1].status, HazardStatus.active);
      expect(hazards[1].uniqueDevices, 7);
      expect(hazards[2].status, HazardStatus.unconfirmed);
      expect(hazards[2].uniqueDevices, 1);
      expect(hazards[3].status, HazardStatus.unconfirmed);
      expect(hazards[3].uniqueDevices, 1);
    },
  );

  test(
    'parses optional max_magnitude defensively without failing rows',
    () async {
      fakeRpc.nextResponse = <dynamic>[
        <String, dynamic>{
          'id': 'mag-double',
          'type': 'pothole',
          'lat': 41.01,
          'lng': 28.98,
          'confidence': 0.2,
          'status': 'active',
          'max_magnitude': 15.2,
        },
        <String, dynamic>{
          'id': 'mag-int',
          'type': 'bump',
          'lat': 41.02,
          'lng': 28.99,
          'confidence': 0.9,
          'status': 'active',
          'max_magnitude': 10,
        },
        <String, dynamic>{
          'id': 'mag-zero',
          'type': 'pothole',
          'lat': 41.03,
          'lng': 28.97,
          'confidence': 0.9,
          'status': 'active',
          'max_magnitude': 0,
        },
        <String, dynamic>{
          'id': 'mag-negative',
          'type': 'pothole',
          'lat': 41.04,
          'lng': 28.96,
          'confidence': 0.85,
          'status': 'active',
          'max_magnitude': -3.5,
        },
        <String, dynamic>{
          'id': 'mag-nan',
          'type': 'bump',
          'lat': 41.05,
          'lng': 28.95,
          'confidence': 0.5,
          'status': 'active',
          'max_magnitude': double.nan,
        },
        <String, dynamic>{
          'id': 'mag-inf',
          'type': 'bump',
          'lat': 41.06,
          'lng': 28.94,
          'confidence': 0.2,
          'status': 'active',
          'max_magnitude': double.infinity,
        },
        <String, dynamic>{
          'id': 'mag-string',
          'type': 'pothole',
          'lat': 41.07,
          'lng': 28.93,
          'confidence': 0.6,
          'status': 'active',
          'max_magnitude': '14.5',
        },
        <String, dynamic>{
          'id': 'mag-null',
          'type': 'pothole',
          'lat': 41.08,
          'lng': 28.92,
          'confidence': 0.3,
          'status': 'active',
          'max_magnitude': null,
        },
      ];

      final HazardsResult result = await repository.nearby(istanbul, 2500.0);

      expect(result, isA<HazardsSuccess>());
      final List<Hazard> hazards = result.hazardsOrNull!;
      expect(hazards, hasLength(8));

      expect(hazards[0].maxMagnitude, 15.2);
      expect(hazards[0].severity, HazardSeverity.severe);

      expect(hazards[1].maxMagnitude, 10.0);
      expect(hazards[1].severity, HazardSeverity.moderate);

      expect(hazards[2].maxMagnitude, 0.0);
      expect(hazards[2].severity, HazardSeverity.mild);

      expect(hazards[3].maxMagnitude, isNull);
      expect(hazards[3].severity, HazardSeverity.severe);

      expect(hazards[4].maxMagnitude, isNull);
      expect(hazards[4].severity, HazardSeverity.moderate);

      expect(hazards[5].maxMagnitude, isNull);
      expect(hazards[5].severity, HazardSeverity.mild);

      expect(hazards[6].maxMagnitude, isNull);
      expect(hazards[6].severity, HazardSeverity.moderate);

      expect(hazards[7].maxMagnitude, isNull);
      expect(hazards[7].severity, HazardSeverity.mild);
    },
  );

  test('defensively skips bad rows without crashing', () async {
    fakeRpc.nextResponse = <dynamic>[
      'not-a-map',
      <String, dynamic>{
        'id': '',
        'type': 'pothole',
        'lat': 41.0,
        'lng': 29.0,
        'confidence': 0.5,
        'status': 'active',
      },
      <String, dynamic>{
        'id': 'unknown-type',
        'type': 'sinkhole',
        'lat': 41.0,
        'lng': 29.0,
        'confidence': 0.5,
        'status': 'active',
      },
      <String, dynamic>{
        'id': 'unknown-status',
        'type': 'pothole',
        'lat': 41.0,
        'lng': 29.0,
        'confidence': 0.5,
        'status': 'fixed',
      },
      <String, dynamic>{
        'id': 'bad-lat',
        'type': 'bump',
        'lat': 95.0,
        'lng': 29.0,
        'confidence': 0.5,
        'status': 'active',
      },
      <String, dynamic>{
        'id': 'nan-lng',
        'type': 'bump',
        'lat': 41.0,
        'lng': double.nan,
        'confidence': 0.5,
        'status': 'active',
      },
      <String, dynamic>{
        'id': 'string-lat',
        'type': 'bump',
        'lat': '41.0',
        'lng': 29.0,
        'confidence': 0.5,
        'status': 'active',
      },
      <String, dynamic>{
        'id': 'missing-confidence',
        'type': 'pothole',
        'lat': 41.0,
        'lng': 29.0,
        'confidence': null,
        'status': 'active',
      },
      <String, dynamic>{
        'id': 'valid-row',
        'type': 'bump',
        'lat': 41.01,
        'lng': 28.98,
        'confidence': 0.6,
        'status': 'active',
      },
    ];

    final HazardsResult result = await repository.nearby(istanbul, 2000.0);

    expect(result, isA<HazardsSuccess>());
    final List<Hazard> hazards = result.hazardsOrNull!;
    expect(hazards, hasLength(1));
    expect(hazards.single.id, 'valid-row');
    expect(hazards.single.type, HazardType.bump);
  });

  test('returns UnexpectedFailure when RPC payload is not a list', () async {
    fakeRpc.nextResponse = <String, dynamic>{'unexpected': true};

    final HazardsResult result = await repository.nearby(istanbul, 2000.0);

    expect(result, isA<HazardsFailure>());
    expect(result.failureOrNull, isA<UnexpectedFailure>());
  });

  test('maps PostgrestException, SocketException, TimeoutException, and auth errors to typed Failures', () async {
    fakeRpc.nextError = const SocketException('No route to host');
    expect(
      (await repository.nearby(istanbul, 1000)).failureOrNull,
      isA<NetworkFailure>(),
    );

    fakeRpc.nextError = TimeoutException('RPC timed out');
    expect(
      (await repository.nearby(istanbul, 1000)).failureOrNull,
      isA<NetworkFailure>(),
    );

    fakeRpc.nextError = const PostgrestException(
      message: 'Internal server error',
      code: '500',
    );
    expect(
      (await repository.nearby(istanbul, 1000)).failureOrNull,
      isA<NetworkFailure>(),
    );

    fakeRpc.nextError = const PostgrestException(
      message: 'JWT expired',
      code: 'PGRST301',
    );
    expect(
      (await repository.nearby(istanbul, 1000)).failureOrNull,
      isA<AuthFailure>(),
    );

    fakeRpc.nextError = StateError('boom');
    expect(
      (await repository.nearby(istanbul, 1000)).failureOrNull,
      isA<UnexpectedFailure>(),
    );
  });

  test('validates center coordinates and radius before calling RPC', () async {
    final HazardsResult invalidLat = await repository.nearby(
      const LatLngPoint(latitude: 95.0, longitude: 29.0),
      1000.0,
    );
    expect(invalidLat.failureOrNull, isA<ValidationFailure>());

    final HazardsResult invalidRadius = await repository.nearby(istanbul, 0.0);
    expect(invalidRadius.failureOrNull, isA<ValidationFailure>());
    expect(fakeRpc.callCount, 0);
  });

  test(
    'UnavailableHazardRepository returns BackendUnavailableFailure',
    () async {
      const UnavailableHazardRepository unavailable =
          UnavailableHazardRepository();

      final HazardsResult result = await unavailable.nearby(istanbul, 1000.0);

      expect(result, isA<HazardsFailure>());
      expect(result.failureOrNull, isA<BackendUnavailableFailure>());

      final HazardVoteResult voteResult = await unavailable.vote(
        '11111111-1111-1111-1111-111111111111',
        HazardVerdict.stillThere,
      );
      expect(voteResult, isA<HazardVoteFailure>());
      expect(voteResult.failureOrNull, isA<BackendUnavailableFailure>());
    },
  );

  group('vote', () {
    const String hazardId = '11111111-1111-1111-1111-111111111111';

    test(
      'calls vote_hazard RPC with p_hazard_id and p_verdict and maps statuses',
      () async {
        fakeRpc.nextResponse = 'active';
        final HazardVoteResult activeRes = await repository.vote(
          hazardId,
          HazardVerdict.stillThere,
        );
        expect(fakeRpc.lastFn, 'vote_hazard');
        expect(fakeRpc.lastParams, <String, dynamic>{
          'p_hazard_id': hazardId,
          'p_verdict': 'still_there',
        });
        expect(activeRes, isA<HazardVoteSuccess>());
        expect(activeRes.resultingStatusOrNull, HazardStatus.active);
        expect((activeRes as HazardVoteSuccess).isFixed, isFalse);

        fakeRpc.nextResponse = 'unconfirmed';
        final HazardVoteResult unconfirmedRes = await repository.vote(
          hazardId,
          HazardVerdict.stillThere,
        );
        expect(unconfirmedRes.resultingStatusOrNull, HazardStatus.unconfirmed);

        fakeRpc.nextResponse = 'possibly_fixed';
        final HazardVoteResult possiblyFixedRes = await repository.vote(
          hazardId,
          HazardVerdict.fixed,
        );
        expect(fakeRpc.lastParams, <String, dynamic>{
          'p_hazard_id': hazardId,
          'p_verdict': 'fixed',
        });
        expect(
          possiblyFixedRes.resultingStatusOrNull,
          HazardStatus.possiblyFixed,
        );

        fakeRpc.nextResponse = 'fixed';
        final HazardVoteResult fixedRes = await repository.vote(
          hazardId,
          HazardVerdict.fixed,
        );
        expect(fixedRes, isA<HazardVoteSuccess>());
        expect(fixedRes.resultingStatusOrNull, isNull);
        expect((fixedRes as HazardVoteSuccess).isFixed, isTrue);
      },
    );

    test('validates non-empty hazardId before calling RPC', () async {
      final HazardVoteResult result = await repository.vote(
        '   ',
        HazardVerdict.stillThere,
      );
      expect(result, isA<HazardVoteFailure>());
      expect(result.failureOrNull, isA<ValidationFailure>());
      expect(fakeRpc.callCount, 0);
    });

    test('returns UnexpectedFailure on unknown RPC vote payload', () async {
      fakeRpc.nextResponse = 'unknown_status';
      final HazardVoteResult result = await repository.vote(
        hazardId,
        HazardVerdict.stillThere,
      );
      expect(result, isA<HazardVoteFailure>());
      expect(result.failureOrNull, isA<UnexpectedFailure>());
    });

    test('maps vote RPC exceptions to typed Failures', () async {
      fakeRpc.nextError = const PostgrestException(
        message: 'not_authenticated',
        code: 'P0001',
      );
      expect(
        (await repository.vote(
          hazardId,
          HazardVerdict.stillThere,
        )).failureOrNull,
        isA<AuthFailure>(),
      );

      fakeRpc.nextError = const PostgrestException(
        message: 'hazard_not_found',
        code: 'P0002',
      );
      expect(
        (await repository.vote(hazardId, HazardVerdict.fixed)).failureOrNull,
        isA<ValidationFailure>(),
      );

      fakeRpc.nextError = const PostgrestException(
        message: 'invalid_verdict',
        code: '22023',
      );
      expect(
        (await repository.vote(hazardId, HazardVerdict.fixed)).failureOrNull,
        isA<ValidationFailure>(),
      );

      fakeRpc.nextError = const PostgrestException(
        message: 'Internal error',
        code: '500',
      );
      expect(
        (await repository.vote(hazardId, HazardVerdict.fixed)).failureOrNull,
        isA<NetworkFailure>(),
      );

      fakeRpc.nextError = const SocketException('Offline');
      expect(
        (await repository.vote(hazardId, HazardVerdict.fixed)).failureOrNull,
        isA<NetworkFailure>(),
      );

      fakeRpc.nextError = TimeoutException('Timeout');
      expect(
        (await repository.vote(hazardId, HazardVerdict.fixed)).failureOrNull,
        isA<NetworkFailure>(),
      );

      fakeRpc.nextError = const AuthException('Expired session');
      expect(
        (await repository.vote(hazardId, HazardVerdict.fixed)).failureOrNull,
        isA<AuthFailure>(),
      );

      fakeRpc.nextError = StateError('unexpected');
      expect(
        (await repository.vote(hazardId, HazardVerdict.fixed)).failureOrNull,
        isA<UnexpectedFailure>(),
      );
    });
  });
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/core/supabase/backend_status.dart';
import 'package:yolgoz/core/supabase/supabase_providers.dart';
import 'package:yolgoz/features/hazards/domain/geo_bounds.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_repository.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/hazards/domain/hazard_verdict.dart';
import 'package:yolgoz/features/hazards/presentation/hazards_providers.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

class _RecordingHazardRepository implements HazardRepository {
  final List<({LatLngPoint center, double radiusM})> calls =
      <({LatLngPoint center, double radiusM})>[];
  final List<({String hazardId, HazardVerdict verdict})> voteCalls =
      <({String hazardId, HazardVerdict verdict})>[];

  HazardsResult nextResult = const HazardsSuccess(<Hazard>[]);
  Completer<HazardsResult>? pendingCompleter;
  HazardVoteResult nextVoteResult = const HazardVoteSuccess(
    HazardStatus.active,
  );

  @override
  Future<HazardsResult> nearby(LatLngPoint center, double radiusM) async {
    calls.add((center: center, radiusM: radiusM));
    final Completer<HazardsResult>? completer = pendingCompleter;
    if (completer != null) {
      pendingCompleter = null;
      return completer.future;
    }
    return nextResult;
  }

  @override
  Future<HazardVoteResult> vote(String hazardId, HazardVerdict verdict) async {
    voteCalls.add((hazardId: hazardId, verdict: verdict));
    return nextVoteResult;
  }
}

void main() {
  const LatLngPoint istanbul = LatLngPoint(
    latitude: 41.0082,
    longitude: 28.9784,
  );
  const GeoBounds istanbulBounds = GeoBounds(
    southwest: LatLngPoint(latitude: 41.0000, longitude: 28.9680),
    northeast: LatLngPoint(latitude: 41.0164, longitude: 28.9888),
  );
  const Hazard pothole = Hazard(
    id: 'h-1',
    type: HazardType.pothole,
    position: istanbul,
    confidence: 0.8,
    status: HazardStatus.active,
  );

  test(
    'skips fetching below zoom 11 and clears existing markers when zooming out',
    () async {
      final _RecordingHazardRepository repo = _RecordingHazardRepository()
        ..nextResult = const HazardsSuccess(<Hazard>[pothole]);
      final ProviderContainer container = ProviderContainer(
        overrides: [
          backendStatusProvider.overrideWithValue(BackendStatus.available),
          hazardRepositoryProvider.overrideWithValue(repo),
          hazardsDebounceDurationProvider.overrideWithValue(
            const Duration(milliseconds: 20),
          ),
        ],
      );
      addTearDown(container.dispose);

      final HazardsController controller = container.read(
        hazardsControllerProvider.notifier,
      );

      // Below zoom 11 -> never calls repository.
      controller.onViewportIdle(
        center: istanbul,
        zoom: 10.9,
        bounds: istanbulBounds,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(repo.calls, isEmpty);
      expect(container.read(hazardsControllerProvider).hazards, isEmpty);

      // Zoom 11 -> fetches after debounce.
      controller.onViewportIdle(
        center: istanbul,
        zoom: 11.0,
        bounds: istanbulBounds,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(repo.calls, hasLength(1));
      expect(container.read(hazardsControllerProvider).hazards, <Hazard>[
        pothole,
      ]);

      // Zooming back below 11 clears displayed hazards without fetching.
      controller.onViewportIdle(
        center: istanbul,
        zoom: 9.5,
        bounds: istanbulBounds,
      );
      expect(container.read(hazardsControllerProvider).hazards, isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(repo.calls, hasLength(1));
    },
  );

  test('debounces rapid camera idle events into a single fetch and caps radius at 10 km', () async {
    final _RecordingHazardRepository repo = _RecordingHazardRepository()
      ..nextResult = const HazardsSuccess(<Hazard>[pothole]);
    final ProviderContainer container = ProviderContainer(
      overrides: [
        backendStatusProvider.overrideWithValue(BackendStatus.available),
        hazardRepositoryProvider.overrideWithValue(repo),
        hazardsDebounceDurationProvider.overrideWithValue(
          const Duration(milliseconds: 40),
        ),
      ],
    );
    addTearDown(container.dispose);

    final HazardsController controller = container.read(
      hazardsControllerProvider.notifier,
    );

    const LatLngPoint finalCenter = LatLngPoint(
      latitude: 41.0500,
      longitude: 29.0100,
    );
    const GeoBounds hugeBounds = GeoBounds(
      southwest: LatLngPoint(latitude: 40.5000, longitude: 28.4000),
      northeast: LatLngPoint(latitude: 41.5000, longitude: 29.6000),
    );

    controller.onViewportIdle(
      center: istanbul,
      zoom: 13.0,
      bounds: istanbulBounds,
    );
    await Future<void>.delayed(const Duration(milliseconds: 15));
    controller.onViewportIdle(
      center: finalCenter,
      zoom: 12.0,
      bounds: hugeBounds,
    );

    await Future<void>.delayed(const Duration(milliseconds: 80));

    expect(repo.calls, hasLength(1));
    expect(repo.calls.single.center, finalCenter);
    expect(repo.calls.single.radiusM, equals(10000.0));
  });

  test('uses 500 m / 60 s in-memory cache for hits and misses', () async {
    DateTime now = DateTime.utc(2026, 12, 9, 12, 0, 0);
    final _RecordingHazardRepository repo = _RecordingHazardRepository()
      ..nextResult = const HazardsSuccess(<Hazard>[pothole]);
    final ProviderContainer container = ProviderContainer(
      overrides: [
        backendStatusProvider.overrideWithValue(BackendStatus.available),
        hazardRepositoryProvider.overrideWithValue(repo),
        hazardsClockProvider.overrideWithValue(() => now),
        hazardsDebounceDurationProvider.overrideWithValue(
          const Duration(milliseconds: 15),
        ),
      ],
    );
    addTearDown(container.dispose);

    final HazardsController controller = container.read(
      hazardsControllerProvider.notifier,
    );

    // 1. Initial fetch -> cache miss -> RPC call #1.
    controller.onViewportIdle(
      center: istanbul,
      zoom: 14.0,
      bounds: istanbulBounds,
    );
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(repo.calls, hasLength(1));

    // 2. Move ~40 m within 30 s -> cache hit -> still 1 RPC call.
    now = now.add(const Duration(seconds: 30));
    controller.onViewportIdle(
      center: const LatLngPoint(latitude: 41.0085, longitude: 28.9787),
      zoom: 14.0,
      bounds: istanbulBounds,
    );
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(repo.calls, hasLength(1));
    expect(container.read(hazardsControllerProvider).hazards, <Hazard>[
      pothole,
    ]);

    // 3. Advance past 60 s TTL -> cache miss -> RPC call #2.
    now = now.add(const Duration(seconds: 31));
    controller.onViewportIdle(
      center: istanbul,
      zoom: 14.0,
      bounds: istanbulBounds,
    );
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(repo.calls, hasLength(2));

    // 4. Move ~1.5 km away -> different bucket -> cache miss -> RPC call #3.
    controller.onViewportIdle(
      center: const LatLngPoint(latitude: 41.0220, longitude: 28.9920),
      zoom: 14.0,
      bounds: istanbulBounds,
    );
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(repo.calls, hasLength(3));
  });

  test('does not fetch when backend is unavailable and discards stale in-flight results', () async {
    final Completer<HazardsResult> completer = Completer<HazardsResult>();
    final _RecordingHazardRepository repo = _RecordingHazardRepository()
      ..pendingCompleter = completer;

    final ProviderContainer offlineContainer = ProviderContainer(
      overrides: [
        backendStatusProvider.overrideWithValue(BackendStatus.unavailable),
        hazardRepositoryProvider.overrideWithValue(repo),
        hazardsDebounceDurationProvider.overrideWithValue(
          const Duration(milliseconds: 15),
        ),
      ],
    );
    addTearDown(offlineContainer.dispose);

    offlineContainer
        .read(hazardsControllerProvider.notifier)
        .onViewportIdle(center: istanbul, zoom: 15.0, bounds: istanbulBounds);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(repo.calls, isEmpty);
    expect(
      offlineContainer.read(hazardsControllerProvider).isBackendAvailable,
      isFalse,
    );

    // Now test stale response discard when zooming out while in-flight.
    final ProviderContainer onlineContainer = ProviderContainer(
      overrides: [
        backendStatusProvider.overrideWithValue(BackendStatus.available),
        hazardRepositoryProvider.overrideWithValue(repo),
        hazardsDebounceDurationProvider.overrideWithValue(
          const Duration(milliseconds: 15),
        ),
      ],
    );
    addTearDown(onlineContainer.dispose);

    final HazardsController controller = onlineContainer.read(
      hazardsControllerProvider.notifier,
    );
    controller.onViewportIdle(
      center: istanbul,
      zoom: 15.0,
      bounds: istanbulBounds,
    );
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(repo.calls, hasLength(1));

    // Zoom out before RPC resolves.
    controller.onViewportIdle(center: istanbul, zoom: 8.0);
    completer.complete(const HazardsSuccess(<Hazard>[pothole]));
    await Future<void>.delayed(Duration.zero);

    expect(onlineContainer.read(hazardsControllerProvider).hazards, isEmpty);
  });

  test(
    'stores non-blocking failure without throwing or caching errors',
    () async {
      final _RecordingHazardRepository repo = _RecordingHazardRepository()
        ..nextResult = const HazardsFailure(NetworkFailure('Timeout'));
      final ProviderContainer container = ProviderContainer(
        overrides: [
          backendStatusProvider.overrideWithValue(BackendStatus.available),
          hazardRepositoryProvider.overrideWithValue(repo),
          hazardsDebounceDurationProvider.overrideWithValue(
            const Duration(milliseconds: 15),
          ),
        ],
      );
      addTearDown(container.dispose);

      final HazardsController controller = container.read(
        hazardsControllerProvider.notifier,
      );
      controller.onViewportIdle(
        center: istanbul,
        zoom: 14.0,
        bounds: istanbulBounds,
      );
      await Future<void>.delayed(const Duration(milliseconds: 40));

      final HazardsViewState state = container.read(hazardsControllerProvider);
      expect(state.isLoading, isFalse);
      expect(state.lastFailure, isA<NetworkFailure>());
      expect(state.hazards, isEmpty);

      // Failures are not cached; next call retries repository.
      repo.nextResult = const HazardsSuccess(<Hazard>[pothole]);
      controller.onViewportIdle(
        center: istanbul,
        zoom: 14.0,
        bounds: istanbulBounds,
      );
      await Future<void>.delayed(const Duration(milliseconds: 40));

      expect(repo.calls, hasLength(2));
      expect(container.read(hazardsControllerProvider).hazards, <Hazard>[
        pothole,
      ]);
      expect(container.read(hazardsControllerProvider).lastFailure, isNull);
    },
  );

  test('voteHazard invalidates cache, updates status or removes fixed hazard, and refreshes viewport', () async {
    const Hazard possiblyFixedHazard = Hazard(
      id: 'h-1',
      type: HazardType.pothole,
      position: istanbul,
      confidence: 0.8,
      status: HazardStatus.possiblyFixed,
    );
    final DateTime now = DateTime.utc(2026, 12, 9, 12, 0, 0);
    final _RecordingHazardRepository repo = _RecordingHazardRepository()
      ..nextResult = const HazardsSuccess(<Hazard>[possiblyFixedHazard]);

    final ProviderContainer container = ProviderContainer(
      overrides: [
        backendStatusProvider.overrideWithValue(BackendStatus.available),
        hazardRepositoryProvider.overrideWithValue(repo),
        hazardsClockProvider.overrideWithValue(() => now),
        hazardsDebounceDurationProvider.overrideWithValue(
          const Duration(milliseconds: 15),
        ),
      ],
    );
    addTearDown(container.dispose);

    final HazardsController controller = container.read(
      hazardsControllerProvider.notifier,
    );

    // Populate cache with initial fetch.
    controller.onViewportIdle(
      center: istanbul,
      zoom: 15.0,
      bounds: istanbulBounds,
    );
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(repo.calls, hasLength(1));

    // Vote still_there -> returns active, invalidates cache, refreshes viewport.
    repo.nextVoteResult = const HazardVoteSuccess(HazardStatus.active);
    repo.nextResult = const HazardsSuccess(<Hazard>[pothole]);
    final HazardVoteResult stillThereResult = await controller.voteHazard(
      'h-1',
      HazardVerdict.stillThere,
    );
    expect(stillThereResult, isA<HazardVoteSuccess>());
    expect(repo.voteCalls, hasLength(1));
    expect(repo.voteCalls.single.verdict, HazardVerdict.stillThere);
    expect(
      container.read(hazardsControllerProvider).hazards.single.status,
      HazardStatus.active,
    );

    await Future<void>.delayed(Duration.zero);
    expect(repo.calls, hasLength(2));

    // Vote fixed -> returns null (fixed), removes hazard from state, refreshes viewport.
    repo.nextVoteResult = const HazardVoteSuccess(null);
    repo.nextResult = const HazardsSuccess(<Hazard>[]);
    final HazardVoteResult fixedResult = await controller.voteHazard(
      'h-1',
      HazardVerdict.fixed,
    );
    expect(fixedResult, isA<HazardVoteSuccess>());
    expect((fixedResult as HazardVoteSuccess).isFixed, isTrue);
    expect(container.read(hazardsControllerProvider).hazards, isEmpty);

    await Future<void>.delayed(Duration.zero);
    expect(repo.calls, hasLength(3));
  });

  test('voteHazard returns BackendUnavailableFailure when offline and preserves cache on error', () async {
    final _RecordingHazardRepository repo = _RecordingHazardRepository()
      ..nextResult = const HazardsSuccess(<Hazard>[pothole])
      ..nextVoteResult = const HazardVoteFailure(NetworkFailure('Offline'));

    final ProviderContainer offlineContainer = ProviderContainer(
      overrides: [
        backendStatusProvider.overrideWithValue(BackendStatus.unavailable),
        hazardRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(offlineContainer.dispose);

    final HazardVoteResult offlineResult = await offlineContainer
        .read(hazardsControllerProvider.notifier)
        .voteHazard('h-1', HazardVerdict.stillThere);
    expect(offlineResult.failureOrNull, isA<BackendUnavailableFailure>());
    expect(repo.voteCalls, isEmpty);

    final ProviderContainer onlineContainer = ProviderContainer(
      overrides: [
        backendStatusProvider.overrideWithValue(BackendStatus.available),
        hazardRepositoryProvider.overrideWithValue(repo),
        hazardsDebounceDurationProvider.overrideWithValue(
          const Duration(milliseconds: 15),
        ),
      ],
    );
    addTearDown(onlineContainer.dispose);

    final HazardsController controller = onlineContainer.read(
      hazardsControllerProvider.notifier,
    );
    controller.onViewportIdle(
      center: istanbul,
      zoom: 15.0,
      bounds: istanbulBounds,
    );
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(repo.calls, hasLength(1));

    final HazardVoteResult failResult = await controller.voteHazard(
      'h-1',
      HazardVerdict.fixed,
    );
    expect(failResult.failureOrNull, isA<NetworkFailure>());
    await Future<void>.delayed(Duration.zero);
    // Cache was NOT invalidated and no extra refresh occurred.
    expect(repo.calls, hasLength(1));
  });

  test('recordLocalHazard adds optimistic marker, clears cache, and schedules viewport refresh', () async {
    final DateTime now = DateTime.utc(2026, 12, 12, 12, 0, 0);
    final _RecordingHazardRepository repo = _RecordingHazardRepository()
      ..nextResult = const HazardsSuccess(<Hazard>[pothole]);

    final ProviderContainer container = ProviderContainer(
      overrides: [
        backendStatusProvider.overrideWithValue(BackendStatus.available),
        hazardRepositoryProvider.overrideWithValue(repo),
        hazardsClockProvider.overrideWithValue(() => now),
        hazardsDebounceDurationProvider.overrideWithValue(
          const Duration(milliseconds: 15),
        ),
        hazardsLocalRefreshDelayProvider.overrideWithValue(
          const Duration(milliseconds: 30),
        ),
      ],
    );
    addTearDown(container.dispose);

    final HazardsController controller = container.read(
      hazardsControllerProvider.notifier,
    );

    // Populate cache with initial fetch.
    controller.onViewportIdle(
      center: istanbul,
      zoom: 15.0,
      bounds: istanbulBounds,
    );
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(repo.calls, hasLength(1));

    // Record optimistic local unconfirmed hazard.
    const Hazard localBump = Hazard(
      id: 'local_r1',
      type: HazardType.bump,
      position: LatLngPoint(latitude: 41.0090, longitude: 28.9790),
      confidence: 0.2,
      status: HazardStatus.unconfirmed,
      uniqueDevices: 1,
    );
    const Hazard serverBump = Hazard(
      id: 'server-bump-1',
      type: HazardType.bump,
      position: LatLngPoint(latitude: 41.0090, longitude: 28.9790),
      confidence: 0.2,
      status: HazardStatus.unconfirmed,
      uniqueDevices: 1,
    );
    repo.nextResult = const HazardsSuccess(<Hazard>[pothole, serverBump]);

    controller.recordLocalHazard(localBump);

    // Optimistic marker appears synchronously before server refresh.
    expect(
      container.read(hazardsControllerProvider).hazards,
      containsAll(<Hazard>[pothole, localBump]),
    );

    // After local refresh delay, cache was cleared so backend is queried and
    // replaces optimistic marker with server list.
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(repo.calls, hasLength(2));
    expect(container.read(hazardsControllerProvider).hazards, <Hazard>[
      pothole,
      serverBump,
    ]);
  });

  test('removeLocalHazard immediately removes matching optimistic hazard without touching others', () async {
    final _RecordingHazardRepository repo = _RecordingHazardRepository();
    final ProviderContainer container = ProviderContainer(
      overrides: [
        backendStatusProvider.overrideWithValue(BackendStatus.unavailable),
        hazardRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    final HazardsController controller = container.read(
      hazardsControllerProvider.notifier,
    );
    const Hazard localA = Hazard(
      id: 'local_a',
      type: HazardType.pothole,
      position: istanbul,
      confidence: 0.2,
      status: HazardStatus.unconfirmed,
    );
    const Hazard localB = Hazard(
      id: 'local_b',
      type: HazardType.bump,
      position: istanbul,
      confidence: 0.2,
      status: HazardStatus.unconfirmed,
    );

    controller.recordLocalHazard(localA);
    controller.recordLocalHazard(localB);
    expect(container.read(hazardsControllerProvider).hazards, <Hazard>[
      localA,
      localB,
    ]);

    controller.removeLocalHazard('local_a');
    expect(container.read(hazardsControllerProvider).hazards, <Hazard>[localB]);
    // Offline mode should never schedule a repository fetch.
    expect(repo.calls, isEmpty);
  });
}

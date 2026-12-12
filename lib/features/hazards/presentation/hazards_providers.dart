import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/core/supabase/backend_status.dart';
import 'package:yolgoz/core/supabase/supabase_providers.dart';
import 'package:yolgoz/features/hazards/data/hazard_rpc_client.dart';
import 'package:yolgoz/features/hazards/data/supabase_hazard_repository.dart';
import 'package:yolgoz/features/hazards/data/unavailable_hazard_repository.dart';
import 'package:yolgoz/features/hazards/domain/geo_bounds.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_cache.dart';
import 'package:yolgoz/features/hazards/domain/hazard_repository.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_verdict.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

/// Clock source used for hazard cache expiration; overridable in tests.
final Provider<DateTime Function()> hazardsClockProvider =
    Provider<DateTime Function()>(
      (Ref ref) =>
          () => DateTime.now(),
    );

/// Debounce duration applied after camera idle before fetching hazards.
final Provider<Duration> hazardsDebounceDurationProvider = Provider<Duration>(
  (Ref ref) => HazardQueryConstants.idleDebounce,
);

/// Delay before refreshing the viewport after recording an optimistic local hazard.
final Provider<Duration> hazardsLocalRefreshDelayProvider = Provider<Duration>(
  (Ref ref) => const Duration(milliseconds: 1500),
);

/// Exposes a [HazardRpcClient] when Supabase is initialized, else `null`.
final Provider<HazardRpcClient?> hazardRpcClientProvider =
    Provider<HazardRpcClient?>((Ref ref) {
      final SupabaseClient? client = ref.watch(supabaseClientProvider);
      if (client == null) {
        return null;
      }
      return SupabaseHazardRpcClient(client);
    });

/// Exposes the active [HazardRepository].
final Provider<HazardRepository> hazardRepositoryProvider =
    Provider<HazardRepository>((Ref ref) {
      final BackendStatus status = ref.watch(backendStatusProvider);
      final HazardRpcClient? rpcClient = ref.watch(hazardRpcClientProvider);
      if (status == BackendStatus.unavailable || rpcClient == null) {
        return const UnavailableHazardRepository();
      }
      return SupabaseHazardRepository(rpcClient);
    });

/// Immutable UI state for displayed hazards and backend availability.
final class HazardsViewState {
  /// Creates a [HazardsViewState].
  const HazardsViewState({
    this.hazards = const <Hazard>[],
    this.isLoading = false,
    this.isBackendAvailable = true,
    this.lastFailure,
  });

  /// Hazards currently visible on the map.
  final List<Hazard> hazards;

  /// Whether a `nearby_hazards` request is currently in flight.
  final bool isLoading;

  /// Whether the Supabase backend is currently available.
  final bool isBackendAvailable;

  /// Most recent non-blocking fetch failure, if any.
  final Failure? lastFailure;

  /// Returns a copy of this state with updated fields.
  HazardsViewState copyWith({
    List<Hazard>? hazards,
    bool? isLoading,
    bool? isBackendAvailable,
    Failure? lastFailure,
    bool clearFailure = false,
  }) {
    return HazardsViewState(
      hazards: hazards ?? this.hazards,
      isLoading: isLoading ?? this.isLoading,
      isBackendAvailable: isBackendAvailable ?? this.isBackendAvailable,
      lastFailure: clearFailure ? null : (lastFailure ?? this.lastFailure),
    );
  }
}

final class _ViewportQuery {
  const _ViewportQuery({required this.center, required this.zoom, this.bounds});

  final LatLngPoint center;
  final double zoom;
  final GeoBounds? bounds;
}

/// Manages debounced, zoom-gated, and cached hazard fetching for the map.
final class HazardsController extends Notifier<HazardsViewState> {
  final HazardMemoryCache _cache = HazardMemoryCache();

  late HazardRepository _repository;
  late DateTime Function() _clock;
  late Duration _debounceDuration;
  late Duration _localRefreshDelay;

  Timer? _debounceTimer;
  Timer? _localRefreshTimer;
  _ViewportQuery? _lastQuery;
  int _activeRequestToken = 0;

  @override
  HazardsViewState build() {
    _repository = ref.watch(hazardRepositoryProvider);
    _clock = ref.watch(hazardsClockProvider);
    _debounceDuration = ref.watch(hazardsDebounceDurationProvider);
    _localRefreshDelay = ref.watch(hazardsLocalRefreshDelayProvider);
    final BackendStatus backendStatus = ref.watch(backendStatusProvider);
    final bool isAvailable = backendStatus == BackendStatus.available;

    _debounceTimer?.cancel();
    _debounceTimer = null;
    _localRefreshTimer?.cancel();
    _localRefreshTimer = null;
    _activeRequestToken += 1;

    ref.onDispose(() {
      _debounceTimer?.cancel();
      _debounceTimer = null;
      _localRefreshTimer?.cancel();
      _localRefreshTimer = null;
      _activeRequestToken += 1;
    });

    final _ViewportQuery? lastQuery = _lastQuery;
    if (isAvailable &&
        lastQuery != null &&
        lastQuery.zoom.isFinite &&
        lastQuery.zoom >= HazardQueryConstants.minFetchZoom) {
      _scheduleFetch(lastQuery);
    }

    return HazardsViewState(isBackendAvailable: isAvailable);
  }

  /// Evaluates a camera idle snapshot and schedules a debounced fetch if eligible.
  void onViewportIdle({
    required LatLngPoint center,
    required double zoom,
    GeoBounds? bounds,
  }) {
    final _ViewportQuery query = _ViewportQuery(
      center: center,
      zoom: zoom,
      bounds: bounds,
    );
    _lastQuery = query;
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _localRefreshTimer?.cancel();
    _localRefreshTimer = null;

    if (!zoom.isFinite || zoom < HazardQueryConstants.minFetchZoom) {
      _activeRequestToken += 1;
      if (state.hazards.isNotEmpty ||
          state.isLoading ||
          state.lastFailure != null) {
        state = state.copyWith(
          hazards: const <Hazard>[],
          isLoading: false,
          clearFailure: true,
        );
      }
      return;
    }

    if (!state.isBackendAvailable) {
      _activeRequestToken += 1;
      return;
    }

    _scheduleFetch(query);
  }

  /// Immediately adds an optimistic local [hazard] to the map, invalidates the
  /// 60-second in-memory viewport cache, and schedules a viewport refresh when
  /// the backend is available so server data replaces the optimistic marker.
  void recordLocalHazard(Hazard hazard, {bool immediateRefresh = false}) {
    final List<Hazard> updated = <Hazard>[
      ...state.hazards.where((Hazard h) => h.id != hazard.id),
      hazard,
    ];
    state = state.copyWith(hazards: updated);
    _cache.clear();

    final _ViewportQuery? lastQuery = _lastQuery;
    if (!state.isBackendAvailable ||
        lastQuery == null ||
        !lastQuery.zoom.isFinite ||
        lastQuery.zoom < HazardQueryConstants.minFetchZoom) {
      return;
    }

    _localRefreshTimer?.cancel();
    if (immediateRefresh) {
      _localRefreshTimer = null;
      unawaited(_executeFetch(lastQuery));
      return;
    }

    _localRefreshTimer = Timer(_localRefreshDelay, () {
      _localRefreshTimer = null;
      unawaited(_executeFetch(lastQuery));
    });
  }

  /// Immediately removes an optimistic local hazard with [localId] from the map.
  void removeLocalHazard(String localId) {
    final List<Hazard> remaining = state.hazards
        .where((Hazard h) => h.id != localId)
        .toList(growable: false);
    if (remaining.length != state.hazards.length) {
      state = state.copyWith(hazards: remaining);
    }
  }

  /// Submits a community [verdict] for [hazardId], invalidating the in-memory
  /// cache and refreshing the current viewport hazards on success.
  Future<HazardVoteResult> voteHazard(
    String hazardId,
    HazardVerdict verdict,
  ) async {
    if (!state.isBackendAvailable) {
      return const HazardVoteFailure(
        BackendUnavailableFailure('Supabase backend is unavailable.'),
      );
    }

    final HazardVoteResult result = await _repository.vote(hazardId, verdict);
    if (!ref.mounted) {
      return result;
    }

    if (result is HazardVoteSuccess) {
      _cache.clear();
      _debounceTimer?.cancel();
      _debounceTimer = null;

      if (result.isFixed) {
        final List<Hazard> remaining = state.hazards
            .where((Hazard h) => h.id != hazardId)
            .toList(growable: false);
        state = state.copyWith(hazards: remaining);
      } else if (result.resultingStatus != null) {
        final HazardStatus nextStatus = result.resultingStatus!;
        final List<Hazard> updated = state.hazards
            .map((Hazard h) {
              if (h.id != hazardId || h.status == nextStatus) {
                return h;
              }
              return Hazard(
                id: h.id,
                type: h.type,
                position: h.position,
                confidence: h.confidence,
                status: nextStatus,
                uniqueDevices: h.uniqueDevices,
              );
            })
            .toList(growable: false);
        state = state.copyWith(hazards: updated);
      }

      final _ViewportQuery? lastQuery = _lastQuery;
      if (lastQuery != null &&
          lastQuery.zoom.isFinite &&
          lastQuery.zoom >= HazardQueryConstants.minFetchZoom) {
        unawaited(_executeFetch(lastQuery));
      }
    }

    return result;
  }

  void _scheduleFetch(_ViewportQuery query) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, () {
      _debounceTimer = null;
      unawaited(_executeFetch(query));
    });
  }

  Future<void> _executeFetch(_ViewportQuery query) async {
    if (!ref.mounted || !state.isBackendAvailable) {
      return;
    }

    final double radiusM = query.bounds != null
        ? query.bounds!.radiusFromCenter(query.center)
        : HazardQueryConstants.defaultFallbackRadiusM;

    final List<Hazard>? cached = _cache.get(
      center: query.center,
      radiusM: radiusM,
      now: _clock(),
    );
    if (cached != null) {
      state = state.copyWith(
        hazards: cached,
        isLoading: false,
        clearFailure: true,
      );
      return;
    }

    final int requestToken = ++_activeRequestToken;
    state = state.copyWith(isLoading: true, clearFailure: true);

    final HazardsResult result = await _repository.nearby(
      query.center,
      radiusM,
    );
    if (!ref.mounted || requestToken != _activeRequestToken) {
      return;
    }

    switch (result) {
      case HazardsSuccess(:final List<Hazard> hazards):
        _cache.put(
          center: query.center,
          radiusM: radiusM,
          hazards: hazards,
          now: _clock(),
        );
        state = state.copyWith(
          hazards: hazards,
          isLoading: false,
          clearFailure: true,
        );
      case HazardsFailure(:final Failure failure):
        state = state.copyWith(isLoading: false, lastFailure: failure);
    }
  }
}

/// Provides [HazardsController] and its [HazardsViewState].
final NotifierProvider<HazardsController, HazardsViewState>
hazardsControllerProvider =
    NotifierProvider<HazardsController, HazardsViewState>(
      HazardsController.new,
    );

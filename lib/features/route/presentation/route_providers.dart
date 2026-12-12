import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yolgoz/core/config/app_config.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_repository.dart';
import 'package:yolgoz/features/hazards/presentation/hazards_providers.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/domain/location_repository.dart';
import 'package:yolgoz/features/map/domain/map_constants.dart';
import 'package:yolgoz/features/map/presentation/map_providers.dart';
import 'package:yolgoz/features/route/data/open_route_service_repository.dart';
import 'package:yolgoz/features/route/domain/place_suggestion.dart';
import 'package:yolgoz/features/route/domain/route_hazard_analyzer.dart';
import 'package:yolgoz/features/route/domain/route_hazard_summary.dart';
import 'package:yolgoz/features/route/domain/route_path.dart';
import 'package:yolgoz/features/route/domain/route_repository.dart';

/// Provides the compile-time OpenRouteService API key; overridable in tests.
final Provider<String> orsApiKeyProvider = Provider<String>(
  (Ref ref) => AppConfig.orsApiKey,
);

/// Provides the active [RouteRepository] backed by OpenRouteService free tier.
final Provider<RouteRepository> routeRepositoryProvider =
    Provider<RouteRepository>((Ref ref) {
      final String apiKey = ref.watch(orsApiKeyProvider);
      return OpenRouteServiceRepository(apiKey: apiKey);
    });

/// Provides the pure-Dart [RouteHazardAnalyzer].
final Provider<RouteHazardAnalyzer> routeHazardAnalyzerProvider =
    Provider<RouteHazardAnalyzer>((Ref ref) => const RouteHazardAnalyzer());

/// Immutable RAM-only UI state for the Route Hazard Summary screen.
///
/// Origin, destination, and route geometry are never persisted to disk or
/// transmitted to YolGöz servers.
final class RouteSummaryState {
  /// Creates a [RouteSummaryState].
  const RouteSummaryState({
    required this.isConfigured,
    this.origin = MapConstants.turkiyeCenter,
    this.isUsingCurrentLocation = false,
    this.isLocatingOrigin = false,
    this.query = '',
    this.hasSearched = false,
    this.isSearching = false,
    this.suggestions = const <PlaceSuggestion>[],
    this.selectedDestination,
    this.isAnalyzing = false,
    this.summary,
    this.error,
    this.hazardsUnavailable = false,
  });

  /// Whether `ORS_API_KEY` is configured for routing and geocoding.
  final bool isConfigured;

  /// Current trip origin held strictly in RAM.
  final LatLngPoint origin;

  /// Whether [origin] came from a live GPS fix rather than the map center.
  final bool isUsingCurrentLocation;

  /// Whether a one-shot GPS origin fix is in flight.
  final bool isLocatingOrigin;

  /// Current destination search query text.
  final String query;

  /// Whether at least one destination search has completed for the current input.
  final bool hasSearched;

  /// Whether destination autocomplete is currently in flight.
  final bool isSearching;

  /// Autocomplete suggestions returned by OpenRouteService.
  final List<PlaceSuggestion> suggestions;

  /// Destination chosen by the user for analysis, if any.
  final PlaceSuggestion? selectedDestination;

  /// Whether route fetching and hazard corridor analysis are in flight.
  final bool isAnalyzing;

  /// Computed hazard summary along the selected route, if available.
  final RouteHazardSummary? summary;

  /// Most recent routing or geocoding failure, if any.
  final Failure? error;

  /// Whether one or more `nearby` hazard queries failed during analysis.
  final bool hazardsUnavailable;

  /// Returns a copy of this state with updated fields.
  RouteSummaryState copyWith({
    bool? isConfigured,
    LatLngPoint? origin,
    bool? isUsingCurrentLocation,
    bool? isLocatingOrigin,
    String? query,
    bool? hasSearched,
    bool? isSearching,
    List<PlaceSuggestion>? suggestions,
    PlaceSuggestion? selectedDestination,
    bool clearDestination = false,
    bool? isAnalyzing,
    RouteHazardSummary? summary,
    bool clearSummary = false,
    Failure? error,
    bool clearError = false,
    bool? hazardsUnavailable,
  }) {
    return RouteSummaryState(
      isConfigured: isConfigured ?? this.isConfigured,
      origin: origin ?? this.origin,
      isUsingCurrentLocation:
          isUsingCurrentLocation ?? this.isUsingCurrentLocation,
      isLocatingOrigin: isLocatingOrigin ?? this.isLocatingOrigin,
      query: query ?? this.query,
      hasSearched: hasSearched ?? this.hasSearched,
      isSearching: isSearching ?? this.isSearching,
      suggestions: suggestions ?? this.suggestions,
      selectedDestination: clearDestination
          ? null
          : (selectedDestination ?? this.selectedDestination),
      isAnalyzing: isAnalyzing ?? this.isAnalyzing,
      summary: clearSummary ? null : (summary ?? this.summary),
      error: clearError ? null : (error ?? this.error),
      hazardsUnavailable: hazardsUnavailable ?? this.hazardsUnavailable,
    );
  }

  @override
  String toString() =>
      'RouteSummaryState(isConfigured: $isConfigured, '
      'isUsingCurrentLocation: $isUsingCurrentLocation, '
      'isSearching: $isSearching, suggestions: ${suggestions.length}, '
      'isAnalyzing: $isAnalyzing, hasSummary: ${summary != null}, '
      'hazardsUnavailable: $hazardsUnavailable)';
}

/// Manages RAM-only destination search, driving route lookup, and hazard
/// corridor matching for [RouteSummaryScreen].
final class RouteSummaryController extends Notifier<RouteSummaryState> {
  late RouteRepository _routeRepository;
  late HazardRepository _hazardRepository;
  late RouteHazardAnalyzer _analyzer;
  late LocationRepository _locationRepository;

  int _searchToken = 0;
  int _analyzeToken = 0;

  @override
  RouteSummaryState build() {
    final String apiKey = ref.watch(orsApiKeyProvider);
    _routeRepository = ref.watch(routeRepositoryProvider);
    _hazardRepository = ref.watch(hazardRepositoryProvider);
    _analyzer = ref.watch(routeHazardAnalyzerProvider);
    _locationRepository = ref.watch(locationRepositoryProvider);

    final MapViewState mapState = ref.read(mapControllerProvider);
    final bool hasLocationPermission =
        mapState.permissionStatus == LocationPermissionStatus.granted;

    return RouteSummaryState(
      isConfigured: apiKey.trim().isNotEmpty,
      origin: mapState.cameraTarget,
      isUsingCurrentLocation:
          hasLocationPermission &&
          mapState.cameraTarget != MapConstants.turkiyeCenter,
    );
  }

  /// Refreshes the RAM-only trip origin from the device's current GPS fix
  /// when location permission is granted.
  Future<void> refreshOriginFromGps() async {
    if (state.isLocatingOrigin) {
      return;
    }
    state = state.copyWith(isLocatingOrigin: true);
    try {
      final LocationPermissionStatus permission = await _locationRepository
          .checkPermission();
      if (!ref.mounted) {
        return;
      }
      if (permission != LocationPermissionStatus.granted) {
        state = state.copyWith(isLocatingOrigin: false);
        return;
      }
      final LocationFixResult fix = await _locationRepository
          .getCurrentPosition();
      if (!ref.mounted) {
        return;
      }
      switch (fix) {
        case LocationFixSuccess(:final LatLngPoint point):
          state = state.copyWith(
            origin: point,
            isUsingCurrentLocation: true,
            isLocatingOrigin: false,
          );
        case LocationFixFailure():
          state = state.copyWith(isLocatingOrigin: false);
      }
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(isLocatingOrigin: false);
      }
    }
  }

  /// Searches for destination suggestions matching [rawQuery].
  Future<void> searchPlaces(String rawQuery) async {
    final String trimmed = rawQuery.trim();
    final int token = ++_searchToken;

    if (trimmed.isEmpty) {
      state = state.copyWith(
        query: '',
        hasSearched: false,
        isSearching: false,
        suggestions: const <PlaceSuggestion>[],
        clearError: true,
      );
      return;
    }

    state = state.copyWith(
      query: rawQuery,
      isSearching: true,
      clearError: true,
      clearSummary: true,
    );

    final PlaceSearchResult result = await _routeRepository.searchPlaces(
      trimmed,
      focusPoint: state.origin,
    );
    if (!ref.mounted || token != _searchToken) {
      return;
    }

    switch (result) {
      case PlaceSearchSuccess(:final List<PlaceSuggestion> suggestions):
        state = state.copyWith(
          isSearching: false,
          hasSearched: true,
          suggestions: suggestions,
          clearError: true,
        );
      case PlaceSearchFailure(:final Failure failure):
        state = state.copyWith(
          isSearching: false,
          hasSearched: true,
          suggestions: const <PlaceSuggestion>[],
          error: failure,
        );
    }
  }

  /// Fetches the driving route to [destination], queries hazards covering the
  /// route bounds (capped at 10 km per query), and computes the corridor summary.
  Future<void> selectDestinationAndAnalyze(PlaceSuggestion destination) async {
    final int token = ++_analyzeToken;
    state = state.copyWith(
      selectedDestination: destination,
      query: destination.label,
      suggestions: const <PlaceSuggestion>[],
      hasSearched: false,
      isAnalyzing: true,
      clearSummary: true,
      clearError: true,
      hazardsUnavailable: false,
    );

    final DrivingRouteResult routeResult = await _routeRepository
        .fetchDrivingRoute(
          origin: state.origin,
          destination: destination.position,
        );
    if (!ref.mounted || token != _analyzeToken) {
      return;
    }

    switch (routeResult) {
      case DrivingRouteFailure(:final Failure failure):
        state = state.copyWith(isAnalyzing: false, error: failure);
        return;
      case DrivingRouteSuccess(:final RoutePath route):
        final List<RouteHazardQueryCircle> circles = _analyzer
            .computeHazardQueryCircles(route);
        final Map<String, Hazard> hazardsById = <String, Hazard>{};
        bool hazardsUnavailable = false;

        for (final RouteHazardQueryCircle circle in circles) {
          final HazardsResult hazardsResult = await _hazardRepository.nearby(
            circle.center,
            circle.radiusM,
          );
          if (!ref.mounted || token != _analyzeToken) {
            return;
          }
          switch (hazardsResult) {
            case HazardsSuccess(:final List<Hazard> hazards):
              for (final Hazard hazard in hazards) {
                hazardsById[hazard.id] = hazard;
              }
            case HazardsFailure():
              hazardsUnavailable = true;
          }
        }

        final RouteHazardSummary summary = _analyzer.findHazardsAlongRoute(
          route,
          hazardsById.values.toList(growable: false),
        );
        state = state.copyWith(
          isAnalyzing: false,
          summary: summary,
          hazardsUnavailable: hazardsUnavailable,
          clearError: true,
        );
    }
  }

  /// Clears destination, suggestions, summary, and error from RAM.
  void clear() {
    _searchToken += 1;
    _analyzeToken += 1;
    state = state.copyWith(
      query: '',
      hasSearched: false,
      isSearching: false,
      suggestions: const <PlaceSuggestion>[],
      clearDestination: true,
      isAnalyzing: false,
      clearSummary: true,
      clearError: true,
      hazardsUnavailable: false,
    );
  }
}

/// Provides [RouteSummaryController] and its [RouteSummaryState].
final NotifierProvider<RouteSummaryController, RouteSummaryState>
routeSummaryControllerProvider =
    NotifierProvider<RouteSummaryController, RouteSummaryState>(
      RouteSummaryController.new,
    );

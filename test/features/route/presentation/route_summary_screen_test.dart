import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_repository.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/hazards/domain/hazard_verdict.dart';
import 'package:yolgoz/features/hazards/presentation/hazards_providers.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/domain/location_repository.dart';
import 'package:yolgoz/features/map/presentation/map_providers.dart';
import 'package:yolgoz/features/route/domain/place_suggestion.dart';
import 'package:yolgoz/features/route/domain/route_path.dart';
import 'package:yolgoz/features/route/domain/route_repository.dart';
import 'package:yolgoz/features/route/presentation/route_providers.dart';
import 'package:yolgoz/features/route/presentation/route_summary_screen.dart';

class _FakeLocationRepository implements LocationRepository {
  @override
  Future<LocationPermissionStatus> checkPermission() async =>
      LocationPermissionStatus.granted;

  @override
  Future<LocationPermissionStatus> requestPermission() async =>
      LocationPermissionStatus.granted;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationFixResult> getCurrentPosition() async =>
      const LocationFixSuccess(
        LatLngPoint(latitude: 41.0000, longitude: 29.0000),
      );

  @override
  Future<bool> openAppSettings() async => true;
}

class _FakeRouteRepository implements RouteRepository {
  _FakeRouteRepository({this.searchResult, this.routeResult});

  PlaceSearchResult? searchResult;
  DrivingRouteResult? routeResult;

  @override
  Future<PlaceSearchResult> searchPlaces(
    String query, {
    LatLngPoint? focusPoint,
  }) async {
    return searchResult ??
        const PlaceSearchSuccess(<PlaceSuggestion>[
          PlaceSuggestion(
            label: 'Kadıköy, İstanbul',
            position: LatLngPoint(latitude: 41.0100, longitude: 29.0000),
          ),
        ]);
  }

  @override
  Future<DrivingRouteResult> fetchDrivingRoute({
    required LatLngPoint origin,
    required LatLngPoint destination,
  }) async {
    return routeResult ??
        DrivingRouteSuccess(
          RoutePath(
            points: const <LatLngPoint>[
              LatLngPoint(latitude: 41.0000, longitude: 29.0000),
              LatLngPoint(latitude: 41.0100, longitude: 29.0000),
            ],
            distanceKm: 4.8,
            durationMinutes: 11.4,
          ),
        );
  }
}

class _FakeHazardRepository implements HazardRepository {
  _FakeHazardRepository(this.result);

  final HazardsResult result;
  int nearbyCalls = 0;

  @override
  Future<HazardsResult> nearby(LatLngPoint center, double radiusM) async {
    nearbyCalls += 1;
    return result;
  }

  @override
  Future<HazardVoteResult> vote(String hazardId, HazardVerdict verdict) async =>
      const HazardVoteSuccess(HazardStatus.active);
}

Widget _buildTestApp({
  required Locale locale,
  required String apiKey,
  required RouteRepository routeRepository,
  required HazardRepository hazardRepository,
}) {
  return ProviderScope(
    overrides: [
      orsApiKeyProvider.overrideWithValue(apiKey),
      routeRepositoryProvider.overrideWithValue(routeRepository),
      hazardRepositoryProvider.overrideWithValue(hazardRepository),
      locationRepositoryProvider.overrideWithValue(_FakeLocationRepository()),
    ],
    child: MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const RouteSummaryScreen(),
    ),
  );
}

void main() {
  final List<Hazard> sampleHazards = <Hazard>[
    const Hazard(
      id: 'p1',
      type: HazardType.pothole,
      position: LatLngPoint(latitude: 41.0040, longitude: 29.0001), // ~8 m
      confidence: 0.9,
      status: HazardStatus.active,
      uniqueDevices: 6,
      maxMagnitude: 15.0, // severe
    ),
    const Hazard(
      id: 'p2',
      type: HazardType.pothole,
      position: LatLngPoint(latitude: 41.0060, longitude: 29.0001), // ~8 m
      confidence: 0.5,
      status: HazardStatus.unconfirmed,
      uniqueDevices: 2,
      maxMagnitude: 9.5,
    ),
    const Hazard(
      id: 'b1',
      type: HazardType.bump,
      position: LatLngPoint(latitude: 41.0080, longitude: 28.9999), // ~8 m
      confidence: 0.7,
      status: HazardStatus.active,
      uniqueDevices: 5,
      maxMagnitude: 7.5,
    ),
    // Outside 35 m corridor (~100 m east) — must not be counted.
    const Hazard(
      id: 'far',
      type: HazardType.pothole,
      position: LatLngPoint(latitude: 41.0050, longitude: 29.0012),
      confidence: 0.95,
      status: HazardStatus.active,
      uniqueDevices: 10,
      maxMagnitude: 16.0,
    ),
  ];

  testWidgets(
    'shows localized missing-API-key notice when ORS_API_KEY is empty (TR and EN)',
    (WidgetTester tester) async {
      final _FakeRouteRepository routeRepo = _FakeRouteRepository();
      final _FakeHazardRepository hazardRepo = _FakeHazardRepository(
        HazardsSuccess(sampleHazards),
      );

      await tester.pumpWidget(
        _buildTestApp(
          locale: const Locale('tr'),
          apiKey: '',
          routeRepository: routeRepo,
          hazardRepository: hazardRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(RouteSummaryScreen.apiKeyMissingCardKey),
        findsOneWidget,
      );
      expect(find.text('Rota servisi yapılandırılmadı'), findsOneWidget);
      expect(find.textContaining('ORS_API_KEY'), findsOneWidget);
      expect(find.textContaining('RAM'), findsOneWidget);

      await tester.pumpWidget(
        _buildTestApp(
          locale: const Locale('en'),
          apiKey: '',
          routeRepository: routeRepo,
          hazardRepository: hazardRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Route service not configured'), findsOneWidget);
      expect(find.textContaining('RAM only'), findsOneWidget);
    },
  );

  testWidgets(
    'searches destination, analyzes route corridor, and shows TR summary',
    (WidgetTester tester) async {
      final _FakeRouteRepository routeRepo = _FakeRouteRepository();
      final _FakeHazardRepository hazardRepo = _FakeHazardRepository(
        HazardsSuccess(sampleHazards),
      );

      await tester.pumpWidget(
        _buildTestApp(
          locale: const Locale('tr'),
          apiKey: 'test-key',
          routeRepository: routeRepo,
          hazardRepository: hazardRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Başlangıç: Mevcut konumunuz'), findsOneWidget);

      await tester.enterText(
        find.byKey(RouteSummaryScreen.destinationFieldKey),
        'Kadıköy',
      );
      await tester.tap(find.byKey(RouteSummaryScreen.searchButtonKey));
      await tester.pumpAndSettle();

      expect(find.text('Kadıköy, İstanbul'), findsOneWidget);

      await tester.tap(find.text('Kadıköy, İstanbul'));
      await tester.pumpAndSettle();

      expect(find.byKey(RouteSummaryScreen.summaryCardKey), findsOneWidget);
      expect(find.text('Bu rotada 2 çukur, 1 tümsek var'), findsOneWidget);
      expect(find.text('4.8 km'), findsOneWidget);
      expect(find.text('11 dk'), findsOneWidget);
      expect(find.text('Çukur: 2'), findsOneWidget);
      expect(find.text('Tümsek: 1'), findsOneWidget);
      expect(find.text('Onaylı: 2'), findsOneWidget);
      expect(find.text('Onay bekliyor: 1'), findsOneWidget);
      expect(find.text('Derin: 1'), findsOneWidget);
      expect(hazardRepo.nearbyCalls, 1);
    },
  );

  testWidgets(
    'displays English summary and offline-hazards warning when hazard backend fails',
    (WidgetTester tester) async {
      final _FakeRouteRepository routeRepo = _FakeRouteRepository();
      final _FakeHazardRepository offlineHazardRepo = _FakeHazardRepository(
        const HazardsFailure(BackendUnavailableFailure('offline')),
      );

      await tester.pumpWidget(
        _buildTestApp(
          locale: const Locale('en'),
          apiKey: 'test-key',
          routeRepository: routeRepo,
          hazardRepository: offlineHazardRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(RouteSummaryScreen.destinationFieldKey),
        'Kadıköy',
      );
      await tester.tap(find.byKey(RouteSummaryScreen.searchButtonKey));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Kadıköy, İstanbul'));
      await tester.pumpAndSettle();

      expect(
        find.text('0 potholes, 0 speed bumps on this route'),
        findsOneWidget,
      );
      expect(find.text('4.8 km'), findsOneWidget);
      expect(find.text('11 min'), findsOneWidget);
      expect(
        find.text(
          'Hazard backend is offline; hazards along this route may be incomplete.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'shows localized rate-limit error when OpenRouteService returns 429',
    (WidgetTester tester) async {
      final _FakeRouteRepository routeRepo = _FakeRouteRepository(
        searchResult: const PlaceSearchFailure(
          ServerRejectionFailure('rate limit', code: '429'),
        ),
      );
      final _FakeHazardRepository hazardRepo = _FakeHazardRepository(
        const HazardsSuccess(<Hazard>[]),
      );

      await tester.pumpWidget(
        _buildTestApp(
          locale: const Locale('tr'),
          apiKey: 'test-key',
          routeRepository: routeRepo,
          hazardRepository: hazardRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(RouteSummaryScreen.destinationFieldKey),
        'Taksim',
      );
      await tester.tap(find.byKey(RouteSummaryScreen.searchButtonKey));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Ücretsiz rota kotasına ulaşıldı. Lütfen biraz sonra tekrar deneyin.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('shows localized network error when driving route fetch fails', (
    WidgetTester tester,
  ) async {
    final _FakeRouteRepository routeRepo = _FakeRouteRepository(
      routeResult: const DrivingRouteFailure(NetworkFailure('offline')),
    );
    final _FakeHazardRepository hazardRepo = _FakeHazardRepository(
      const HazardsSuccess(<Hazard>[]),
    );

    await tester.pumpWidget(
      _buildTestApp(
        locale: const Locale('en'),
        apiKey: 'test-key',
        routeRepository: routeRepo,
        hazardRepository: hazardRepo,
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(RouteSummaryScreen.destinationFieldKey),
      'Kadıköy',
    );
    await tester.tap(find.byKey(RouteSummaryScreen.searchButtonKey));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kadıköy, İstanbul'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Could not reach route service. Check your internet connection.',
      ),
      findsOneWidget,
    );
  });
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/core/supabase/backend_status.dart';
import 'package:yolgoz/core/supabase/supabase_providers.dart';
import 'package:yolgoz/features/hazards/domain/geo_bounds.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_repository.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/hazards/domain/hazard_verdict.dart';
import 'package:yolgoz/features/hazards/presentation/hazard_detail_sheet.dart';
import 'package:yolgoz/features/hazards/presentation/hazards_providers.dart';
import 'package:yolgoz/features/hazards/presentation/offline_status_chip.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/domain/location_repository.dart';
import 'package:yolgoz/features/map/presentation/map_providers.dart';
import 'package:yolgoz/features/map/presentation/map_screen.dart';
import 'package:yolgoz/features/map/presentation/map_view_builder.dart';

class _GrantedLocationRepository implements LocationRepository {
  @override
  Future<LocationPermissionStatus> checkPermission() async =>
      LocationPermissionStatus.granted;

  @override
  Future<LocationPermissionStatus> requestPermission() async =>
      LocationPermissionStatus.granted;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationFixResult> getCurrentPosition() async {
    return const LocationFixSuccess(
      LatLngPoint(latitude: 41.0082, longitude: 28.9784),
    );
  }

  @override
  Future<bool> openAppSettings() async => true;
}

class _FakeHazardRepository implements HazardRepository {
  int callCount = 0;
  LatLngPoint? lastCenter;
  double? lastRadiusM;
  HazardsResult result = const HazardsSuccess(<Hazard>[]);

  @override
  Future<HazardsResult> nearby(LatLngPoint center, double radiusM) async {
    callCount += 1;
    lastCenter = center;
    lastRadiusM = radiusM;
    return result;
  }

  @override
  Future<HazardVoteResult> vote(String hazardId, HazardVerdict verdict) async {
    return const HazardVoteSuccess(HazardStatus.active);
  }
}

class _FakeHazardMapViewportController implements MapViewportController {
  List<Hazard> renderedHazards = const <Hazard>[];

  @override
  Future<void> animateTo(LatLngPoint target, {required double zoom}) async {}

  @override
  Future<void> setHazards(List<Hazard> hazards) async {
    renderedHazards = List<Hazard>.unmodifiable(hazards);
  }
}

class _FakeInteractiveMapWidget extends StatefulWidget {
  const _FakeInteractiveMapWidget({
    required this.config,
    required this.onAttached,
  });

  final MapViewConfig config;
  final void Function(
    _FakeHazardMapViewportController controller,
    MapViewConfig latestConfig,
  )
  onAttached;

  @override
  State<_FakeInteractiveMapWidget> createState() =>
      _FakeInteractiveMapWidgetState();
}

class _FakeInteractiveMapWidgetState extends State<_FakeInteractiveMapWidget> {
  final _FakeHazardMapViewportController _controller =
      _FakeHazardMapViewportController();

  @override
  void initState() {
    super.initState();
    widget.onAttached(_controller, widget.config);
    widget.config.onMapCreated(_controller);
  }

  @override
  void didUpdateWidget(_FakeInteractiveMapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    widget.onAttached(_controller, widget.config);
  }

  @override
  Widget build(BuildContext context) {
    return Container(key: const Key('fake_hazard_map_view'));
  }
}

Widget _buildHarness({
  required BackendStatus backendStatus,
  required _FakeHazardRepository hazardRepository,
  required void Function(
    _FakeHazardMapViewportController controller,
    MapViewConfig latestConfig,
  )
  onAttached,
  Locale locale = const Locale('tr'),
}) {
  return ProviderScope(
    overrides: [
      backendStatusProvider.overrideWithValue(backendStatus),
      hazardRepositoryProvider.overrideWithValue(hazardRepository),
      locationRepositoryProvider.overrideWithValue(
        _GrantedLocationRepository(),
      ),
      mapViewBuilderProvider.overrideWithValue((MapViewConfig config) {
        return _FakeInteractiveMapWidget(
          config: config,
          onAttached: onAttached,
        );
      }),
    ],
    child: MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const MapScreen(),
    ),
  );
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
  const Hazard activePothole = Hazard(
    id: 'h-pothole',
    type: HazardType.pothole,
    position: istanbul,
    confidence: 0.8,
    status: HazardStatus.active,
  );
  const Hazard fixedBump = Hazard(
    id: 'h-bump',
    type: HazardType.bump,
    position: LatLngPoint(latitude: 41.0091, longitude: 28.9795),
    confidence: 0.4,
    status: HazardStatus.possiblyFixed,
  );

  testWidgets(
    'shows localized offline chip and skips fetches without dialogs when backend is unavailable',
    (WidgetTester tester) async {
      final _FakeHazardRepository hazardRepo = _FakeHazardRepository();
      MapViewConfig? latestConfig;

      await tester.pumpWidget(
        _buildHarness(
          backendStatus: BackendStatus.unavailable,
          hazardRepository: hazardRepo,
          onAttached: (_, MapViewConfig config) => latestConfig = config,
          locale: const Locale('tr'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(OfflineStatusChip), findsOneWidget);
      expect(find.text('Çevrimdışı'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);

      latestConfig?.onCameraIdle?.call(
        const MapViewportSnapshot(
          center: istanbul,
          zoom: 15.0,
          bounds: istanbulBounds,
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(hazardRepo.callCount, 0);
      expect(find.byType(AlertDialog), findsNothing);
    },
  );

  testWidgets(
    'debounces 500 ms after camera idle, renders markers, and opens detail sheet on marker tap',
    (WidgetTester tester) async {
      final _FakeHazardRepository hazardRepo = _FakeHazardRepository()
        ..result = const HazardsSuccess(<Hazard>[activePothole, fixedBump]);
      _FakeHazardMapViewportController? viewport;
      MapViewConfig? latestConfig;

      await tester.pumpWidget(
        _buildHarness(
          backendStatus: BackendStatus.available,
          hazardRepository: hazardRepo,
          onAttached:
              (
                _FakeHazardMapViewportController controller,
                MapViewConfig config,
              ) {
                viewport = controller;
                latestConfig = config;
              },
          locale: const Locale('tr'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(OfflineStatusChip), findsNothing);

      // Zoom 10 is below 11 -> skipped.
      latestConfig?.onCameraIdle?.call(
        const MapViewportSnapshot(
          center: istanbul,
          zoom: 10.0,
          bounds: istanbulBounds,
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(hazardRepo.callCount, 0);

      // Zoom 15 -> waits full 500 ms debounce.
      latestConfig?.onCameraIdle?.call(
        const MapViewportSnapshot(
          center: istanbul,
          zoom: 15.0,
          bounds: istanbulBounds,
        ),
      );
      await tester.pump(const Duration(milliseconds: 499));
      expect(hazardRepo.callCount, 0);

      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();

      expect(hazardRepo.callCount, 1);
      expect(viewport?.renderedHazards, <Hazard>[activePothole, fixedBump]);

      // Tap active pothole marker -> localized Turkish bottom sheet.
      latestConfig?.onHazardTapped?.call(activePothole);
      await tester.pumpAndSettle();

      expect(find.byType(HazardDetailSheet), findsOneWidget);
      expect(find.text('Çukur'), findsOneWidget);
      expect(find.text('Onaylı (Aktif)'), findsOneWidget);
      expect(find.text('Güven: %80'), findsOneWidget);
      expect(find.textContaining('41.0082'), findsNothing);
      expect(find.textContaining('28.9784'), findsNothing);

      await tester.tap(find.text('Kapat'));
      await tester.pumpAndSettle();
      expect(find.byType(HazardDetailSheet), findsNothing);

      // Tap possiblyFixed bump marker.
      latestConfig?.onHazardTapped?.call(fixedBump);
      await tester.pumpAndSettle();

      expect(find.text('Tümsek'), findsOneWidget);
      expect(find.text('Onarılmış olabilir'), findsOneWidget);
      expect(find.text('Güven: %40'), findsOneWidget);
      expect(
        find.text('Bu tehlike uzun süredir yeniden doğrulanmadı.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'renders English offline chip and hazard sheet labels and stays dialog-free on RPC failure',
    (WidgetTester tester) async {
      final _FakeHazardRepository hazardRepo = _FakeHazardRepository()
        ..result = const HazardsFailure(NetworkFailure('Backend error'));
      MapViewConfig? latestConfig;

      await tester.pumpWidget(
        _buildHarness(
          backendStatus: BackendStatus.available,
          hazardRepository: hazardRepo,
          onAttached: (_, MapViewConfig config) => latestConfig = config,
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();

      latestConfig?.onCameraIdle?.call(
        const MapViewportSnapshot(
          center: istanbul,
          zoom: 14.0,
          bounds: istanbulBounds,
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(hazardRepo.callCount, 1);
      expect(find.byType(AlertDialog), findsNothing);

      latestConfig?.onHazardTapped?.call(fixedBump);
      await tester.pumpAndSettle();

      expect(find.text('Speed Bump'), findsOneWidget);
      expect(find.text('Possibly fixed'), findsOneWidget);
      expect(find.text('Confidence: 40%'), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);
    },
  );
}

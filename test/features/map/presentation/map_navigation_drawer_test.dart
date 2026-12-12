import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/app/locale_provider.dart';
import 'package:yolgoz/app/router/app_router.dart';
import 'package:yolgoz/app/theme/theme_mode_provider.dart';
import 'package:yolgoz/core/supabase/backend_status.dart';
import 'package:yolgoz/core/supabase/supabase_providers.dart';
import 'package:yolgoz/features/detection/data/detection_providers.dart';
import 'package:yolgoz/features/detection/domain/detected_hazard_event.dart';
import 'package:yolgoz/features/detection/domain/detection_repository.dart';
import 'package:yolgoz/features/detection/domain/detection_status.dart';
import 'package:yolgoz/features/detection/presentation/detection_rationale_sheet.dart';
import 'package:yolgoz/features/detection/presentation/detection_ui_providers.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/hazards/presentation/road_quality_summary_sheet.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/domain/location_repository.dart';
import 'package:yolgoz/features/map/presentation/map_navigation_drawer.dart';
import 'package:yolgoz/features/map/presentation/map_providers.dart';
import 'package:yolgoz/features/map/presentation/map_screen.dart';
import 'package:yolgoz/features/map/presentation/map_view_builder.dart';
import 'package:yolgoz/features/report/data/report_providers.dart';
import 'package:yolgoz/features/report/data/report_sync_service.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_repository.dart';
import 'package:yolgoz/features/report/domain/report_result.dart';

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
        LatLngPoint(latitude: 41.0082, longitude: 28.9784),
      );

  @override
  Future<bool> openAppSettings() async => true;
}

class _FakeDetectionRepository implements DetectionRepository {
  final StreamController<DetectionStatus> _statusController =
      StreamController<DetectionStatus>.broadcast();
  final StreamController<DetectedHazardEvent> _eventsController =
      StreamController<DetectedHazardEvent>.broadcast();

  DetectionStatus _status = DetectionStatus.stopped;

  @override
  DetectionStatus get currentStatus => _status;

  @override
  Stream<DetectionStatus> get statusStream => _statusController.stream;

  @override
  Stream<DetectedHazardEvent> get detectedEventsStream =>
      _eventsController.stream;

  void emitDetected(DetectedHazardEvent event) {
    _eventsController.add(event);
  }

  @override
  Future<void> start() async {
    _status = DetectionStatus.running;
    _statusController.add(_status);
  }

  @override
  Future<void> stop() async {
    _status = DetectionStatus.stopped;
    _statusController.add(_status);
  }

  Future<void> dispose() async {
    await _eventsController.close();
    await _statusController.close();
  }
}

class _FakeReportRepository implements ReportRepository {
  int syncCalls = 0;

  @override
  Future<ReportResult<Report>> enqueue(Report report) async =>
      ReportSuccess<Report>(report);

  @override
  Future<ReportResult<bool>> remove(String localId) async =>
      const ReportSuccess<bool>(true);

  @override
  Future<ReportResult<int>> pendingCount() async => const ReportSuccess<int>(2);

  @override
  Future<ReportResult<ReportSyncSummary>> syncPending() async {
    syncCalls += 1;
    return const ReportSuccess<ReportSyncSummary>(
      ReportSyncSummary(uploadedCount: 1, remainingCount: 1),
    );
  }
}

class _NoopViewportController implements MapViewportController {
  @override
  Future<void> animateTo(LatLngPoint target, {required double zoom}) async {}

  @override
  Future<void> setHazards(List<Hazard> hazards) async {}
}

Widget _fakeMapBuilder(MapViewConfig config) {
  config.onMapCreated(_NoopViewportController());
  return const SizedBox.expand(key: Key('drawer_test_map'));
}

class _DrawerTestApp extends ConsumerWidget {
  const _DrawerTestApp({required this.router});

  final GoRouter router;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Locale locale = ref.watch(localeProvider);
    return MaterialApp.router(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets(
    'opens drawer from AppBar menu icon, displays live detection & queue status, syncs, switches language, and navigates to settings',
    (WidgetTester tester) async {
      final _FakeDetectionRepository detectionRepo = _FakeDetectionRepository();
      final _FakeReportRepository reportRepo = _FakeReportRepository();
      final ReportSyncService syncService = ReportSyncService(reportRepo);
      addTearDown(() async {
        await detectionRepo.dispose();
        await syncService.dispose();
      });

      final GoRouter router = GoRouter(
        initialLocation: AppRoutes.home,
        routes: <RouteBase>[
          GoRoute(
            path: AppRoutes.home,
            builder: (BuildContext context, GoRouterState state) =>
                const MapScreen(),
          ),
          GoRoute(
            path: AppRoutes.settings,
            builder: (BuildContext context, GoRouterState state) =>
                const Scaffold(body: Text('Settings Destination')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            backendStatusProvider.overrideWithValue(BackendStatus.unavailable),
            locationRepositoryProvider.overrideWithValue(
              _FakeLocationRepository(),
            ),
            mapViewBuilderProvider.overrideWithValue(_fakeMapBuilder),
            detectionPlatformSupportedProvider.overrideWithValue(true),
            detectionRepositoryProvider.overrideWithValue(detectionRepo),
            reportRepositoryProvider.overrideWithValue(reportRepo),
            reportSyncServiceProvider.overrideWithValue(syncService),
            reportSyncStateProvider.overrideWith(
              (Ref ref) => Stream<ReportSyncState>.value(
                const ReportSyncState(pendingCount: 2, uploadedCount: 5),
              ),
            ),
          ],
          child: _DrawerTestApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      // Use a taller test viewport so all drawer items are laid out without
      // narrowing the horizontal width used by the default Ahem test font.
      tester.view.physicalSize = const Size(800, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Open drawer via standard AppBar hamburger menu button.
      final Finder menuButton = find.byIcon(Icons.menu);
      expect(menuButton, findsOneWidget);
      await tester.tap(menuButton);
      await tester.pumpAndSettle();

      expect(find.byType(MapNavigationDrawer), findsOneWidget);
      expect(find.text('Çukur ve Tümsek Haritası'), findsOneWidget);
      expect(find.text('Sürüş'), findsOneWidget);
      expect(find.text('Harita'), findsOneWidget);
      expect(find.text('Rota Çukur Özeti'), findsOneWidget);
      expect(find.text('Otomatik Algılama'), findsOneWidget);
      expect(find.text('Kapalı · Bu oturumda: 0'), findsOneWidget);
      expect(find.text('Veri'), findsOneWidget);
      expect(find.text('Bildirim Kuyruğu'), findsOneWidget);
      expect(find.text('Bekleyen: 2 · Gönderilen: 5'), findsOneWidget);
      expect(find.text('Şimdi senkronize et'), findsOneWidget);
      expect(find.text('Bölge Yol Kalitesi'), findsOneWidget);
      expect(find.text('Uygulama'), findsOneWidget);
      expect(find.text('Ayarlar ve Gizlilik (KVKK)'), findsOneWidget);
      expect(find.text('Tema'), findsOneWidget);
      expect(find.text('Sistem'), findsOneWidget);
      expect(find.text('Dil (TR / EN)'), findsOneWidget);

      // Cycle theme mode inside drawer: system -> light -> dark -> system.
      await tester.tap(find.byKey(MapNavigationDrawer.themeItemKey));
      await tester.pumpAndSettle();
      expect(find.text('Açık'), findsOneWidget);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(themeModePreferenceKey), 'light');

      await tester.tap(find.byKey(MapNavigationDrawer.themeItemKey));
      await tester.pumpAndSettle();
      expect(find.text('Koyu'), findsOneWidget);
      expect(prefs.getString(themeModePreferenceKey), 'dark');

      await tester.tap(find.byKey(MapNavigationDrawer.themeItemKey));
      await tester.pumpAndSettle();
      expect(find.text('Sistem'), findsOneWidget);
      expect(prefs.getString(themeModePreferenceKey), 'system');

      // Tap "Sync now" triggers ReportSyncService.syncNow().
      await tester.tap(find.byKey(MapNavigationDrawer.syncNowButtonKey));
      await tester.pumpAndSettle();
      expect(reportRepo.syncCalls, 1);

      // Tap Auto-Detection item opens rationale sheet and enables detection.
      await tester.tap(find.byKey(MapNavigationDrawer.detectionItemKey));
      await tester.pumpAndSettle();
      expect(find.byType(DetectionRationaleSheet), findsOneWidget);
      await tester.tap(find.byKey(DetectionRationaleSheet.enableButtonKey));
      await tester.pumpAndSettle();
      expect(find.text('Aktif · Bu oturumda: 0'), findsOneWidget);

      // Emit a detected hazard and confirm session count updates live in drawer.
      detectionRepo.emitDetected(
        DetectedHazardEvent(
          type: HazardType.pothole,
          magnitude: 8.0,
          speedKmh: 40.0,
          latitude: 41.01,
          longitude: 28.98,
          accuracyM: 6.0,
          timestamp: DateTime.utc(2026, 12, 12, 12, 5),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Aktif · Bu oturumda: 1'), findsOneWidget);

      // Let the 3s auto-detected banner timer finish cleanly.
      await tester.pump(const Duration(seconds: 3));

      // Toggle language inside drawer -> switches to English.
      await tester.ensureVisible(
        find.byKey(MapNavigationDrawer.languageItemKey),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MapNavigationDrawer.languageItemKey));
      await tester.pumpAndSettle();
      expect(find.text('Pothole & Speed Bump Map'), findsOneWidget);
      expect(find.text('Driving'), findsOneWidget);
      expect(find.text('Data'), findsOneWidget);
      expect(find.text('App'), findsOneWidget);
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('System'), findsOneWidget);
      expect(find.text('Active · This session: 1'), findsOneWidget);
      expect(find.text('Pending: 2 · Uploaded: 5'), findsOneWidget);
      expect(find.text('Sync now'), findsOneWidget);
      expect(find.text('Area Road Quality'), findsOneWidget);
      expect(find.text('Settings & Privacy (KVKK)'), findsOneWidget);

      // Tap Area Road Quality closes the drawer and opens RoadQualitySummarySheet.
      await tester.ensureVisible(
        find.byKey(MapNavigationDrawer.roadQualityItemKey),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MapNavigationDrawer.roadQualityItemKey));
      await tester.pumpAndSettle();
      expect(find.byType(MapNavigationDrawer), findsNothing);
      expect(find.byType(RoadQualitySummarySheet), findsOneWidget);
      expect(find.byKey(RoadQualitySummarySheet.scoreBadgeKey), findsOneWidget);
      expect(find.text('Good'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(RoadQualitySummarySheet), findsNothing);

      // Re-open drawer and tap Map closes the drawer.
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MapNavigationDrawer.mapItemKey));
      await tester.pumpAndSettle();
      expect(find.byType(MapNavigationDrawer), findsNothing);

      // Re-open drawer and navigate to Settings & KVKK.
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(MapNavigationDrawer.settingsItemKey),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MapNavigationDrawer.settingsItemKey));
      await tester.pumpAndSettle();

      expect(find.text('Settings Destination'), findsOneWidget);
    },
  );
}

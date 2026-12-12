import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/domain/location_repository.dart';
import 'package:yolgoz/features/map/presentation/location_rationale_sheet.dart';
import 'package:yolgoz/features/map/presentation/map_providers.dart';
import 'package:yolgoz/features/map/presentation/map_screen.dart';
import 'package:yolgoz/features/map/presentation/map_view_builder.dart';
import 'package:yolgoz/features/report/data/report_providers.dart';
import 'package:yolgoz/features/report/domain/enqueue_report.dart';
import 'package:yolgoz/features/report/domain/report.dart';
import 'package:yolgoz/features/report/domain/report_repository.dart';
import 'package:yolgoz/features/report/domain/report_result.dart';
import 'package:yolgoz/features/report/domain/report_source.dart';
import 'package:yolgoz/features/report/presentation/driver_safety_warning_dialog.dart';
import 'package:yolgoz/features/report/presentation/manual_report_bar.dart';
import 'package:yolgoz/features/report/presentation/manual_report_providers.dart';
import 'package:yolgoz/features/report/presentation/safety_warning_store.dart';

class _FakeLocationRepository implements LocationRepository {
  _FakeLocationRepository({
    this.permission = LocationPermissionStatus.granted,
    this.fixResult = const LocationFixSuccess(
      LatLngPoint(latitude: 41.0082, longitude: 28.9784),
    ),
  });

  LocationPermissionStatus permission;
  LocationFixResult fixResult;
  int getCurrentPositionCalls = 0;

  @override
  Future<LocationPermissionStatus> checkPermission() async => permission;

  @override
  Future<LocationPermissionStatus> requestPermission() async => permission;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationFixResult> getCurrentPosition() async {
    getCurrentPositionCalls += 1;
    return fixResult;
  }

  @override
  Future<bool> openAppSettings() async => true;
}

class _FakeReportRepository implements ReportRepository {
  final List<Report> queued = <Report>[];
  final List<String> removedIds = <String>[];

  @override
  Future<ReportResult<Report>> enqueue(Report report) async {
    queued.add(report);
    return ReportSuccess<Report>(report);
  }

  @override
  Future<ReportResult<bool>> remove(String localId) async {
    final int before = queued.length;
    queued.removeWhere((Report r) => r.localId == localId);
    final bool removed = queued.length < before;
    if (removed) {
      removedIds.add(localId);
    }
    return ReportSuccess<bool>(removed);
  }

  @override
  Future<ReportResult<int>> pendingCount() async {
    return ReportSuccess<int>(queued.length);
  }

  @override
  Future<ReportResult<ReportSyncSummary>> syncPending() async {
    return const ReportSuccess<ReportSyncSummary>(
      ReportSyncSummary(uploadedCount: 0, remainingCount: 0),
    );
  }
}

class _InMemorySafetyWarningStore implements SafetyWarningStore {
  _InMemorySafetyWarningStore({this.seen = false});

  bool seen;
  int markCalls = 0;

  @override
  Future<bool> hasSeenWarning() async => seen;

  @override
  Future<void> markWarningSeen() async {
    seen = true;
    markCalls += 1;
  }
}

class _NoopViewportController implements MapViewportController {
  List<Hazard> latestHazards = const <Hazard>[];

  @override
  Future<void> animateTo(LatLngPoint target, {required double zoom}) async {}

  @override
  Future<void> setHazards(List<Hazard> hazards) async {
    latestHazards = List<Hazard>.unmodifiable(hazards);
  }
}

Widget _fakeMapBuilder(
  MapViewConfig config, {
  _NoopViewportController? controller,
}) {
  config.onMapCreated(controller ?? _NoopViewportController());
  return const SizedBox.expand(key: Key('manual_report_test_map'));
}

Widget _buildMapHarness({
  required _FakeLocationRepository locationRepo,
  required _FakeReportRepository reportRepo,
  SafetyWarningStore? warningStore,
  DateTime Function()? clock,
  Locale locale = const Locale('tr'),
  _NoopViewportController? viewportController,
}) {
  final DateTime Function() effectiveClock =
      clock ?? () => DateTime.utc(2026, 6, 1, 12);
  int idCounter = 0;

  return ProviderScope(
    overrides: [
      locationRepositoryProvider.overrideWithValue(locationRepo),
      mapViewBuilderProvider.overrideWithValue(
        (MapViewConfig config) =>
            _fakeMapBuilder(config, controller: viewportController),
      ),
      reportRepositoryProvider.overrideWithValue(reportRepo),
      enqueueReportProvider.overrideWithValue(
        EnqueueReport(
          reportRepo,
          generateLocalId: () {
            idCounter += 1;
            return 'report-$idCounter';
          },
          now: effectiveClock,
        ),
      ),
      if (warningStore != null)
        safetyWarningStoreProvider.overrideWithValue(warningStore),
      manualReportClockProvider.overrideWithValue(effectiveClock),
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
  testWidgets(
    'renders rounded driving dock with two >= 64 dp buttons, road-sign icons, and localized labels',
    (WidgetTester tester) async {
      final _FakeLocationRepository locationRepo = _FakeLocationRepository();
      final _FakeReportRepository reportRepo = _FakeReportRepository();

      await tester.pumpWidget(
        _buildMapHarness(
          locationRepo: locationRepo,
          reportRepo: reportRepo,
          warningStore: _InMemorySafetyWarningStore(seen: true),
          locale: const Locale('tr'),
        ),
      );
      await tester.pumpAndSettle();

      final Finder dockFinder = find.byKey(ManualReportBar.dockKey);
      final Finder potholeFinder = find.byKey(ManualReportBar.potholeButtonKey);
      final Finder bumpFinder = find.byKey(ManualReportBar.bumpButtonKey);

      expect(dockFinder, findsOneWidget);
      final Material dockMaterial = tester.widget<Material>(dockFinder);
      expect(dockMaterial.elevation, greaterThan(0));
      expect(dockMaterial.shape, isA<RoundedRectangleBorder>());

      expect(potholeFinder, findsOneWidget);
      expect(bumpFinder, findsOneWidget);
      expect(find.text('Çukur Bildir'), findsOneWidget);
      expect(find.text('Tümsek Bildir'), findsOneWidget);
      expect(find.byKey(ManualReportBar.locationHintKey), findsNothing);

      final Image potholeImage = tester.widget<Image>(
        find.descendant(of: potholeFinder, matching: find.byType(Image)),
      );
      expect(
        potholeImage.image,
        const AssetImage('assets/icons/hazard_pothole.png'),
      );
      expect(potholeImage.width, 32);
      expect(potholeImage.height, 32);

      final Image bumpImage = tester.widget<Image>(
        find.descendant(of: bumpFinder, matching: find.byType(Image)),
      );
      expect(bumpImage.image, const AssetImage('assets/icons/hazard_bump.png'));
      expect(bumpImage.width, 32);
      expect(bumpImage.height, 32);

      expect(tester.getSize(potholeFinder).height, greaterThanOrEqualTo(64.0));
      expect(tester.getSize(bumpFinder).height, greaterThanOrEqualTo(64.0));

      // Verify English localization as well.
      await tester.pumpWidget(
        _buildMapHarness(
          locationRepo: locationRepo,
          reportRepo: reportRepo,
          warningStore: _InMemorySafetyWarningStore(seen: true),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Report Pothole'), findsOneWidget);
      expect(find.text('Report Bump'), findsOneWidget);
    },
  );

  testWidgets(
    'shows one-time safety warning on first tap and persists acknowledgment in SharedPreferences',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final _FakeLocationRepository locationRepo = _FakeLocationRepository();
      final _FakeReportRepository reportRepo = _FakeReportRepository();
      DateTime now = DateTime.utc(2026, 6, 1, 12);

      await tester.pumpWidget(
        _buildMapHarness(
          locationRepo: locationRepo,
          reportRepo: reportRepo,
          clock: () => now,
        ),
      );
      await tester.pumpAndSettle();

      // First tap opens safety warning dialog and does not enqueue yet.
      await tester.tap(find.byKey(ManualReportBar.potholeButtonKey));
      await tester.pumpAndSettle();

      expect(find.byType(DriverSafetyWarningDialog), findsOneWidget);
      expect(find.text('Sürüş Güvenliği Uyarısı'), findsOneWidget);
      expect(find.text('Anladım'), findsOneWidget);
      expect(reportRepo.queued, isEmpty);

      // Dismissing outside the dialog should NOT mark warning seen or enqueue.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.byType(DriverSafetyWarningDialog), findsNothing);
      expect(reportRepo.queued, isEmpty);

      // Second tap still shows dialog until "Anladım" is pressed.
      await tester.tap(find.byKey(ManualReportBar.potholeButtonKey));
      await tester.pumpAndSettle();
      expect(find.byType(DriverSafetyWarningDialog), findsOneWidget);

      await tester.tap(find.text('Anladım'));
      await tester.pumpAndSettle();

      expect(find.byType(DriverSafetyWarningDialog), findsNothing);
      expect(reportRepo.queued, hasLength(1));
      expect(reportRepo.queued.single.type, HazardType.pothole);

      // Verify flag is persisted in SharedPreferences.
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getBool(SharedPreferencesSafetyWarningStore.defaultPreferenceKey),
        isTrue,
      );

      // Next tap (even on the other button) never shows the dialog again.
      await tester.tap(find.byKey(ManualReportBar.bumpButtonKey));
      await tester.pumpAndSettle();

      expect(find.byType(DriverSafetyWarningDialog), findsNothing);
      expect(reportRepo.queued, hasLength(2));
      expect(reportRepo.queued.last.type, HazardType.bump);
    },
  );

  testWidgets(
    'reads one-shot position, enqueues manual report, and removes it on 5s Undo snackbar',
    (WidgetTester tester) async {
      final _FakeLocationRepository locationRepo = _FakeLocationRepository(
        fixResult: const LocationFixSuccess(
          LatLngPoint(latitude: 39.9334, longitude: 32.8597),
        ),
      );
      final _FakeReportRepository reportRepo = _FakeReportRepository();
      final _NoopViewportController viewport = _NoopViewportController();

      await tester.pumpWidget(
        _buildMapHarness(
          locationRepo: locationRepo,
          reportRepo: reportRepo,
          warningStore: _InMemorySafetyWarningStore(seen: true),
          viewportController: viewport,
        ),
      );
      await tester.pumpAndSettle();

      // Startup centered once.
      final int callsBeforeTap = locationRepo.getCurrentPositionCalls;

      await tester.tap(find.byKey(ManualReportBar.potholeButtonKey));
      await tester.pumpAndSettle();

      expect(locationRepo.getCurrentPositionCalls, callsBeforeTap + 1);
      expect(reportRepo.queued, hasLength(1));
      final Report saved = reportRepo.queued.single;
      expect(saved.type, HazardType.pothole);
      expect(saved.source, ReportSource.manual);
      expect(saved.latitude, 39.9334);
      expect(saved.longitude, 32.8597);

      // Optimistic passive (unconfirmed) marker immediately appears on the map.
      expect(viewport.latestHazards, hasLength(1));
      expect(viewport.latestHazards.single.id, 'local_${saved.localId}');
      expect(viewport.latestHazards.single.type, HazardType.pothole);
      expect(viewport.latestHazards.single.status, HazardStatus.unconfirmed);

      // Verify 5-second SnackBar with "Geri al" action.
      final Finder snackBarFinder = find.byType(SnackBar);
      expect(snackBarFinder, findsOneWidget);
      final SnackBar snackBar = tester.widget<SnackBar>(snackBarFinder);
      expect(snackBar.duration, const Duration(seconds: 5));
      expect(find.text('Çukur bildirildi'), findsOneWidget);
      expect(find.text('Geri al'), findsOneWidget);

      // Tapping Undo removes both the queued report and the optimistic map marker.
      await tester.tap(find.text('Geri al'));
      await tester.pumpAndSettle();

      expect(reportRepo.queued, isEmpty);
      expect(reportRepo.removedIds, <String>[saved.localId]);
      expect(viewport.latestHazards, isEmpty);
    },
  );

  testWidgets(
    'shows disabled buttons with hint when location is denied and opens rationale sheet on tap',
    (WidgetTester tester) async {
      final _FakeLocationRepository locationRepo = _FakeLocationRepository(
        permission: LocationPermissionStatus.denied,
      );
      final _FakeReportRepository reportRepo = _FakeReportRepository();

      await tester.pumpWidget(
        _buildMapHarness(
          locationRepo: locationRepo,
          reportRepo: reportRepo,
          warningStore: _InMemorySafetyWarningStore(seen: false),
        ),
      );
      await tester.pumpAndSettle();

      // Dismiss the initial startup rationale sheet first.
      expect(find.byType(LocationRationaleSheet), findsOneWidget);
      await tester.tap(find.text('Şimdi Değil'));
      await tester.pumpAndSettle();
      expect(find.byType(LocationRationaleSheet), findsNothing);

      // Disabled hint is shown.
      expect(find.byKey(ManualReportBar.locationHintKey), findsOneWidget);
      expect(
        find.text('Bildirim için konum gerekli. İzin vermek için dokunun.'),
        findsOneWidget,
      );

      // Tapping disabled Pothole button opens T-005 permission rationale, not safety dialog.
      await tester.tap(find.byKey(ManualReportBar.potholeButtonKey));
      await tester.pumpAndSettle();

      expect(find.byType(LocationRationaleSheet), findsOneWidget);
      expect(find.byType(DriverSafetyWarningDialog), findsNothing);
      expect(reportRepo.queued, isEmpty);

      // Dismiss and verify Bump button also opens rationale.
      await tester.tap(find.text('Şimdi Değil'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ManualReportBar.bumpButtonKey));
      await tester.pumpAndSettle();
      expect(find.byType(LocationRationaleSheet), findsOneWidget);
      expect(reportRepo.queued, isEmpty);
    },
  );

  testWidgets(
    'shows disabled state with hint when permission is granted but location fix failed',
    (WidgetTester tester) async {
      final _FakeLocationRepository locationRepo = _FakeLocationRepository(
        permission: LocationPermissionStatus.granted,
        fixResult: const LocationFixFailure(
          reason: LocationFailureReason.serviceDisabled,
          failure: UnexpectedFailure('GPS off'),
        ),
      );
      final _FakeReportRepository reportRepo = _FakeReportRepository();

      await tester.pumpWidget(
        _buildMapHarness(
          locationRepo: locationRepo,
          reportRepo: reportRepo,
          warningStore: _InMemorySafetyWarningStore(seen: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(ManualReportBar.locationHintKey), findsOneWidget);
      // Dismiss the initial startup GPS-error SnackBar before tapping the button.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(ManualReportBar.potholeButtonKey));
      await tester.pumpAndSettle();
      expect(reportRepo.queued, isEmpty);
    },
  );

  testWidgets(
    'throttles same hazard type for 10 seconds while allowing the other type and re-enabling after 10s',
    (WidgetTester tester) async {
      final _FakeLocationRepository locationRepo = _FakeLocationRepository();
      final _FakeReportRepository reportRepo = _FakeReportRepository();
      DateTime now = DateTime.utc(2026, 6, 1, 12);

      await tester.pumpWidget(
        _buildMapHarness(
          locationRepo: locationRepo,
          reportRepo: reportRepo,
          warningStore: _InMemorySafetyWarningStore(seen: true),
          clock: () => now,
        ),
      );
      await tester.pumpAndSettle();

      // First Pothole report at t = 0s succeeds.
      await tester.tap(find.byKey(ManualReportBar.potholeButtonKey));
      await tester.pumpAndSettle();
      expect(reportRepo.queued, hasLength(1));

      final int positionCallsAfterFirst = locationRepo.getCurrentPositionCalls;

      // Second Pothole report at t = 5s is throttled without querying GPS.
      now = now.add(const Duration(seconds: 5));
      await tester.tap(find.byKey(ManualReportBar.potholeButtonKey));
      await tester.pumpAndSettle();

      expect(reportRepo.queued, hasLength(1));
      expect(locationRepo.getCurrentPositionCalls, positionCallsAfterFirst);
      expect(
        find.text('Aynı tehlike 10 saniye içinde tekrar bildirilemez.'),
        findsOneWidget,
      );

      // Different type (Bump) at t = 5s is NOT throttled.
      await tester.tap(find.byKey(ManualReportBar.bumpButtonKey));
      await tester.pumpAndSettle();
      expect(reportRepo.queued, hasLength(2));
      expect(reportRepo.queued.last.type, HazardType.bump);

      // At t = 10s, Pothole throttle has expired and succeeds again.
      now = now.add(const Duration(seconds: 5));
      await tester.tap(find.byKey(ManualReportBar.potholeButtonKey));
      await tester.pumpAndSettle();
      expect(reportRepo.queued, hasLength(3));
      expect(reportRepo.queued.last.type, HazardType.pothole);
    },
  );
}

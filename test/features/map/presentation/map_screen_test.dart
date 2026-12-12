import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/app/theme/app_theme.dart';
import 'package:yolgoz/app/theme/theme_mode_provider.dart';
import 'package:yolgoz/core/errors/failure.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/domain/location_repository.dart';
import 'package:yolgoz/features/map/domain/map_constants.dart';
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
import 'package:yolgoz/features/report/presentation/manual_report_providers.dart';
import 'package:yolgoz/features/report/presentation/map_pin_report_sheet.dart';
import 'package:yolgoz/features/report/presentation/safety_warning_store.dart';

class _FakeLocationRepository implements LocationRepository {
  _FakeLocationRepository({
    this.initialPermission = LocationPermissionStatus.denied,
    this.requestResult = LocationPermissionStatus.granted,
    this.fixResult = const LocationFixSuccess(
      LatLngPoint(latitude: 41.0082, longitude: 28.9784),
    ),
  }) : currentPermission = initialPermission;

  final LocationPermissionStatus initialPermission;
  LocationPermissionStatus currentPermission;
  LocationPermissionStatus requestResult;
  LocationFixResult fixResult;

  int checkPermissionCalls = 0;
  int requestPermissionCalls = 0;
  int getCurrentPositionCalls = 0;
  int openAppSettingsCalls = 0;

  @override
  Future<LocationPermissionStatus> checkPermission() async {
    checkPermissionCalls += 1;
    return currentPermission;
  }

  @override
  Future<LocationPermissionStatus> requestPermission() async {
    requestPermissionCalls += 1;
    currentPermission = requestResult;
    return currentPermission;
  }

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationFixResult> getCurrentPosition() async {
    getCurrentPositionCalls += 1;
    return fixResult;
  }

  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCalls += 1;
    return true;
  }
}

class _CameraCall {
  const _CameraCall(this.target, this.zoom);

  final LatLngPoint target;
  final double zoom;
}

class _FakeMapViewportController implements MapViewportController {
  final List<_CameraCall> calls = <_CameraCall>[];
  List<Hazard> latestHazards = const <Hazard>[];

  @override
  Future<void> animateTo(LatLngPoint target, {required double zoom}) async {
    calls.add(_CameraCall(target, zoom));
  }

  @override
  Future<void> setHazards(List<Hazard> hazards) async {
    latestHazards = List<Hazard>.unmodifiable(hazards);
  }
}

class _FakeMapWidget extends StatefulWidget {
  const _FakeMapWidget({required this.config, required this.onAttach});

  final MapViewConfig config;
  final void Function(_FakeMapViewportController controller) onAttach;

  @override
  State<_FakeMapWidget> createState() => _FakeMapWidgetState();
}

class _FakeMapWidgetState extends State<_FakeMapWidget> {
  final _FakeMapViewportController _controller = _FakeMapViewportController();

  @override
  void initState() {
    super.initState();
    widget.onAttach(_controller);
    widget.config.onMapCreated(_controller);
  }

  @override
  Widget build(BuildContext context) {
    return Container(key: const Key('fake_map_view'));
  }
}

class _InMemoryThemeModeStore implements ThemeModeStore {
  _InMemoryThemeModeStore([this.storedMode]);

  ThemeMode? storedMode;

  @override
  Future<ThemeMode?> read() async => storedMode;

  @override
  Future<void> write(ThemeMode mode) async {
    storedMode = mode;
  }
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

class _ThemedMapApp extends ConsumerWidget {
  const _ThemedMapApp({required this.locale});

  final Locale locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeMode themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      locale: locale,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const MapScreen(),
    );
  }
}

Widget _buildTestHarness({
  required _FakeLocationRepository repository,
  required List<MapViewConfig> recordedConfigs,
  required void Function(_FakeMapViewportController controller) onAttach,
  Locale locale = const Locale('tr'),
  ThemeMode? initialThemeMode,
  ProviderContainer? container,
}) {
  final Widget app = _ThemedMapApp(locale: locale);
  if (container != null) {
    return UncontrolledProviderScope(container: container, child: app);
  }
  return ProviderScope(
    overrides: [
      locationRepositoryProvider.overrideWithValue(repository),
      themeModeStoreProvider.overrideWithValue(
        _InMemoryThemeModeStore(initialThemeMode),
      ),
      mapViewBuilderProvider.overrideWithValue((MapViewConfig config) {
        recordedConfigs.add(config);
        return _FakeMapWidget(config: config, onAttach: onAttach);
      }),
    ],
    child: app,
  );
}

void main() {
  testWidgets(
    'shows rationale sheet before OS dialog, then centers at zoom 15 when granted',
    (WidgetTester tester) async {
      final _FakeLocationRepository repository = _FakeLocationRepository(
        initialPermission: LocationPermissionStatus.denied,
        requestResult: LocationPermissionStatus.granted,
        fixResult: const LocationFixSuccess(
          LatLngPoint(latitude: 41.0082, longitude: 28.9784),
        ),
      );
      final List<MapViewConfig> configs = <MapViewConfig>[];
      _FakeMapViewportController? viewport;

      await tester.pumpWidget(
        _buildTestHarness(
          repository: repository,
          recordedConfigs: configs,
          onAttach: (_FakeMapViewportController c) => viewport = c,
        ),
      );
      await tester.pumpAndSettle();

      // OS dialog must NOT be requested before the user accepts the rationale.
      expect(repository.requestPermissionCalls, 0);
      expect(find.byType(LocationRationaleSheet), findsOneWidget);
      expect(find.text('Yakındaki Tehlikeler İçin Konum'), findsOneWidget);
      expect(configs.last.styleUrl, MapConstants.openFreeMapStyleUrl);
      expect(configs.last.initialTarget, MapConstants.turkiyeCenter);
      expect(configs.last.initialZoom, MapConstants.turkiyeDefaultZoom);
      expect(configs.last.myLocationEnabled, isFalse);

      await tester.tap(find.text('Konuma İzin Ver'));
      await tester.pumpAndSettle();

      expect(repository.requestPermissionCalls, 1);
      expect(repository.getCurrentPositionCalls, 1);
      expect(find.byType(LocationRationaleSheet), findsNothing);
      expect(configs.last.myLocationEnabled, isTrue);
      expect(viewport?.calls, hasLength(1));
      expect(
        viewport?.calls.single.target,
        const LatLngPoint(latitude: 41.0082, longitude: 28.9784),
      );
      expect(viewport?.calls.single.zoom, 15.0);
    },
  );

  testWidgets(
    'dismissing rationale stays on Turkiye fallback without OS prompt and shows settings banner',
    (WidgetTester tester) async {
      final _FakeLocationRepository repository = _FakeLocationRepository(
        initialPermission: LocationPermissionStatus.denied,
      );
      final List<MapViewConfig> configs = <MapViewConfig>[];
      _FakeMapViewportController? viewport;

      await tester.pumpWidget(
        _buildTestHarness(
          repository: repository,
          recordedConfigs: configs,
          onAttach: (_FakeMapViewportController c) => viewport = c,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Şimdi Değil'));
      await tester.pumpAndSettle();

      expect(repository.requestPermissionCalls, 0);
      expect(configs.last.myLocationEnabled, isFalse);
      expect(
        configs.last.initialTarget,
        const LatLngPoint(latitude: 39.0, longitude: 35.0),
      );
      expect(configs.last.initialZoom, 5.5);
      expect(viewport?.calls, isEmpty);
      expect(
        find.text('Konum izni kapalı. Haritayı manuel kullanabilirsiniz.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Ayarları Aç'));
      await tester.pumpAndSettle();
      expect(repository.openAppSettingsCalls, 1);
    },
  );

  testWidgets(
    'denying OS prompt keeps Turkiye fallback and displays settings banner',
    (WidgetTester tester) async {
      final _FakeLocationRepository repository = _FakeLocationRepository(
        initialPermission: LocationPermissionStatus.denied,
        requestResult: LocationPermissionStatus.denied,
      );
      final List<MapViewConfig> configs = <MapViewConfig>[];
      _FakeMapViewportController? viewport;

      await tester.pumpWidget(
        _buildTestHarness(
          repository: repository,
          recordedConfigs: configs,
          onAttach: (_FakeMapViewportController c) => viewport = c,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Konuma İzin Ver'));
      await tester.pumpAndSettle();

      expect(repository.requestPermissionCalls, 1);
      expect(repository.getCurrentPositionCalls, 0);
      expect(configs.last.myLocationEnabled, isFalse);
      expect(viewport?.calls, isEmpty);
      expect(find.text('Ayarları Aç'), findsOneWidget);
    },
  );

  testWidgets(
    'permanently denied skips rationale and opens Turkiye fallback with settings banner',
    (WidgetTester tester) async {
      final _FakeLocationRepository repository = _FakeLocationRepository(
        initialPermission: LocationPermissionStatus.deniedForever,
      );
      final List<MapViewConfig> configs = <MapViewConfig>[];
      _FakeMapViewportController? viewport;

      await tester.pumpWidget(
        _buildTestHarness(
          repository: repository,
          recordedConfigs: configs,
          onAttach: (_FakeMapViewportController c) => viewport = c,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LocationRationaleSheet), findsNothing);
      expect(repository.requestPermissionCalls, 0);
      expect(
        configs.last.initialTarget,
        const LatLngPoint(latitude: 39.0, longitude: 35.0),
      );
      expect(configs.last.initialZoom, 5.5);
      expect(configs.last.myLocationEnabled, isFalse);
      expect(viewport?.calls, isEmpty);
      expect(find.text('Ayarları Aç'), findsOneWidget);

      await tester.tap(find.text('Ayarları Aç'));
      await tester.pumpAndSettle();
      expect(repository.openAppSettingsCalls, 1);
    },
  );

  testWidgets(
    'already granted skips rationale, centers on user, and FAB re-centers',
    (WidgetTester tester) async {
      final _FakeLocationRepository repository = _FakeLocationRepository(
        initialPermission: LocationPermissionStatus.granted,
        fixResult: const LocationFixSuccess(
          LatLngPoint(latitude: 41.0082, longitude: 28.9784),
        ),
      );
      final List<MapViewConfig> configs = <MapViewConfig>[];
      _FakeMapViewportController? viewport;

      await tester.pumpWidget(
        _buildTestHarness(
          repository: repository,
          recordedConfigs: configs,
          onAttach: (_FakeMapViewportController c) => viewport = c,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LocationRationaleSheet), findsNothing);
      expect(configs.last.myLocationEnabled, isTrue);
      expect(viewport?.calls, hasLength(1));
      expect(
        viewport?.calls.last.target,
        const LatLngPoint(latitude: 41.0082, longitude: 28.9784),
      );
      expect(viewport?.calls.last.zoom, 15.0);

      // Simulate user moving / re-centering with the My Location FAB.
      repository.fixResult = const LocationFixSuccess(
        LatLngPoint(latitude: 39.9334, longitude: 32.8597),
      );

      await tester.tap(find.byIcon(Icons.my_location));
      await tester.pumpAndSettle();

      expect(repository.getCurrentPositionCalls, 2);
      expect(viewport?.calls, hasLength(2));
      expect(
        viewport?.calls.last.target,
        const LatLngPoint(latitude: 39.9334, longitude: 32.8597),
      );
      expect(viewport?.calls.last.zoom, 15.0);
    },
  );

  testWidgets('tapping My Location FAB while denied re-opens rationale sheet', (
    WidgetTester tester,
  ) async {
    final _FakeLocationRepository repository = _FakeLocationRepository(
      initialPermission: LocationPermissionStatus.denied,
    );
    final List<MapViewConfig> configs = <MapViewConfig>[];

    await tester.pumpWidget(
      _buildTestHarness(
        repository: repository,
        recordedConfigs: configs,
        onAttach: (_) {},
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Şimdi Değil'));
    await tester.pumpAndSettle();
    expect(find.byType(LocationRationaleSheet), findsNothing);

    await tester.tap(find.byIcon(Icons.my_location));
    await tester.pumpAndSettle();
    expect(find.byType(LocationRationaleSheet), findsOneWidget);
    expect(repository.requestPermissionCalls, 0);
  });

  testWidgets(
    'shows non-blocking feedback when location services are disabled',
    (WidgetTester tester) async {
      final _FakeLocationRepository repository = _FakeLocationRepository(
        initialPermission: LocationPermissionStatus.granted,
        fixResult: const LocationFixFailure(
          reason: LocationFailureReason.serviceDisabled,
          failure: UnexpectedFailure('Location services disabled'),
        ),
      );
      final List<MapViewConfig> configs = <MapViewConfig>[];

      await tester.pumpWidget(
        _buildTestHarness(
          repository: repository,
          recordedConfigs: configs,
          onAttach: (_) {},
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          "Konum servisleri kapalı. Konumunuzu görmek için GPS'i açın.",
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('fake_map_view')), findsOneWidget);
    },
  );

  testWidgets('passes openFreeMapStyleUrl when theme brightness is light', (
    WidgetTester tester,
  ) async {
    final _FakeLocationRepository repository = _FakeLocationRepository(
      initialPermission: LocationPermissionStatus.granted,
    );
    final List<MapViewConfig> configs = <MapViewConfig>[];

    await tester.pumpWidget(
      _buildTestHarness(
        repository: repository,
        recordedConfigs: configs,
        onAttach: (_) {},
        initialThemeMode: ThemeMode.light,
      ),
    );
    await tester.pumpAndSettle();

    expect(configs, isNotEmpty);
    expect(configs.last.styleUrl, MapConstants.openFreeMapStyleUrl);
  });

  testWidgets('passes darkMapStyleUrl when theme brightness is dark', (
    WidgetTester tester,
  ) async {
    final _FakeLocationRepository repository = _FakeLocationRepository(
      initialPermission: LocationPermissionStatus.granted,
    );
    final List<MapViewConfig> configs = <MapViewConfig>[];

    await tester.pumpWidget(
      _buildTestHarness(
        repository: repository,
        recordedConfigs: configs,
        onAttach: (_) {},
        initialThemeMode: ThemeMode.dark,
      ),
    );
    await tester.pumpAndSettle();

    expect(configs, isNotEmpty);
    expect(configs.last.styleUrl, MapConstants.darkMapStyleUrl);
  });

  testWidgets(
    'updates MapViewConfig.styleUrl dynamically when themeModeProvider toggles',
    (WidgetTester tester) async {
      final _FakeLocationRepository repository = _FakeLocationRepository(
        initialPermission: LocationPermissionStatus.granted,
      );
      final List<MapViewConfig> configs = <MapViewConfig>[];
      final ProviderContainer container = ProviderContainer(
        overrides: [
          locationRepositoryProvider.overrideWithValue(repository),
          themeModeStoreProvider.overrideWithValue(
            _InMemoryThemeModeStore(ThemeMode.light),
          ),
          mapViewBuilderProvider.overrideWithValue((MapViewConfig config) {
            configs.add(config);
            return _FakeMapWidget(config: config, onAttach: (_) {});
          }),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        _buildTestHarness(
          repository: repository,
          recordedConfigs: configs,
          onAttach: (_) {},
          container: container,
        ),
      );
      await tester.pumpAndSettle();

      expect(configs.last.styleUrl, MapConstants.openFreeMapStyleUrl);

      await container
          .read(themeModeProvider.notifier)
          .setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();

      expect(configs.last.styleUrl, MapConstants.darkMapStyleUrl);

      await container
          .read(themeModeProvider.notifier)
          .setThemeMode(ThemeMode.light);
      await tester.pumpAndSettle();

      expect(configs.last.styleUrl, MapConstants.openFreeMapStyleUrl);
    },
  );

  testWidgets(
    'long-press opens pin report sheet, honors safety warning, enqueues at tapped point without GPS fix, shows instant marker, and supports 5s Undo',
    (WidgetTester tester) async {
      final _FakeLocationRepository locationRepo = _FakeLocationRepository(
        initialPermission: LocationPermissionStatus.deniedForever,
      );
      final _FakeReportRepository reportRepo = _FakeReportRepository();
      final _InMemorySafetyWarningStore warningStore =
          _InMemorySafetyWarningStore(seen: false);
      final List<MapViewConfig> configs = <MapViewConfig>[];
      _FakeMapViewportController? viewport;
      DateTime now = DateTime.utc(2026, 6, 1, 12);
      int idCounter = 0;

      final ProviderContainer container = ProviderContainer(
        overrides: [
          locationRepositoryProvider.overrideWithValue(locationRepo),
          themeModeStoreProvider.overrideWithValue(
            _InMemoryThemeModeStore(ThemeMode.light),
          ),
          reportRepositoryProvider.overrideWithValue(reportRepo),
          enqueueReportProvider.overrideWithValue(
            EnqueueReport(
              reportRepo,
              generateLocalId: () {
                idCounter += 1;
                return 'pin-report-$idCounter';
              },
              now: () => now,
            ),
          ),
          safetyWarningStoreProvider.overrideWithValue(warningStore),
          manualReportClockProvider.overrideWithValue(() => now),
          mapViewBuilderProvider.overrideWithValue((MapViewConfig config) {
            configs.add(config);
            return _FakeMapWidget(
              config: config,
              onAttach: (_FakeMapViewportController c) => viewport = c,
            );
          }),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        _buildTestHarness(
          repository: locationRepo,
          recordedConfigs: configs,
          onAttach: (_) {},
          container: container,
        ),
      );
      await tester.pumpAndSettle();

      const LatLngPoint tappedPoint = LatLngPoint(
        latitude: 38.4237,
        longitude: 27.1428,
      );
      expect(configs.last.onMapLongPressed, isNotNull);
      configs.last.onMapLongPressed!(tappedPoint);
      await tester.pumpAndSettle();

      // Sheet opens with localized Turkish prompt.
      expect(find.byType(MapPinReportSheet), findsOneWidget);
      expect(find.text('Seçilen noktada ne var?'), findsOneWidget);

      // Selecting pothole triggers the one-time driver safety warning first.
      await tester.tap(find.byKey(MapPinReportSheet.potholeButtonKey));
      await tester.pumpAndSettle();

      expect(find.byType(DriverSafetyWarningDialog), findsOneWidget);
      expect(reportRepo.queued, isEmpty);

      await tester.tap(find.text('Anladım'));
      await tester.pumpAndSettle();

      expect(warningStore.seen, isTrue);
      expect(warningStore.markCalls, 1);
      // No GPS fix was requested.
      expect(locationRepo.getCurrentPositionCalls, 0);

      // Report is enqueued at the exact tapped coordinate.
      expect(reportRepo.queued, hasLength(1));
      final Report saved = reportRepo.queued.single;
      expect(saved.type, HazardType.pothole);
      expect(saved.source, ReportSource.manual);
      expect(saved.latitude, tappedPoint.latitude);
      expect(saved.longitude, tappedPoint.longitude);

      // Instant passive (unconfirmed) marker appears on the map.
      expect(viewport?.latestHazards, hasLength(1));
      expect(viewport?.latestHazards.single.id, 'local_${saved.localId}');
      expect(viewport?.latestHazards.single.type, HazardType.pothole);
      expect(viewport?.latestHazards.single.status, HazardStatus.unconfirmed);
      expect(viewport?.latestHazards.single.position, tappedPoint);

      // 5s non-persistent Undo snackbar is shown.
      final Finder snackBarFinder = find.byType(SnackBar);
      expect(snackBarFinder, findsOneWidget);
      final SnackBar snackBar = tester.widget<SnackBar>(snackBarFinder);
      expect(snackBar.duration, const Duration(seconds: 5));
      expect(snackBar.persist, isFalse);
      expect(find.text('Çukur bildirildi'), findsOneWidget);
      expect(find.text('Geri al'), findsOneWidget);

      // Tapping Undo removes both the local marker and the queued report.
      await tester.tap(find.text('Geri al'));
      await tester.pumpAndSettle();

      expect(reportRepo.queued, isEmpty);
      expect(reportRepo.removedIds, <String>[saved.localId]);
      expect(viewport?.latestHazards, isEmpty);
    },
  );

  testWidgets(
    'long-press bump report enforces 10s per-type throttle and cancel dismisses without enqueueing',
    (WidgetTester tester) async {
      final _FakeLocationRepository locationRepo = _FakeLocationRepository(
        initialPermission: LocationPermissionStatus.deniedForever,
      );
      final _FakeReportRepository reportRepo = _FakeReportRepository();
      final List<MapViewConfig> configs = <MapViewConfig>[];
      DateTime now = DateTime.utc(2026, 6, 1, 12);
      int idCounter = 0;

      final ProviderContainer container = ProviderContainer(
        overrides: [
          locationRepositoryProvider.overrideWithValue(locationRepo),
          themeModeStoreProvider.overrideWithValue(
            _InMemoryThemeModeStore(ThemeMode.light),
          ),
          reportRepositoryProvider.overrideWithValue(reportRepo),
          enqueueReportProvider.overrideWithValue(
            EnqueueReport(
              reportRepo,
              generateLocalId: () {
                idCounter += 1;
                return 'pin-bump-$idCounter';
              },
              now: () => now,
            ),
          ),
          safetyWarningStoreProvider.overrideWithValue(
            _InMemorySafetyWarningStore(seen: true),
          ),
          manualReportClockProvider.overrideWithValue(() => now),
          mapViewBuilderProvider.overrideWithValue((MapViewConfig config) {
            configs.add(config);
            return _FakeMapWidget(config: config, onAttach: (_) {});
          }),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        _buildTestHarness(
          repository: locationRepo,
          recordedConfigs: configs,
          onAttach: (_) {},
          container: container,
        ),
      );
      await tester.pumpAndSettle();

      const LatLngPoint pointA = LatLngPoint(
        latitude: 39.9208,
        longitude: 32.8541,
      );

      // Cancelling the sheet does not enqueue anything.
      configs.last.onMapLongPressed!(pointA);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MapPinReportSheet.cancelButtonKey));
      await tester.pumpAndSettle();
      expect(reportRepo.queued, isEmpty);

      // First bump report succeeds.
      configs.last.onMapLongPressed!(pointA);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MapPinReportSheet.bumpButtonKey));
      await tester.pumpAndSettle();
      expect(reportRepo.queued, hasLength(1));
      expect(reportRepo.queued.single.type, HazardType.bump);
      expect(reportRepo.queued.single.latitude, pointA.latitude);
      expect(reportRepo.queued.single.longitude, pointA.longitude);

      // Second bump report within 10s is throttled.
      now = now.add(const Duration(seconds: 5));
      configs.last.onMapLongPressed!(pointA);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MapPinReportSheet.bumpButtonKey));
      await tester.pumpAndSettle();
      expect(reportRepo.queued, hasLength(1));
      expect(
        find.text('Aynı tehlike 10 saniye içinde tekrar bildirilemez.'),
        findsOneWidget,
      );
    },
  );
}

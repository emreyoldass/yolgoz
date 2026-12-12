import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/features/detection/data/detection_providers.dart';
import 'package:yolgoz/features/detection/data/detection_service_runner.dart';
import 'package:yolgoz/features/detection/data/foreground_detection_repository.dart';
import 'package:yolgoz/features/detection/domain/detected_hazard_event.dart';
import 'package:yolgoz/features/detection/domain/detection_repository.dart';
import 'package:yolgoz/features/detection/domain/detection_status.dart';
import 'package:yolgoz/features/detection/presentation/detection_rationale_sheet.dart';
import 'package:yolgoz/features/detection/presentation/detection_toggle_chip.dart';
import 'package:yolgoz/features/detection/presentation/detection_ui_providers.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/domain/location_repository.dart';
import 'package:yolgoz/features/map/presentation/map_providers.dart';

class _FakeDetectionRepository implements DetectionRepository {
  _FakeDetectionRepository({
    DetectionStatus initialStatus = DetectionStatus.stopped,
  }) : _status = initialStatus;

  final StreamController<DetectionStatus> _controller =
      StreamController<DetectionStatus>.broadcast();
  final StreamController<DetectedHazardEvent> _eventsController =
      StreamController<DetectedHazardEvent>.broadcast();

  DetectionStatus _status;
  int startCalls = 0;
  int stopCalls = 0;

  @override
  DetectionStatus get currentStatus => _status;

  @override
  Stream<DetectionStatus> get statusStream => _controller.stream;

  @override
  Stream<DetectedHazardEvent> get detectedEventsStream =>
      _eventsController.stream;

  void emitStatus(DetectionStatus next) {
    _status = next;
    _controller.add(next);
  }

  @override
  Future<void> start() async {
    startCalls += 1;
    emitStatus(DetectionStatus.running);
  }

  @override
  Future<void> stop() async {
    stopCalls += 1;
    emitStatus(DetectionStatus.stopped);
  }

  Future<void> dispose() async {
    await _eventsController.close();
    await _controller.close();
  }
}

class _FakeServiceRunner implements DetectionServiceRunner {
  final StreamController<bool> _controller = StreamController<bool>.broadcast();
  bool _running = false;
  DetectionNotificationConfig? lastNotification;
  int startCalls = 0;
  int stopCalls = 0;

  @override
  bool get isSupported => true;

  @override
  bool get isRunning => _running;

  @override
  Stream<bool> get isRunningStream => _controller.stream;

  @override
  Future<bool> start(DetectionNotificationConfig notification) async {
    startCalls += 1;
    lastNotification = notification;
    _running = true;
    _controller.add(true);
    return true;
  }

  @override
  Future<void> stop() async {
    stopCalls += 1;
    _running = false;
    _controller.add(false);
  }

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}

class _FakeLocationRepository implements LocationRepository {
  _FakeLocationRepository({
    this.initialPermission = LocationPermissionStatus.granted,
    this.requestResult = LocationPermissionStatus.granted,
  }) : currentPermission = initialPermission;

  final LocationPermissionStatus initialPermission;
  LocationPermissionStatus currentPermission;
  LocationPermissionStatus requestResult;

  int checkPermissionCalls = 0;
  int requestPermissionCalls = 0;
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
    return const LocationFixSuccess(
      LatLngPoint(latitude: 41.0082, longitude: 28.9784),
    );
  }

  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCalls += 1;
    return true;
  }
}

Widget _buildHarness({
  required DetectionRepository detectionRepository,
  required LocationRepository locationRepository,
  Locale locale = const Locale('tr'),
  bool platformSupported = true,
  bool notificationGranted = true,
}) {
  return ProviderScope(
    overrides: [
      detectionPlatformSupportedProvider.overrideWithValue(platformSupported),
      detectionRepositoryProvider.overrideWithValue(detectionRepository),
      locationRepositoryProvider.overrideWithValue(locationRepository),
      notificationPermissionRequesterProvider.overrideWithValue(
        () async => notificationGranted,
      ),
    ],
    child: MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: Padding(
            padding: EdgeInsets.all(16),
            child: DetectionToggleChip(),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('starts off by default and never auto-starts detection', (
    WidgetTester tester,
  ) async {
    final _FakeDetectionRepository detectionRepo = _FakeDetectionRepository();
    final _FakeLocationRepository locationRepo = _FakeLocationRepository();
    addTearDown(detectionRepo.dispose);

    await tester.pumpWidget(
      _buildHarness(
        detectionRepository: detectionRepo,
        locationRepository: locationRepo,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Oto Algılama: Kapalı'), findsOneWidget);
    expect(detectionRepo.startCalls, 0);
    expect(locationRepo.checkPermissionCalls, 0);
    expect(locationRepo.requestPermissionCalls, 0);
  });

  testWidgets(
    'shows rationale sheet before enabling and cancelling does not start',
    (WidgetTester tester) async {
      final _FakeDetectionRepository detectionRepo = _FakeDetectionRepository();
      final _FakeLocationRepository locationRepo = _FakeLocationRepository(
        initialPermission: LocationPermissionStatus.denied,
      );
      addTearDown(detectionRepo.dispose);

      await tester.pumpWidget(
        _buildHarness(
          detectionRepository: detectionRepo,
          locationRepository: locationRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(DetectionToggleChip.chipKey));
      await tester.pumpAndSettle();

      expect(find.byType(DetectionRationaleSheet), findsOneWidget);
      expect(find.text('Otomatik Algılama'), findsOneWidget);
      expect(find.textContaining('≥ 15 km/s'), findsOneWidget);
      expect(find.textContaining('Rota geçmişi'), findsOneWidget);
      expect(find.textContaining('kalıcı bir bildirim'), findsOneWidget);

      await tester.tap(find.byKey(DetectionRationaleSheet.notNowButtonKey));
      await tester.pumpAndSettle();

      expect(find.byType(DetectionRationaleSheet), findsNothing);
      expect(find.text('Oto Algılama: Kapalı'), findsOneWidget);
      expect(detectionRepo.startCalls, 0);
      expect(locationRepo.requestPermissionCalls, 0);
    },
  );

  testWidgets('transitions stopped -> active -> paused -> stopped cleanly', (
    WidgetTester tester,
  ) async {
    final _FakeDetectionRepository detectionRepo = _FakeDetectionRepository();
    final _FakeLocationRepository locationRepo = _FakeLocationRepository(
      initialPermission: LocationPermissionStatus.granted,
    );
    addTearDown(detectionRepo.dispose);

    await tester.pumpWidget(
      _buildHarness(
        detectionRepository: detectionRepo,
        locationRepository: locationRepo,
      ),
    );
    await tester.pumpAndSettle();

    // Tap to enable -> confirm rationale sheet.
    await tester.tap(find.byKey(DetectionToggleChip.chipKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(DetectionRationaleSheet.enableButtonKey));
    await tester.pumpAndSettle();

    expect(detectionRepo.startCalls, 1);
    expect(find.text('Oto Algılama: Aktif'), findsOneWidget);

    // Emit stationary pause from engine.
    detectionRepo.emitStatus(DetectionStatus.pausedStationary);
    await tester.pumpAndSettle();
    expect(find.text('Oto Algılama: Beklemede'), findsOneWidget);

    // Tap while paused to stop (no rationale sheet needed to stop).
    await tester.tap(find.byKey(DetectionToggleChip.chipKey));
    await tester.pumpAndSettle();

    expect(detectionRepo.stopCalls, 1);
    expect(find.byType(DetectionRationaleSheet), findsNothing);
    expect(find.text('Oto Algılama: Kapalı'), findsOneWidget);
  });

  testWidgets(
    'passes localized notification config when starting ForegroundDetectionRepository',
    (WidgetTester tester) async {
      final _FakeDetectionRepository fakeEngine = _FakeDetectionRepository();
      final _FakeServiceRunner fakeRunner = _FakeServiceRunner();
      final ForegroundDetectionRepository foregroundRepo =
          ForegroundDetectionRepository(engine: fakeEngine, runner: fakeRunner);
      final _FakeLocationRepository locationRepo = _FakeLocationRepository(
        initialPermission: LocationPermissionStatus.granted,
      );
      addTearDown(() async {
        await foregroundRepo.dispose();
        await fakeEngine.dispose();
        await fakeRunner.dispose();
      });

      await tester.pumpWidget(
        _buildHarness(
          detectionRepository: foregroundRepo,
          locationRepository: locationRepo,
          locale: const Locale('tr'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(DetectionToggleChip.chipKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(DetectionRationaleSheet.enableButtonKey));
      await tester.pumpAndSettle();

      expect(fakeRunner.startCalls, 1);
      expect(fakeRunner.lastNotification?.title, 'YolGöz Otomatik Algılama');
      expect(
        fakeRunner.lastNotification?.text,
        'Sürüş sırasında çukur ve tümsekler algılanıyor',
      );
      expect(find.text('Oto Algılama: Aktif'), findsOneWidget);
    },
  );

  testWidgets(
    'stays off with non-blocking message when location permission is denied',
    (WidgetTester tester) async {
      final _FakeDetectionRepository detectionRepo = _FakeDetectionRepository();
      final _FakeLocationRepository locationRepo = _FakeLocationRepository(
        initialPermission: LocationPermissionStatus.denied,
        requestResult: LocationPermissionStatus.denied,
      );
      addTearDown(detectionRepo.dispose);

      await tester.pumpWidget(
        _buildHarness(
          detectionRepository: detectionRepo,
          locationRepository: locationRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(DetectionToggleChip.chipKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(DetectionRationaleSheet.enableButtonKey));
      await tester.pumpAndSettle();

      expect(locationRepo.requestPermissionCalls, 1);
      expect(detectionRepo.startCalls, 0);
      expect(find.text('Oto Algılama: Kapalı'), findsOneWidget);
      expect(
        find.text(
          'Otomatik algılama için konum izni gerekli. '
          'Manuel bildirim kullanmaya devam edebilirsiniz.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'stays off with non-blocking message when notification permission is denied',
    (WidgetTester tester) async {
      final _FakeDetectionRepository detectionRepo = _FakeDetectionRepository();
      final _FakeLocationRepository locationRepo = _FakeLocationRepository(
        initialPermission: LocationPermissionStatus.granted,
      );
      addTearDown(detectionRepo.dispose);

      await tester.pumpWidget(
        _buildHarness(
          detectionRepository: detectionRepo,
          locationRepository: locationRepo,
          notificationGranted: false,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(DetectionToggleChip.chipKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(DetectionRationaleSheet.enableButtonKey));
      await tester.pumpAndSettle();

      expect(detectionRepo.startCalls, 0);
      expect(find.text('Oto Algılama: Kapalı'), findsOneWidget);
      expect(
        find.text(
          'Otomatik algılama için bildirim izni gerekli. '
          'Manuel bildirim kullanmaya devam edebilirsiniz.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('renders disabled unsupported state on unsupported platforms', (
    WidgetTester tester,
  ) async {
    final _FakeDetectionRepository detectionRepo = _FakeDetectionRepository(
      initialStatus: DetectionStatus.unsupported,
    );
    final _FakeLocationRepository locationRepo = _FakeLocationRepository();
    addTearDown(detectionRepo.dispose);

    await tester.pumpWidget(
      _buildHarness(
        detectionRepository: detectionRepo,
        locationRepository: locationRepo,
        platformSupported: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Oto Algılama: Desteklenmiyor'), findsOneWidget);

    await tester.tap(find.byKey(DetectionToggleChip.chipKey));
    await tester.pumpAndSettle();

    expect(find.byType(DetectionRationaleSheet), findsNothing);
    expect(detectionRepo.startCalls, 0);
  });

  testWidgets('renders English localized strings across all detection states', (
    WidgetTester tester,
  ) async {
    final _FakeDetectionRepository detectionRepo = _FakeDetectionRepository();
    final _FakeLocationRepository locationRepo = _FakeLocationRepository(
      initialPermission: LocationPermissionStatus.granted,
    );
    addTearDown(detectionRepo.dispose);

    await tester.pumpWidget(
      _buildHarness(
        detectionRepository: detectionRepo,
        locationRepository: locationRepo,
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Auto Detect: Off'), findsOneWidget);

    await tester.tap(find.byKey(DetectionToggleChip.chipKey));
    await tester.pumpAndSettle();

    expect(find.text('Automatic Detection'), findsOneWidget);
    expect(find.textContaining('≥ 15 km/h'), findsOneWidget);
    expect(find.textContaining('No route history'), findsOneWidget);
    expect(find.textContaining('persistent notification'), findsOneWidget);
    expect(find.text('Enable'), findsOneWidget);
    expect(find.text('Not Now'), findsOneWidget);

    await tester.tap(find.byKey(DetectionRationaleSheet.enableButtonKey));
    await tester.pumpAndSettle();
    expect(find.text('Auto Detect: Active'), findsOneWidget);

    detectionRepo.emitStatus(DetectionStatus.pausedStationary);
    await tester.pumpAndSettle();
    expect(find.text('Auto Detect: Paused'), findsOneWidget);
  });
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/core/supabase/backend_status.dart';
import 'package:yolgoz/core/supabase/supabase_providers.dart';
import 'package:yolgoz/features/detection/data/detection_providers.dart';
import 'package:yolgoz/features/detection/domain/detected_hazard_event.dart';
import 'package:yolgoz/features/detection/domain/detection_repository.dart';
import 'package:yolgoz/features/detection/domain/detection_status.dart';
import 'package:yolgoz/features/detection/presentation/auto_detected_banner.dart';
import 'package:yolgoz/features/detection/presentation/detection_rationale_sheet.dart';
import 'package:yolgoz/features/detection/presentation/detection_toggle_chip.dart';
import 'package:yolgoz/features/detection/presentation/detection_ui_providers.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/hazards/presentation/hazards_providers.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/map/domain/location_permission_status.dart';
import 'package:yolgoz/features/map/domain/location_repository.dart';
import 'package:yolgoz/features/map/presentation/map_providers.dart';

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
  Future<LocationFixResult> getCurrentPosition() async =>
      const LocationFixSuccess(
        LatLngPoint(latitude: 41.0082, longitude: 28.9784),
      );

  @override
  Future<bool> openAppSettings() async => true;
}

Widget _buildHarness({
  required _FakeDetectionRepository detectionRepo,
  Locale locale = const Locale('tr'),
  Duration bannerDuration = const Duration(seconds: 3),
}) {
  return ProviderScope(
    overrides: [
      backendStatusProvider.overrideWithValue(BackendStatus.unavailable),
      detectionPlatformSupportedProvider.overrideWithValue(true),
      detectionRepositoryProvider.overrideWithValue(detectionRepo),
      locationRepositoryProvider.overrideWithValue(
        _GrantedLocationRepository(),
      ),
      autoDetectedBannerDurationProvider.overrideWithValue(bannerDuration),
    ],
    child: MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const Scaffold(
        body: Column(
          children: <Widget>[AutoDetectedBanner(), DetectionToggleChip()],
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'shows non-blocking banner, increments session count, adds optimistic marker, and auto-dismisses',
    (WidgetTester tester) async {
      final _FakeDetectionRepository detectionRepo = _FakeDetectionRepository();
      addTearDown(detectionRepo.dispose);

      await tester.pumpWidget(
        _buildHarness(
          detectionRepo: detectionRepo,
          bannerDuration: const Duration(seconds: 3),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(AutoDetectedBanner.bannerKey), findsNothing);

      // Enable auto-detection via rationale sheet.
      await tester.tap(find.byKey(DetectionToggleChip.chipKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(DetectionRationaleSheet.enableButtonKey));
      await tester.pumpAndSettle();

      // Emit a pothole event.
      detectionRepo.emitDetected(
        DetectedHazardEvent(
          type: HazardType.pothole,
          magnitude: 8.2,
          speedKmh: 44.0,
          latitude: 41.0123,
          longitude: 28.9765,
          accuracyM: 7.0,
          timestamp: DateTime.utc(2026, 12, 12, 12, 0),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byKey(AutoDetectedBanner.bannerKey), findsOneWidget);
      expect(find.text('Otomatik algılandı: Çukur eklendi'), findsOneWidget);

      // Verify banner is wrapped in IgnorePointer (non-blocking for driver).
      expect(
        find.ancestor(
          of: find.byKey(AutoDetectedBanner.bannerKey),
          matching: find.byType(IgnorePointer),
        ),
        findsWidgets,
      );

      // Verify session counter incremented and optimistic hazard added to map.
      final ProviderContainer container = ProviderScope.containerOf(
        tester.element(find.byType(AutoDetectedBanner)),
      );
      expect(
        container.read(detectionUiControllerProvider).sessionDetectedCount,
        1,
      );
      final List<Hazard> hazards = container
          .read(hazardsControllerProvider)
          .hazards;
      expect(hazards, hasLength(1));
      expect(hazards.single.type, HazardType.pothole);
      expect(hazards.single.status, HazardStatus.unconfirmed);
      expect(hazards.single.position.latitude, 41.0123);

      // Emit a bump event before 3s elapses -> replaces banner text & increments count.
      detectionRepo.emitDetected(
        DetectedHazardEvent(
          type: HazardType.bump,
          magnitude: 6.9,
          speedKmh: 32.0,
          latitude: 41.0130,
          longitude: 28.9770,
          accuracyM: 8.0,
          timestamp: DateTime.utc(2026, 12, 12, 12, 0, 2),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Otomatik algılandı: Tümsek eklendi'), findsOneWidget);
      expect(
        container.read(detectionUiControllerProvider).sessionDetectedCount,
        2,
      );
      expect(container.read(hazardsControllerProvider).hazards, hasLength(2));

      // Wait 3 seconds -> banner auto-dismisses.
      await tester.pump(const Duration(seconds: 3));
      expect(find.byKey(AutoDetectedBanner.bannerKey), findsNothing);
    },
  );

  testWidgets('renders English localized banner messages', (
    WidgetTester tester,
  ) async {
    final _FakeDetectionRepository detectionRepo = _FakeDetectionRepository();
    addTearDown(detectionRepo.dispose);

    await tester.pumpWidget(
      _buildHarness(
        detectionRepo: detectionRepo,
        locale: const Locale('en'),
        bannerDuration: const Duration(seconds: 3),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(DetectionToggleChip.chipKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(DetectionRationaleSheet.enableButtonKey));
    await tester.pumpAndSettle();

    detectionRepo.emitDetected(
      DetectedHazardEvent(
        type: HazardType.bump,
        magnitude: 7.0,
        speedKmh: 30.0,
        latitude: 41.01,
        longitude: 28.97,
        accuracyM: 6.0,
        timestamp: DateTime.utc(2026, 12, 12, 12, 1),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Auto-detected: Speed bump added'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    expect(find.byKey(AutoDetectedBanner.bannerKey), findsNothing);
  });
}

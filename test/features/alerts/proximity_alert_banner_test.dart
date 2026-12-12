import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/features/alerts/domain/proximity_alert.dart';
import 'package:yolgoz/features/alerts/presentation/alerts_providers.dart';
import 'package:yolgoz/features/alerts/presentation/proximity_alert_banner.dart';
import 'package:yolgoz/features/detection/domain/gps_fix.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

final class _InMemoryAlertsPreferenceStore implements AlertsPreferenceStore {
  _InMemoryAlertsPreferenceStore({bool initialEnabled = true})
    : _enabled = initialEnabled;

  bool _enabled;
  int setCount = 0;

  @override
  Future<bool> isEnabled() async => _enabled;

  @override
  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    setCount += 1;
  }
}

void main() {
  Hazard makeHazard({
    String id = 'h-1',
    HazardType type = HazardType.pothole,
    HazardStatus status = HazardStatus.active,
    double lat = 41.00135,
    double lng = 29.0,
  }) {
    return Hazard(
      id: id,
      type: type,
      position: LatLngPoint(latitude: lat, longitude: lng),
      confidence: 0.92,
      status: status,
      uniqueDevices: 5,
    );
  }

  ProximityAlert makeAlert({
    HazardType type = HazardType.pothole,
    double distanceMeters = 150.0,
  }) {
    return ProximityAlert(
      hazard: makeHazard(type: type),
      distanceMeters: distanceMeters,
      triggeredAt: DateTime.utc(2026, 4, 1, 10, 0, 0),
    );
  }

  Widget buildHarness({
    required ProviderContainer container,
    Locale locale = const Locale('tr'),
    Widget? underneath,
  }) {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Stack(
            children: <Widget>[
              ?underneath,
              const Positioned(
                top: 16,
                left: 16,
                right: 16,
                child: ProximityAlertBanner(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  group('SharedPreferencesAlertsPreferenceStore', () {
    test('defaults to true and persists under canonical key', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferencesAlertsPreferenceStore store =
          SharedPreferencesAlertsPreferenceStore();

      expect(await store.isEnabled(), isTrue);

      await store.setEnabled(false);
      expect(await store.isEnabled(), isFalse);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('yolgoz_proximity_alerts_enabled'), isFalse);

      await store.setEnabled(true);
      expect(await store.isEnabled(), isTrue);
      expect(prefs.getBool('yolgoz_proximity_alerts_enabled'), isTrue);
    });
  });

  group('ProximityAlertsController & alertsEnabledProvider', () {
    test('respects enabled toggle and invokes feedback callback', () async {
      final _InMemoryAlertsPreferenceStore store =
          _InMemoryAlertsPreferenceStore();
      final List<ProximityAlert> feedbackAlerts = <ProximityAlert>[];
      final ProviderContainer container = ProviderContainer(
        overrides: [
          alertsPreferenceStoreProvider.overrideWithValue(store),
          alertFeedbackProvider.overrideWithValue((ProximityAlert alert) async {
            feedbackAlerts.add(alert);
          }),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(alertsEnabledProvider), isTrue);

      final ProximityAlertsController controller = container.read(
        proximityAlertsControllerProvider.notifier,
      );
      final ProximityAlert? triggered = controller.evaluatePosition(
        position: GpsFix(
          latitude: 41.0,
          longitude: 29.0,
          speedKmh: 40.0,
          accuracyM: 6.0,
          timestamp: DateTime.utc(2026, 4, 1, 10, 0, 0),
        ),
        hazards: <Hazard>[makeHazard()],
        headingDeg: 0.0,
      );

      expect(triggered, isNotNull);
      expect(
        container.read(proximityAlertsControllerProvider).activeAlert,
        triggered,
      );
      expect(feedbackAlerts, hasLength(1));

      // Disabling clears active banner and persists preference.
      await controller.setEnabled(false);
      expect(container.read(alertsEnabledProvider), isFalse);
      expect(
        container.read(proximityAlertsControllerProvider).activeAlert,
        isNull,
      );
      expect(store.setCount, 1);

      // While disabled, new alerts are suppressed.
      controller.showAlert(makeAlert());
      expect(
        container.read(proximityAlertsControllerProvider).activeAlert,
        isNull,
      );
      expect(feedbackAlerts, hasLength(1));
    });
  });

  group('ProximityAlertBanner', () {
    testWidgets('renders empty when no alert is active', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = ProviderContainer(
        overrides: [
          alertsPreferenceStoreProvider.overrideWithValue(
            _InMemoryAlertsPreferenceStore(),
          ),
          alertFeedbackProvider.overrideWithValue((ProximityAlert _) async {}),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(buildHarness(container: container));
      await tester.pump();

      expect(find.byKey(const Key('proximity_alert_banner')), findsNothing);
    });

    testWidgets('renders Turkish pothole and bump copy with road-sign icons', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = ProviderContainer(
        overrides: [
          alertsPreferenceStoreProvider.overrideWithValue(
            _InMemoryAlertsPreferenceStore(),
          ),
          alertFeedbackProvider.overrideWithValue((ProximityAlert _) async {}),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        buildHarness(container: container, locale: const Locale('tr')),
      );

      container
          .read(proximityAlertsControllerProvider.notifier)
          .showAlert(
            makeAlert(type: HazardType.pothole, distanceMeters: 150.2),
          );
      await tester.pump();

      expect(find.byKey(const Key('proximity_alert_banner')), findsOneWidget);
      expect(find.text('İleride Çukur — 150 m'), findsOneWidget);
      final Image potholeImage = tester.widget<Image>(find.byType(Image));
      expect(
        (potholeImage.image as AssetImage).assetName,
        'assets/icons/hazard_pothole.png',
      );

      container
          .read(proximityAlertsControllerProvider.notifier)
          .showAlert(makeAlert(type: HazardType.bump, distanceMeters: 85.4));
      await tester.pump();

      expect(find.text('İleride Tümsek — 85 m'), findsOneWidget);
      final Image bumpImage = tester.widget<Image>(find.byType(Image));
      expect(
        (bumpImage.image as AssetImage).assetName,
        'assets/icons/hazard_bump.png',
      );

      // Advance past auto-dismiss timer so no pending timers remain.
      await tester.pump(const Duration(seconds: 4));
      expect(find.byKey(const Key('proximity_alert_banner')), findsNothing);
    });

    testWidgets('renders English pothole and bump copy', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = ProviderContainer(
        overrides: [
          alertsPreferenceStoreProvider.overrideWithValue(
            _InMemoryAlertsPreferenceStore(),
          ),
          alertFeedbackProvider.overrideWithValue((ProximityAlert _) async {}),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        buildHarness(container: container, locale: const Locale('en')),
      );

      container
          .read(proximityAlertsControllerProvider.notifier)
          .showAlert(makeAlert(type: HazardType.pothole, distanceMeters: 150));
      await tester.pump();
      expect(find.text('Pothole ahead — 150 m'), findsOneWidget);

      container
          .read(proximityAlertsControllerProvider.notifier)
          .showAlert(makeAlert(type: HazardType.bump, distanceMeters: 85));
      await tester.pump();
      expect(find.text('Speed bump ahead — 85 m'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      expect(find.byKey(const Key('proximity_alert_banner')), findsNothing);
    });

    testWidgets('auto-dismisses after 4 seconds without any user tap', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = ProviderContainer(
        overrides: [
          alertsPreferenceStoreProvider.overrideWithValue(
            _InMemoryAlertsPreferenceStore(),
          ),
          alertFeedbackProvider.overrideWithValue((ProximityAlert _) async {}),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(buildHarness(container: container));

      container
          .read(proximityAlertsControllerProvider.notifier)
          .showAlert(makeAlert(distanceMeters: 120));
      await tester.pump();
      expect(find.byKey(const Key('proximity_alert_banner')), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      expect(find.byKey(const Key('proximity_alert_banner')), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('proximity_alert_banner')), findsNothing);
    });

    testWidgets('is non-blocking and lets taps pass through', (
      WidgetTester tester,
    ) async {
      bool tappedUnderneath = false;
      final ProviderContainer container = ProviderContainer(
        overrides: [
          alertsPreferenceStoreProvider.overrideWithValue(
            _InMemoryAlertsPreferenceStore(),
          ),
          alertFeedbackProvider.overrideWithValue((ProximityAlert _) async {}),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        buildHarness(
          container: container,
          underneath: Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => tappedUnderneath = true,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );

      container
          .read(proximityAlertsControllerProvider.notifier)
          .showAlert(makeAlert(distanceMeters: 150));
      await tester.pump();

      await tester.tapAt(
        tester.getCenter(find.byKey(const Key('proximity_alert_banner'))),
      );
      expect(tappedUnderneath, isTrue);

      await tester.pump(const Duration(seconds: 4));
    });
  });
}

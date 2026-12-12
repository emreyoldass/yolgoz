import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/core/config/alert_config.dart';
import 'package:yolgoz/features/alerts/domain/proximity_alert.dart';
import 'package:yolgoz/features/alerts/domain/proximity_alert_engine.dart';
import 'package:yolgoz/features/detection/domain/gps_fix.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

void main() {
  // Reference origin in Istanbul (~41.0000° N, 29.0000° E).
  // At latitude 41°: 1° lat ≈ 111,195 m, 1° lng ≈ 83,920 m.
  const double baseLat = 41.0;
  const double baseLng = 29.0;

  GpsFix makeFix({
    double lat = baseLat,
    double lng = baseLng,
    double speedKmh = 45.0,
    double accuracyM = 8.0,
    DateTime? timestamp,
  }) {
    return GpsFix(
      latitude: lat,
      longitude: lng,
      speedKmh: speedKmh,
      accuracyM: accuracyM,
      timestamp: timestamp ?? DateTime.utc(2026, 4, 1, 10, 0, 0),
    );
  }

  Hazard makeHazard({
    required String id,
    required double lat,
    required double lng,
    HazardType type = HazardType.pothole,
    HazardStatus status = HazardStatus.active,
    double confidence = 0.9,
    int uniqueDevices = 5,
  }) {
    return Hazard(
      id: id,
      type: type,
      position: LatLngPoint(latitude: lat, longitude: lng),
      confidence: confidence,
      status: status,
      uniqueDevices: uniqueDevices,
    );
  }

  group('AlertConfig', () {
    test('exposes expected default thresholds', () {
      const AlertConfig config = AlertConfig.defaults;
      expect(config.alertRadiusM, 200.0);
      expect(config.minSpeedKmh, 15.0);
      expect(config.maxHeadingDeltaDeg, 45.0);
      expect(config.cooldownDuration, const Duration(seconds: 30));
      expect(config.bannerDuration, const Duration(seconds: 4));
      expect(config.onlyConfirmedHazards, isTrue);
    });
  });

  group('ProximityAlert', () {
    test('redacts raw coordinates in toString', () {
      final Hazard hazard = makeHazard(
        id: 'h-redact',
        lat: 41.012345,
        lng: 29.067891,
      );
      final ProximityAlert alert = ProximityAlert(
        hazard: hazard,
        distanceMeters: 123.4,
        triggeredAt: DateTime.utc(2026, 4, 1, 10, 0, 0),
      );

      final String rendered = alert.toString();
      expect(rendered, contains('h-redact'));
      expect(rendered, contains('position: redacted'));
      expect(rendered, isNot(contains('41.012345')));
      expect(rendered, isNot(contains('29.067891')));
    });
  });

  group('ProximityAlertEngine', () {
    test('gates out stationary or slow speeds below minSpeedKmh', () {
      final ProximityAlertEngine engine = ProximityAlertEngine();
      // ~111 m north of baseLat.
      final Hazard northHazard = makeHazard(
        id: 'h-1',
        lat: baseLat + 0.001,
        lng: baseLng,
      );

      expect(
        engine.evaluate(
          position: makeFix(speedKmh: 0.0),
          hazards: <Hazard>[northHazard],
        ),
        isNull,
      );
      expect(
        engine.evaluate(
          position: makeFix(speedKmh: 14.9),
          hazards: <Hazard>[northHazard],
        ),
        isNull,
      );

      final ProximityAlert? atThreshold = engine.evaluate(
        position: makeFix(speedKmh: 15.0),
        hazards: <Hazard>[northHazard],
      );
      expect(atThreshold, isNotNull);
      expect(atThreshold!.hazard.id, 'h-1');
    });

    test('ignores invalid GPS fixes', () {
      final ProximityAlertEngine engine = ProximityAlertEngine();
      final Hazard northHazard = makeHazard(
        id: 'h-1',
        lat: baseLat + 0.001,
        lng: baseLng,
      );

      expect(
        engine.evaluate(
          position: makeFix(lat: double.nan, speedKmh: 50.0),
          hazards: <Hazard>[northHazard],
        ),
        isNull,
      );
    });

    test('enforces alertRadiusM distance gate', () {
      final ProximityAlertEngine engine = ProximityAlertEngine();
      // ~150 m north (~0.00135° lat) vs ~250 m north (~0.00225° lat).
      final Hazard withinRadius = makeHazard(
        id: 'h-near',
        lat: baseLat + 0.00135,
        lng: baseLng,
      );
      final Hazard outsideRadius = makeHazard(
        id: 'h-far',
        lat: baseLat + 0.00225,
        lng: baseLng,
      );

      expect(
        engine.evaluate(position: makeFix(), hazards: <Hazard>[outsideRadius]),
        isNull,
      );

      final ProximityAlert? alert = engine.evaluate(
        position: makeFix(),
        hazards: <Hazard>[withinRadius],
      );
      expect(alert, isNotNull);
      expect(alert!.hazard.id, 'h-near');
      expect(alert.distanceMeters, closeTo(150.0, 5.0));
    });

    test('suppresses unconfirmed and possiblyFixed hazards by default', () {
      final ProximityAlertEngine engine = ProximityAlertEngine();
      final Hazard unconfirmed = makeHazard(
        id: 'h-unconfirmed',
        lat: baseLat + 0.0008,
        lng: baseLng,
        status: HazardStatus.unconfirmed,
        uniqueDevices: 2,
      );
      final Hazard possiblyFixed = makeHazard(
        id: 'h-fixed',
        lat: baseLat + 0.0009,
        lng: baseLng,
        status: HazardStatus.possiblyFixed,
      );
      final Hazard confirmed = makeHazard(
        id: 'h-active',
        lat: baseLat + 0.0012,
        lng: baseLng,
        status: HazardStatus.active,
      );

      expect(
        engine.evaluate(
          position: makeFix(),
          hazards: <Hazard>[unconfirmed, possiblyFixed],
        ),
        isNull,
      );

      final ProximityAlert? alert = engine.evaluate(
        position: makeFix(),
        hazards: <Hazard>[unconfirmed, possiblyFixed, confirmed],
      );
      expect(alert, isNotNull);
      expect(alert!.hazard.id, 'h-active');
    });

    test('filters hazards outside forward heading cone (±45°)', () {
      final ProximityAlertEngine engine = ProximityAlertEngine();
      // Directly north (~111 m, bearing 0°).
      final Hazard aheadNorth = makeHazard(
        id: 'h-north',
        lat: baseLat + 0.001,
        lng: baseLng,
      );
      // ~30° east of north (~115 m, within ±45° when heading 0°).
      final Hazard aheadNortheast = makeHazard(
        id: 'h-ne',
        lat: baseLat + 0.0009,
        lng: baseLng + 0.00065,
      );
      // Directly east (~100 m, bearing 90° — outside ±45° when heading 0°).
      final Hazard sideEast = makeHazard(
        id: 'h-east',
        lat: baseLat,
        lng: baseLng + 0.0012,
      );
      // Directly south (~111 m, bearing 180° — behind driver when heading 0°).
      final Hazard behindSouth = makeHazard(
        id: 'h-south',
        lat: baseLat - 0.001,
        lng: baseLng,
      );

      // Driving north (0°): east and south are ignored.
      expect(
        engine.evaluate(
          position: makeFix(),
          hazards: <Hazard>[sideEast, behindSouth],
          headingDeg: 0.0,
        ),
        isNull,
      );

      // Driving north (0°): northeast (~29°) triggers.
      final ProximityAlert? neAlert = engine.evaluate(
        position: makeFix(),
        hazards: <Hazard>[aheadNortheast],
        headingDeg: 0.0,
      );
      expect(neAlert, isNotNull);
      expect(neAlert!.hazard.id, 'h-ne');

      // Wrap-around across 0°/360°: heading 350° with hazard due north (0°, Δ=10°).
      final ProximityAlert? wrapAlert = engine.evaluate(
        position: makeFix(),
        hazards: <Hazard>[aheadNorth],
        headingDeg: 350.0,
      );
      expect(wrapAlert, isNotNull);
      expect(wrapAlert!.hazard.id, 'h-north');

      // Driving east (90°): east hazard now triggers.
      final ProximityAlert? eastAlert = engine.evaluate(
        position: makeFix(),
        hazards: <Hazard>[sideEast],
        headingDeg: 90.0,
      );
      expect(eastAlert, isNotNull);
      expect(eastAlert!.hazard.id, 'h-east');
    });

    test('triggers without heading filter when headingDeg is null', () {
      final ProximityAlertEngine engine = ProximityAlertEngine();
      final Hazard behindSouth = makeHazard(
        id: 'h-south',
        lat: baseLat - 0.001,
        lng: baseLng,
      );

      final ProximityAlert? alert = engine.evaluate(
        position: makeFix(),
        hazards: <Hazard>[behindSouth],
      );
      expect(alert, isNotNull);
      expect(alert!.hazard.id, 'h-south');
    });

    test('picks the closest eligible hazard', () {
      final ProximityAlertEngine engine = ProximityAlertEngine();
      final Hazard farther = makeHazard(
        id: 'h-160m',
        lat: baseLat + 0.00145,
        lng: baseLng,
      );
      final Hazard closer = makeHazard(
        id: 'h-75m',
        lat: baseLat + 0.00068,
        lng: baseLng,
        type: HazardType.bump,
      );

      final ProximityAlert? alert = engine.evaluate(
        position: makeFix(),
        hazards: <Hazard>[farther, closer],
        headingDeg: 0.0,
      );
      expect(alert, isNotNull);
      expect(alert!.hazard.id, 'h-75m');
      expect(alert.hazard.type, HazardType.bump);
    });

    test('suppresses repeat alerts for same hazard id for 30 s cooldown', () {
      final ProximityAlertEngine engine = ProximityAlertEngine();
      final DateTime t0 = DateTime.utc(2026, 4, 1, 10, 0, 0);
      final Hazard hazardA = makeHazard(
        id: 'h-a',
        lat: baseLat + 0.0008,
        lng: baseLng,
      );
      final Hazard hazardB = makeHazard(
        id: 'h-b',
        lat: baseLat + 0.0012,
        lng: baseLng,
      );

      // First trigger on h-a at t0.
      final ProximityAlert? first = engine.evaluate(
        position: makeFix(timestamp: t0),
        hazards: <Hazard>[hazardA, hazardB],
      );
      expect(first?.hazard.id, 'h-a');

      // At t0 + 10 s: h-a is in cooldown, so h-b triggers instead.
      final ProximityAlert? second = engine.evaluate(
        position: makeFix(timestamp: t0.add(const Duration(seconds: 10))),
        hazards: <Hazard>[hazardA, hazardB],
      );
      expect(second?.hazard.id, 'h-b');

      // At t0 + 29 s: both h-a (29 s) and h-b (19 s) are still in cooldown.
      expect(
        engine.evaluate(
          position: makeFix(timestamp: t0.add(const Duration(seconds: 29))),
          hazards: <Hazard>[hazardA, hazardB],
        ),
        isNull,
      );

      // At t0 + 30 s: h-a cooldown has expired and triggers again.
      final ProximityAlert? afterCooldown = engine.evaluate(
        position: makeFix(timestamp: t0.add(const Duration(seconds: 30))),
        hazards: <Hazard>[hazardA, hazardB],
      );
      expect(afterCooldown?.hazard.id, 'h-a');

      // reset() clears cooldown immediately.
      engine.reset();
      final ProximityAlert? afterReset = engine.evaluate(
        position: makeFix(timestamp: t0.add(const Duration(seconds: 31))),
        hazards: <Hazard>[hazardA],
      );
      expect(afterReset?.hazard.id, 'h-a');
    });

    test('angularDifferenceDegrees handles 0/360 wrap-around accurately', () {
      expect(ProximityAlertEngine.angularDifferenceDegrees(0, 0), 0.0);
      expect(ProximityAlertEngine.angularDifferenceDegrees(350, 10), 20.0);
      expect(ProximityAlertEngine.angularDifferenceDegrees(10, 350), 20.0);
      expect(ProximityAlertEngine.angularDifferenceDegrees(90, 270), 180.0);
      expect(ProximityAlertEngine.angularDifferenceDegrees(45, 90), 45.0);
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/features/hazards/domain/geo_bounds.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_cache.dart';
import 'package:yolgoz/features/hazards/domain/hazard_severity.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

void main() {
  group('Hazard entity', () {
    test('supports value equality and redacts coordinates in toString', () {
      const Hazard a = Hazard(
        id: 'hazard-1',
        type: HazardType.pothole,
        position: LatLngPoint(latitude: 41.0082, longitude: 28.9784),
        confidence: 0.8,
        status: HazardStatus.active,
      );
      const Hazard b = Hazard(
        id: 'hazard-1',
        type: HazardType.pothole,
        position: LatLngPoint(latitude: 41.0082, longitude: 28.9784),
        confidence: 0.8,
        status: HazardStatus.active,
      );
      const Hazard c = Hazard(
        id: 'hazard-2',
        type: HazardType.bump,
        position: LatLngPoint(latitude: 39.9334, longitude: 32.8597),
        confidence: 0.4,
        status: HazardStatus.possiblyFixed,
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));

      final String rendered = a.toString();
      expect(rendered, isNot(contains('41.0082')));
      expect(rendered, isNot(contains('28.9784')));
      expect(rendered, contains('hazard-1'));
      expect(rendered, contains('uniqueDevices: 1'));
    });

    test('tracks uniqueDevices, confirmationTarget, and isConfirmed lifecycle helper', () {
      const LatLngPoint point = LatLngPoint(
        latitude: 41.0082,
        longitude: 28.9784,
      );
      const Hazard unconfirmed = Hazard(
        id: 'h-unconfirmed',
        type: HazardType.pothole,
        position: point,
        confidence: 0.4,
        status: HazardStatus.unconfirmed,
        uniqueDevices: 3,
      );
      const Hazard unconfirmedDifferentCount = Hazard(
        id: 'h-unconfirmed',
        type: HazardType.pothole,
        position: point,
        confidence: 0.4,
        status: HazardStatus.unconfirmed,
        uniqueDevices: 4,
      );
      const Hazard confirmed = Hazard(
        id: 'h-active',
        type: HazardType.bump,
        position: point,
        confidence: 0.9,
        status: HazardStatus.active,
        uniqueDevices: 5,
      );
      const Hazard fixed = Hazard(
        id: 'h-fixed',
        type: HazardType.pothole,
        position: point,
        confidence: 0.3,
        status: HazardStatus.possiblyFixed,
      );

      expect(Hazard.confirmationTarget, 5);
      expect(unconfirmed.uniqueDevices, 3);
      expect(fixed.uniqueDevices, 1);
      expect(unconfirmed.isConfirmed, isFalse);
      expect(confirmed.isConfirmed, isTrue);
      expect(fixed.isConfirmed, isFalse);
      expect(unconfirmed, isNot(equals(unconfirmedDifferentCount)));
    });

    test(
      'includes maxMagnitude in equality, hashCode, and derived severity',
      () {
        const LatLngPoint point = LatLngPoint(
          latitude: 41.0082,
          longitude: 28.9784,
        );
        const Hazard withoutMagnitude = Hazard(
          id: 'h-sev',
          type: HazardType.pothole,
          position: point,
          confidence: 0.85,
          status: HazardStatus.active,
        );
        const Hazard mildByMagnitude = Hazard(
          id: 'h-sev',
          type: HazardType.pothole,
          position: point,
          confidence: 0.85,
          status: HazardStatus.active,
          maxMagnitude: 7.5,
        );
        const Hazard mildByMagnitudeCopy = Hazard(
          id: 'h-sev',
          type: HazardType.pothole,
          position: point,
          confidence: 0.85,
          status: HazardStatus.active,
          maxMagnitude: 7.5,
        );

        expect(withoutMagnitude.maxMagnitude, isNull);
        expect(withoutMagnitude.severity, HazardSeverity.severe);
        expect(mildByMagnitude.severity, HazardSeverity.mild);
        expect(mildByMagnitude, equals(mildByMagnitudeCopy));
        expect(mildByMagnitude.hashCode, equals(mildByMagnitudeCopy.hashCode));
        expect(mildByMagnitude, isNot(equals(withoutMagnitude)));
        expect(mildByMagnitude.toString(), isNot(contains('41.0082')));
        expect(mildByMagnitude.toString(), isNot(contains('28.9784')));
      },
    );
  });

  group('GeoBounds', () {
    test('computes visible radius from bounds when below 10 km cap', () {
      const LatLngPoint center = LatLngPoint(
        latitude: 41.0082,
        longitude: 28.9784,
      );
      const GeoBounds tightBounds = GeoBounds(
        southwest: LatLngPoint(latitude: 41.0000, longitude: 28.9680),
        northeast: LatLngPoint(latitude: 41.0164, longitude: 28.9888),
      );

      final double radius = tightBounds.radiusFromCenter(center);

      expect(radius, greaterThan(1000.0));
      expect(radius, lessThan(2000.0));
    });

    test('caps computed radius at 10 km', () {
      const LatLngPoint center = LatLngPoint(
        latitude: 41.0082,
        longitude: 28.9784,
      );
      const GeoBounds wideBounds = GeoBounds(
        southwest: LatLngPoint(latitude: 40.7000, longitude: 28.6000),
        northeast: LatLngPoint(latitude: 41.3000, longitude: 29.3500),
      );

      final double radius = wideBounds.radiusFromCenter(center);

      expect(radius, equals(10000.0));
    });

    test('falls back to default radius when bounds collapse to a point', () {
      const LatLngPoint center = LatLngPoint(
        latitude: 41.0082,
        longitude: 28.9784,
      );
      const GeoBounds zeroBounds = GeoBounds(
        southwest: center,
        northeast: center,
      );

      expect(
        zeroBounds.radiusFromCenter(center),
        equals(HazardQueryConstants.defaultFallbackRadiusM),
      );
    });
  });

  group('HazardMemoryCache', () {
    const LatLngPoint istanbul = LatLngPoint(
      latitude: 41.0082,
      longitude: 28.9784,
    );
    const List<Hazard> sampleHazards = <Hazard>[
      Hazard(
        id: 'h-1',
        type: HazardType.pothole,
        position: istanbul,
        confidence: 0.6,
        status: HazardStatus.active,
      ),
    ];

    test('hits cache for nearby centers within ~500 m and before 60 s', () {
      final HazardMemoryCache cache = HazardMemoryCache();
      final DateTime t0 = DateTime.utc(2026, 12, 9, 10, 0, 0);

      cache.put(
        center: istanbul,
        radiusM: 1500.0,
        hazards: sampleHazards,
        now: t0,
      );

      // ~45 m north-east -> same 500 m spatial bucket.
      const LatLngPoint nearby = LatLngPoint(
        latitude: 41.0085,
        longitude: 28.9787,
      );
      final List<Hazard>? hit = cache.get(
        center: nearby,
        radiusM: 1550.0,
        now: t0.add(const Duration(seconds: 59)),
      );

      expect(hit, equals(sampleHazards));
    });

    test('misses cache when center moves further than 500 m', () {
      final HazardMemoryCache cache = HazardMemoryCache();
      final DateTime t0 = DateTime.utc(2026, 12, 9, 10, 0, 0);

      cache.put(
        center: istanbul,
        radiusM: 1500.0,
        hazards: sampleHazards,
        now: t0,
      );

      // ~1.1 km north.
      const LatLngPoint farPoint = LatLngPoint(
        latitude: 41.0182,
        longitude: 28.9784,
      );
      final List<Hazard>? miss = cache.get(
        center: farPoint,
        radiusM: 1500.0,
        now: t0.add(const Duration(seconds: 10)),
      );

      expect(miss, isNull);
    });

    test('expires cached entry at 60 s TTL', () {
      final HazardMemoryCache cache = HazardMemoryCache();
      final DateTime t0 = DateTime.utc(2026, 12, 9, 10, 0, 0);

      cache.put(
        center: istanbul,
        radiusM: 1500.0,
        hazards: sampleHazards,
        now: t0,
      );

      final List<Hazard>? expired = cache.get(
        center: istanbul,
        radiusM: 1500.0,
        now: t0.add(const Duration(seconds: 60)),
      );

      expect(expired, isNull);
      expect(cache.length, 0);
    });

    test('misses cache when zoomed out to a significantly larger radius', () {
      final HazardMemoryCache cache = HazardMemoryCache();
      final DateTime t0 = DateTime.utc(2026, 12, 9, 10, 0, 0);

      cache.put(
        center: istanbul,
        radiusM: 800.0,
        hazards: sampleHazards,
        now: t0,
      );

      final List<Hazard>? miss = cache.get(
        center: istanbul,
        radiusM: 4000.0,
        now: t0.add(const Duration(seconds: 10)),
      );

      expect(miss, isNull);
    });

    test('evicts oldest entry when maxEntries is exceeded', () {
      final HazardMemoryCache cache = HazardMemoryCache(maxEntries: 2);
      final DateTime t0 = DateTime.utc(2026, 12, 9, 10, 0, 0);

      const LatLngPoint p1 = LatLngPoint(latitude: 41.00, longitude: 28.90);
      const LatLngPoint p2 = LatLngPoint(latitude: 41.10, longitude: 28.90);
      const LatLngPoint p3 = LatLngPoint(latitude: 41.20, longitude: 28.90);

      cache.put(center: p1, radiusM: 1000, hazards: sampleHazards, now: t0);
      cache.put(center: p2, radiusM: 1000, hazards: sampleHazards, now: t0);
      cache.put(center: p3, radiusM: 1000, hazards: sampleHazards, now: t0);

      expect(cache.length, 2);
      expect(cache.get(center: p1, radiusM: 1000, now: t0), isNull);
      expect(cache.get(center: p2, radiusM: 1000, now: t0), isNotNull);
      expect(cache.get(center: p3, radiusM: 1000, now: t0), isNotNull);
    });

    test('HazardCacheKey.toString redacts coordinates', () {
      final HazardCacheKey key = HazardCacheKey.fromCenter(istanbul);
      expect(key.toString(), 'HazardCacheKey(redacted)');
    });
  });
}

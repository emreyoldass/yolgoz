import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_cluster.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

Hazard _hazard({
  required String id,
  required double lat,
  required double lng,
  HazardType type = HazardType.pothole,
  HazardStatus status = HazardStatus.active,
}) {
  return Hazard(
    id: id,
    type: type,
    position: LatLngPoint(latitude: lat, longitude: lng),
    confidence: 0.85,
    status: status,
    uniqueDevices: status == HazardStatus.active ? 5 : 2,
  );
}

void main() {
  group('HazardClusterer.cluster', () {
    test('returns empty list when given no hazards', () {
      expect(HazardClusterer.cluster(const <Hazard>[], zoom: 12.0), isEmpty);
    });

    test('passes hazards through individually at zoom >= 14.0', () {
      final List<Hazard> hazards = <Hazard>[
        _hazard(id: 'h-1', lat: 41.0081, lng: 28.9781),
        _hazard(id: 'h-2', lat: 41.0082, lng: 28.9782),
        _hazard(id: 'h-3', lat: 41.0083, lng: 28.9783),
      ];

      for (final double zoom in <double>[
        14.0,
        15.5,
        18.0,
        double.nan,
        double.infinity,
      ]) {
        final List<HazardCluster> clusters = HazardClusterer.cluster(
          hazards,
          zoom: zoom,
        );
        expect(clusters.length, hazards.length);
        for (int i = 0; i < hazards.length; i++) {
          expect(clusters[i].isSingle, isTrue);
          expect(clusters[i].count, 1);
          expect(clusters[i].hazards.single, hazards[i]);
          expect(clusters[i].center, hazards[i].position);
        }
      }
    });

    test('groups nearby hazards at zoom 13 and computes arithmetic centroid', () {
      // Cell size at zoom 13 is 0.004 deg; [41.008, 41.012) x [28.976, 28.980).
      final Hazard h1 = _hazard(id: 'h-1', lat: 41.0082, lng: 28.9765);
      final Hazard h2 = _hazard(id: 'h-2', lat: 41.0092, lng: 28.9775);
      final Hazard h3 = _hazard(id: 'h-3', lat: 41.0102, lng: 28.9785);
      final Hazard isolated = _hazard(
        id: 'h-far',
        lat: 41.0500,
        lng: 29.0200,
        type: HazardType.bump,
      );

      final List<HazardCluster> clusters = HazardClusterer.cluster(<Hazard>[
        h1,
        h2,
        h3,
        isolated,
      ], zoom: 13.0);

      expect(clusters.length, 2);

      final HazardCluster dense = clusters.firstWhere(
        (HazardCluster c) => c.count == 3,
      );
      expect(dense.isSingle, isFalse);
      expect(dense.hazards, <Hazard>[h1, h2, h3]);
      expect(
        dense.center.latitude,
        closeTo((41.0082 + 41.0092 + 41.0102) / 3, 1e-9),
      );
      expect(
        dense.center.longitude,
        closeTo((28.9765 + 28.9775 + 28.9785) / 3, 1e-9),
      );

      final HazardCluster single = clusters.firstWhere(
        (HazardCluster c) => c.isSingle,
      );
      expect(single.count, 1);
      expect(single.hazards.single, isolated);
      expect(single.center, isolated.position);
    });

    test('uses larger grid cells at lower zooms (11-13) and preserves all hazards', () {
      expect(
        HazardClusterer.cellSizeDegrees(11.0),
        greaterThan(HazardClusterer.cellSizeDegrees(12.0)),
      );
      expect(
        HazardClusterer.cellSizeDegrees(12.0),
        greaterThan(HazardClusterer.cellSizeDegrees(13.0)),
      );

      // Two hazards separated by ~0.006 deg: separate cells at zoom 13 (0.004),
      // merged into one cell at zoom 11 (0.016).
      final Hazard a = _hazard(id: 'a', lat: 41.0010, lng: 28.9610);
      final Hazard b = _hazard(id: 'b', lat: 41.0070, lng: 28.9670);
      final Hazard c = _hazard(id: 'c', lat: 41.0075, lng: 28.9675);

      final List<HazardCluster> z13 = HazardClusterer.cluster(<Hazard>[
        a,
        b,
        c,
      ], zoom: 13.0);
      expect(z13.length, 2);

      final List<HazardCluster> z11 = HazardClusterer.cluster(<Hazard>[
        a,
        b,
        c,
      ], zoom: 11.0);
      expect(z11.length, 1);
      expect(z11.single.count, 3);

      final Set<String> preservedIds = <String>{
        for (final HazardCluster cluster in z11)
          for (final Hazard h in cluster.hazards) h.id,
      };
      expect(preservedIds, <String>{'a', 'b', 'c'});
    });
  });

  group('HazardCluster', () {
    test('dominantType picks majority and breaks ties in favor of pothole', () {
      final Hazard p1 = _hazard(
        id: 'p1',
        lat: 41.0,
        lng: 29.0,
        type: HazardType.pothole,
      );
      final Hazard b1 = _hazard(
        id: 'b1',
        lat: 41.0,
        lng: 29.0,
        type: HazardType.bump,
      );
      final Hazard b2 = _hazard(
        id: 'b2',
        lat: 41.0,
        lng: 29.0,
        type: HazardType.bump,
      );

      final HazardCluster tie = HazardCluster(
        center: const LatLngPoint(latitude: 41.0, longitude: 29.0),
        hazards: <Hazard>[p1, b1],
      );
      expect(tie.dominantType, HazardType.pothole);

      final HazardCluster bumpsWin = HazardCluster(
        center: const LatLngPoint(latitude: 41.0, longitude: 29.0),
        hazards: <Hazard>[p1, b1, b2],
      );
      expect(bumpsWin.dominantType, HazardType.bump);
    });

    test('hasActive reflects whether any hazard is active', () {
      final Hazard unconfirmed = _hazard(
        id: 'u1',
        lat: 41.0,
        lng: 29.0,
        status: HazardStatus.unconfirmed,
      );
      final Hazard possiblyFixed = _hazard(
        id: 'f1',
        lat: 41.0,
        lng: 29.0,
        status: HazardStatus.possiblyFixed,
      );
      final Hazard active = _hazard(
        id: 'a1',
        lat: 41.0,
        lng: 29.0,
        status: HazardStatus.active,
      );

      final HazardCluster passiveCluster = HazardCluster(
        center: const LatLngPoint(latitude: 41.0, longitude: 29.0),
        hazards: <Hazard>[unconfirmed, possiblyFixed],
      );
      expect(passiveCluster.hasActive, isFalse);

      final HazardCluster mixedCluster = HazardCluster(
        center: const LatLngPoint(latitude: 41.0, longitude: 29.0),
        hazards: <Hazard>[unconfirmed, active],
      );
      expect(mixedCluster.hasActive, isTrue);
    });

    test('toString redacts coordinates and hazards list is unmodifiable', () {
      final Hazard h = _hazard(id: 'h-1', lat: 41.123456, lng: 28.654321);
      final HazardCluster cluster = HazardCluster(
        center: h.position,
        hazards: <Hazard>[h],
      );

      final String text = cluster.toString();
      expect(text, contains('count: 1'));
      expect(text, contains('LatLngPoint(redacted)'));
      expect(text, isNot(contains('41.123456')));
      expect(text, isNot(contains('28.654321')));

      expect(() => cluster.hazards.add(h), throwsUnsupportedError);
    });

    test('supports value equality and hashCode', () {
      final Hazard h1 = _hazard(id: 'h-1', lat: 41.0, lng: 29.0);
      final Hazard h2 = _hazard(id: 'h-2', lat: 41.001, lng: 29.001);
      final HazardCluster c1 = HazardCluster(
        center: const LatLngPoint(latitude: 41.0005, longitude: 29.0005),
        hazards: <Hazard>[h1, h2],
      );
      final HazardCluster c2 = HazardCluster(
        center: const LatLngPoint(latitude: 41.0005, longitude: 29.0005),
        hazards: <Hazard>[h1, h2],
      );

      expect(c1, equals(c2));
      expect(c1.hashCode, equals(c2.hashCode));
    });
  });
}

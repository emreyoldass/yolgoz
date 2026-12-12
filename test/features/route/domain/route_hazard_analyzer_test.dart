import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/features/hazards/domain/geo_bounds.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';
import 'package:yolgoz/features/route/domain/place_suggestion.dart';
import 'package:yolgoz/features/route/domain/route_hazard_analyzer.dart';
import 'package:yolgoz/features/route/domain/route_hazard_summary.dart';
import 'package:yolgoz/features/route/domain/route_path.dart';

void main() {
  const RouteHazardAnalyzer analyzer = RouteHazardAnalyzer();

  group('route domain models', () {
    test('redacts coordinates in toString()', () {
      const PlaceSuggestion suggestion = PlaceSuggestion(
        label: 'Kadıköy, İstanbul',
        position: LatLngPoint(latitude: 40.9901, longitude: 29.0291),
      );
      expect(suggestion.toString(), isNot(contains('40.9901')));
      expect(suggestion.toString(), isNot(contains('29.0291')));
      expect(suggestion.toString(), contains('redacted'));

      final RoutePath route = RoutePath(
        points: const <LatLngPoint>[
          LatLngPoint(latitude: 41.0082, longitude: 28.9784),
          LatLngPoint(latitude: 41.0200, longitude: 28.9900),
        ],
        distanceKm: 2.4,
        durationMinutes: 6.5,
      );
      expect(route.toString(), isNot(contains('41.0082')));
      expect(route.toString(), isNot(contains('28.9784')));
      expect(route.toString(), contains('redacted'));
    });
  });

  group('RouteHazardAnalyzer.distancePointToSegmentMeters', () {
    test(
      'measures perpendicular distance accurately inside and outside 35 m',
      () {
        // North-south segment at lat 41.0000 -> 41.0100 along lng 29.0000.
        const LatLngPoint start = LatLngPoint(
          latitude: 41.0000,
          longitude: 29.0,
        );
        const LatLngPoint end = LatLngPoint(latitude: 41.0100, longitude: 29.0);

        // At lat 41.005, 1 degree longitude ~= 83,920 m.
        // 0.00024 deg ~= 20 m east of segment midpoint.
        const LatLngPoint nearPoint = LatLngPoint(
          latitude: 41.0050,
          longitude: 29.00024,
        );
        // 0.00060 deg ~= 50 m east of segment midpoint.
        const LatLngPoint farPoint = LatLngPoint(
          latitude: 41.0050,
          longitude: 29.00060,
        );

        final double nearMeters = analyzer.distancePointToSegmentMeters(
          nearPoint,
          start,
          end,
        );
        final double farMeters = analyzer.distancePointToSegmentMeters(
          farPoint,
          start,
          end,
        );

        expect(nearMeters, inInclusiveRange(18.0, 22.0));
        expect(farMeters, inInclusiveRange(48.0, 53.0));
      },
    );

    test(
      'clamps projection to segment endpoints and handles zero-length segment',
      () {
        const LatLngPoint start = LatLngPoint(
          latitude: 41.0000,
          longitude: 29.0,
        );
        const LatLngPoint end = LatLngPoint(latitude: 41.0050, longitude: 29.0);

        // 0.0005 deg south of start (~55.6 m).
        const LatLngPoint southOfStart = LatLngPoint(
          latitude: 40.9995,
          longitude: 29.0,
        );

        final double dEndpoint = analyzer.distancePointToSegmentMeters(
          southOfStart,
          start,
          end,
        );
        expect(
          dEndpoint,
          closeTo(haversineDistanceMeters(southOfStart, start), 0.1),
        );

        final double dDegenerate = analyzer.distancePointToSegmentMeters(
          southOfStart,
          start,
          start,
        );
        expect(
          dDegenerate,
          closeTo(haversineDistanceMeters(southOfStart, start), 0.1),
        );
      },
    );
  });

  group('RouteHazardAnalyzer.findHazardsAlongRoute', () {
    test('counts potholes, bumps, confirmed, unconfirmed, and severe hazards within 35 m', () {
      final RoutePath route = RoutePath(
        points: const <LatLngPoint>[
          LatLngPoint(latitude: 41.0000, longitude: 29.0000),
          LatLngPoint(latitude: 41.0100, longitude: 29.0000),
          LatLngPoint(latitude: 41.0100, longitude: 29.0100),
        ],
        distanceKm: 1.95,
        durationMinutes: 4.2,
      );

      const Hazard potholeSevereActive = Hazard(
        id: 'h-1',
        type: HazardType.pothole,
        position: LatLngPoint(latitude: 41.0050, longitude: 29.0002), // ~17 m
        confidence: 0.9,
        status: HazardStatus.active,
        uniqueDevices: 6,
        maxMagnitude: 15.5, // severe
      );
      const Hazard potholeUnconfirmed = Hazard(
        id: 'h-2',
        type: HazardType.pothole,
        position: LatLngPoint(latitude: 41.0101, longitude: 29.0050), // ~11 m
        confidence: 0.5,
        status: HazardStatus.unconfirmed,
        uniqueDevices: 2,
        maxMagnitude: 10.0, // moderate
      );
      const Hazard bumpActiveMild = Hazard(
        id: 'h-3',
        type: HazardType.bump,
        position: LatLngPoint(latitude: 41.0020, longitude: 28.9999), // ~8 m
        confidence: 0.7,
        status: HazardStatus.active,
        uniqueDevices: 5,
        maxMagnitude: 7.0, // mild
      );
      const Hazard outsideCorridor = Hazard(
        id: 'h-4',
        type: HazardType.pothole,
        position: LatLngPoint(latitude: 41.0050, longitude: 29.0008), // ~67 m
        confidence: 0.95,
        status: HazardStatus.active,
        uniqueDevices: 9,
        maxMagnitude: 18.0,
      );

      final RouteHazardSummary summary = analyzer.findHazardsAlongRoute(
        route,
        const <Hazard>[
          potholeSevereActive,
          potholeSevereActive, // duplicate id must be ignored
          potholeUnconfirmed,
          bumpActiveMild,
          outsideCorridor,
        ],
      );

      expect(summary.totalCount, 3);
      expect(summary.potholeCount, 2);
      expect(summary.bumpCount, 1);
      expect(summary.confirmedCount, 2);
      expect(summary.unconfirmedCount, 1);
      expect(summary.severeCount, 1);
      expect(summary.hazardsAlongRoute.map((Hazard h) => h.id), <String>[
        'h-1',
        'h-2',
        'h-3',
      ]);
    });

    test('returns empty summary for empty route or empty hazards', () {
      final RoutePath emptyRoute = RoutePath(
        points: const <LatLngPoint>[],
        distanceKm: 0,
        durationMinutes: 0,
      );

      final RouteHazardSummary summary = analyzer.findHazardsAlongRoute(
        emptyRoute,
        const <Hazard>[],
      );
      expect(summary.totalCount, 0);
      expect(summary.potholeCount, 0);
      expect(summary.bumpCount, 0);
    });
  });

  group('RouteHazardAnalyzer.computeHazardQueryCircles', () {
    test('returns single bounded circle for a city route within 10 km', () {
      final RoutePath shortRoute = RoutePath(
        points: const <LatLngPoint>[
          LatLngPoint(latitude: 41.0000, longitude: 29.0000),
          LatLngPoint(latitude: 41.0200, longitude: 29.0200),
        ],
        distanceKm: 3.0,
        durationMinutes: 7.0,
      );

      final List<RouteHazardQueryCircle> circles = analyzer
          .computeHazardQueryCircles(shortRoute);

      expect(circles, hasLength(1));
      expect(
        circles.first.radiusM,
        lessThanOrEqualTo(HazardQueryConstants.maxFetchRadiusM),
      );
      expect(circles.first.radiusM, greaterThan(1000.0));
      expect(circles.first.toString(), contains('redacted'));
    });

    test(
      'samples capped query circles for long routes exceeding 10 km radius',
      () {
        // ~35 km straight line north.
        final List<LatLngPoint> points = List<LatLngPoint>.generate(
          20,
          (int i) =>
              LatLngPoint(latitude: 41.0000 + i * 0.018, longitude: 29.0000),
        );
        final RoutePath longRoute = RoutePath(
          points: points,
          distanceKm: 38.0,
          durationMinutes: 42.0,
        );

        final List<RouteHazardQueryCircle> circles = analyzer
            .computeHazardQueryCircles(longRoute);

        expect(circles.length, RouteHazardAnalyzer.maxQueryCircles);
        for (final RouteHazardQueryCircle circle in circles) {
          expect(circle.radiusM, HazardQueryConstants.maxFetchRadiusM);
        }
      },
    );
  });
}

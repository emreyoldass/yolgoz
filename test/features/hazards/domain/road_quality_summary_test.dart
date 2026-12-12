import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/hazards/domain/road_quality_summary.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

void main() {
  const LatLngPoint origin = LatLngPoint(latitude: 41.0082, longitude: 28.9784);

  Hazard makeHazard({
    required String id,
    HazardType type = HazardType.pothole,
    HazardStatus status = HazardStatus.active,
    double confidence = 0.6,
    double? maxMagnitude,
  }) {
    return Hazard(
      id: id,
      type: type,
      position: origin,
      confidence: confidence,
      status: status,
      uniqueDevices: status == HazardStatus.active ? 5 : 2,
      maxMagnitude: maxMagnitude,
    );
  }

  group('RoadQualityGrade.fromScore', () {
    test('maps score thresholds deterministically', () {
      expect(RoadQualityGrade.fromScore(100), RoadQualityGrade.good);
      expect(RoadQualityGrade.fromScore(80), RoadQualityGrade.good);
      expect(RoadQualityGrade.fromScore(79), RoadQualityGrade.fair);
      expect(RoadQualityGrade.fromScore(50), RoadQualityGrade.fair);
      expect(RoadQualityGrade.fromScore(49), RoadQualityGrade.poor);
      expect(RoadQualityGrade.fromScore(0), RoadQualityGrade.poor);
    });
  });

  group('AreaRoadQualitySummary.fromHazards', () {
    test('returns perfect score and zero counts for empty list', () {
      final AreaRoadQualitySummary summary = AreaRoadQualitySummary.fromHazards(
        const <Hazard>[],
      );

      expect(summary.isEmpty, isTrue);
      expect(summary.isNotEmpty, isFalse);
      expect(summary.totalCount, 0);
      expect(summary.potholeCount, 0);
      expect(summary.bumpCount, 0);
      expect(summary.confirmedCount, 0);
      expect(summary.unconfirmedCount, 0);
      expect(summary.severeCount, 0);
      expect(summary.score, 100);
      expect(summary.grade, RoadQualityGrade.good);
    });

    test('counts types, statuses, and severe hazards accurately', () {
      final List<Hazard> hazards = <Hazard>[
        makeHazard(
          id: 'p-1',
          type: HazardType.pothole,
          status: HazardStatus.active,
          maxMagnitude: 16.0, // severe
        ),
        makeHazard(
          id: 'p-2',
          type: HazardType.pothole,
          status: HazardStatus.unconfirmed,
          confidence: 0.9, // severe via confidence
        ),
        makeHazard(
          id: 'b-1',
          type: HazardType.bump,
          status: HazardStatus.active,
          maxMagnitude: 10.0, // moderate
        ),
        makeHazard(
          id: 'b-2',
          type: HazardType.bump,
          status: HazardStatus.possiblyFixed,
          confidence: 0.2, // mild
        ),
      ];

      final AreaRoadQualitySummary summary = AreaRoadQualitySummary.fromHazards(
        hazards,
      );

      expect(summary.isEmpty, isFalse);
      expect(summary.isNotEmpty, isTrue);
      expect(summary.totalCount, 4);
      expect(summary.potholeCount, 2);
      expect(summary.bumpCount, 2);
      expect(summary.confirmedCount, 2);
      expect(summary.unconfirmedCount, 1);
      expect(summary.severeCount, 2);
    });

    test('penalizes confirmed, severe, and pothole hazards more heavily', () {
      final AreaRoadQualitySummary confirmedPothole =
          AreaRoadQualitySummary.fromHazards(<Hazard>[
            makeHazard(
              id: '1',
              type: HazardType.pothole,
              status: HazardStatus.active,
              maxMagnitude: 10.0,
            ),
          ]);
      final AreaRoadQualitySummary unconfirmedPothole =
          AreaRoadQualitySummary.fromHazards(<Hazard>[
            makeHazard(
              id: '2',
              type: HazardType.pothole,
              status: HazardStatus.unconfirmed,
              maxMagnitude: 10.0,
            ),
          ]);
      final AreaRoadQualitySummary confirmedSeverePothole =
          AreaRoadQualitySummary.fromHazards(<Hazard>[
            makeHazard(
              id: '3',
              type: HazardType.pothole,
              status: HazardStatus.active,
              maxMagnitude: 15.0,
            ),
          ]);
      final AreaRoadQualitySummary confirmedBump =
          AreaRoadQualitySummary.fromHazards(<Hazard>[
            makeHazard(
              id: '4',
              type: HazardType.bump,
              status: HazardStatus.active,
              maxMagnitude: 10.0,
            ),
          ]);
      final AreaRoadQualitySummary possiblyFixedPothole =
          AreaRoadQualitySummary.fromHazards(<Hazard>[
            makeHazard(
              id: '5',
              type: HazardType.pothole,
              status: HazardStatus.possiblyFixed,
              maxMagnitude: 10.0,
            ),
          ]);

      expect(confirmedSeverePothole.score, lessThan(confirmedPothole.score));
      expect(confirmedPothole.score, lessThan(unconfirmedPothole.score));
      expect(confirmedPothole.score, lessThan(confirmedBump.score));
      expect(unconfirmedPothole.score, lessThan(possiblyFixedPothole.score));
    });

    test('produces good, fair, and poor grades across hazard densities', () {
      final AreaRoadQualitySummary good = AreaRoadQualitySummary.fromHazards(
        <Hazard>[
          makeHazard(
            id: 'g-1',
            type: HazardType.bump,
            status: HazardStatus.unconfirmed,
            confidence: 0.3,
          ),
        ],
      );
      expect(good.score, greaterThanOrEqualTo(80));
      expect(good.grade, RoadQualityGrade.good);

      final AreaRoadQualitySummary fair = AreaRoadQualitySummary.fromHazards(
        List<Hazard>.generate(
          4,
          (int i) => makeHazard(
            id: 'f-$i',
            type: HazardType.pothole,
            status: HazardStatus.active,
            maxMagnitude: 11.0,
          ),
        ),
      );
      expect(fair.score, inInclusiveRange(50, 79));
      expect(fair.grade, RoadQualityGrade.fair);

      final AreaRoadQualitySummary poor = AreaRoadQualitySummary.fromHazards(
        List<Hazard>.generate(
          6,
          (int i) => makeHazard(
            id: 'p-$i',
            type: HazardType.pothole,
            status: HazardStatus.active,
            maxMagnitude: 16.0,
          ),
        ),
      );
      expect(poor.score, lessThan(50));
      expect(poor.grade, RoadQualityGrade.poor);
    });

    test('clamps score at 0 for extreme hazard counts', () {
      final List<Hazard> manySevere = List<Hazard>.generate(
        25,
        (int i) => makeHazard(
          id: 's-$i',
          type: HazardType.pothole,
          status: HazardStatus.active,
          maxMagnitude: 18.0,
        ),
      );

      final AreaRoadQualitySummary summary = AreaRoadQualitySummary.fromHazards(
        manySevere,
      );

      expect(summary.score, 0);
      expect(summary.grade, RoadQualityGrade.poor);
      expect(summary.severeCount, 25);
    });

    test('supports value equality, hashCode, and readable toString', () {
      final AreaRoadQualitySummary a = AreaRoadQualitySummary.fromHazards(
        const <Hazard>[],
      );
      final AreaRoadQualitySummary b = AreaRoadQualitySummary.fromHazards(
        const <Hazard>[],
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a.toString(), contains('score: 100'));
      expect(a.toString(), contains('RoadQualityGrade.good'));
    });
  });
}

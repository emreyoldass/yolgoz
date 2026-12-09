import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/features/detection/domain/classifier/hazard_classifier.dart';
import 'package:yolgoz/features/detection/domain/filters/vertical_accel_filter.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';

void main() {
  final DateTime t0 = DateTime.utc(2026, 12, 9, 10);
  const HazardWindowClassifier classifier = HazardWindowClassifier();

  FilteredAccelSample sample(int ms, double vertical, {double? norm}) {
    return FilteredAccelSample(
      verticalAccelMs2: vertical,
      linearNormMs2: norm ?? vertical.abs(),
      timestamp: t0.add(Duration(milliseconds: ms)),
    );
  }

  group('HazardWindowClassifier', () {
    test('classifies downward spike followed by rebound as pothole', () {
      final HazardClassification? result = classifier.classifyWindow(
        <FilteredAccelSample>[
          sample(0, 0.1),
          sample(40, -4.6),
          sample(100, 3.4),
          sample(160, 0.2),
        ],
      );
      expect(result, isNotNull);
      expect(result!.type, HazardType.pothole);
      expect(result.magnitude, closeTo(8.0, 1e-6));
    });

    test('classifies upward spike followed by drop as bump', () {
      final HazardClassification? result = classifier.classifyWindow(
        <FilteredAccelSample>[
          sample(0, 0.0),
          sample(40, 4.1),
          sample(120, -2.9),
          sample(180, 0.1),
        ],
      );
      expect(result, isNotNull);
      expect(result!.type, HazardType.bump);
      expect(result.magnitude, closeTo(7.0, 1e-6));
    });

    test('rejects sub-threshold road vibration', () {
      final HazardClassification? result = classifier.classifyWindow(
        <FilteredAccelSample>[
          sample(0, -1.5),
          sample(60, 1.4),
          sample(120, -0.8),
        ],
      );
      expect(result, isNull);
    });

    test('rejects extreme phone-drop handling shocks', () {
      final HazardClassification? result = classifier.classifyWindow(
        <FilteredAccelSample>[
          sample(0, -5.0, norm: 42.0),
          sample(60, 4.0, norm: 38.0),
        ],
      );
      expect(result, isNull);
    });

    test('rejects peaks separated by more than maxPeakOrderGap', () {
      final HazardClassification? result = classifier.classifyWindow(
        <FilteredAccelSample>[sample(0, -5.0), sample(800, 4.0)],
      );
      expect(result, isNull);
    });
  });
}

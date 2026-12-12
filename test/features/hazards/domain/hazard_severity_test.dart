import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/features/hazards/domain/hazard_severity.dart';

void main() {
  group('HazardSeverity.fromMetrics', () {
    test('classifies using maxMagnitude thresholds when valid', () {
      expect(
        HazardSeverity.fromMetrics(maxMagnitude: 0.0, confidence: 1.0),
        HazardSeverity.mild,
      );
      expect(
        HazardSeverity.fromMetrics(maxMagnitude: 8.99, confidence: 0.95),
        HazardSeverity.mild,
      );
      expect(
        HazardSeverity.fromMetrics(maxMagnitude: 9.0, confidence: 0.1),
        HazardSeverity.moderate,
      );
      expect(
        HazardSeverity.fromMetrics(maxMagnitude: 13.99, confidence: 0.99),
        HazardSeverity.moderate,
      );
      expect(
        HazardSeverity.fromMetrics(maxMagnitude: 14.0, confidence: 0.1),
        HazardSeverity.severe,
      );
      expect(
        HazardSeverity.fromMetrics(maxMagnitude: 22.5, confidence: 0.2),
        HazardSeverity.severe,
      );
    });

    test('falls back to confidence thresholds when maxMagnitude is null', () {
      expect(HazardSeverity.fromMetrics(confidence: 0.0), HazardSeverity.mild);
      expect(HazardSeverity.fromMetrics(confidence: 0.39), HazardSeverity.mild);
      expect(
        HazardSeverity.fromMetrics(confidence: 0.4),
        HazardSeverity.moderate,
      );
      expect(
        HazardSeverity.fromMetrics(confidence: 0.79),
        HazardSeverity.moderate,
      );
      expect(
        HazardSeverity.fromMetrics(confidence: 0.8),
        HazardSeverity.severe,
      );
      expect(
        HazardSeverity.fromMetrics(confidence: 1.0),
        HazardSeverity.severe,
      );
    });

    test(
      'falls back to confidence when maxMagnitude is negative or non-finite',
      () {
        expect(
          HazardSeverity.fromMetrics(maxMagnitude: -1.0, confidence: 0.85),
          HazardSeverity.severe,
        );
        expect(
          HazardSeverity.fromMetrics(maxMagnitude: double.nan, confidence: 0.5),
          HazardSeverity.moderate,
        );
        expect(
          HazardSeverity.fromMetrics(
            maxMagnitude: double.infinity,
            confidence: 0.2,
          ),
          HazardSeverity.mild,
        );
        expect(
          HazardSeverity.fromMetrics(
            maxMagnitude: double.negativeInfinity,
            confidence: 0.9,
          ),
          HazardSeverity.severe,
        );
      },
    );

    test('handles non-finite confidence safely as mild', () {
      expect(
        HazardSeverity.fromMetrics(confidence: double.nan),
        HazardSeverity.mild,
      );
      expect(
        HazardSeverity.fromMetrics(confidence: double.infinity),
        HazardSeverity.mild,
      );
    });
  });
}

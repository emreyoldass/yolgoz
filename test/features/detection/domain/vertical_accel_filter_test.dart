import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/features/detection/domain/accel_sample.dart';
import 'package:yolgoz/features/detection/domain/filters/vertical_accel_filter.dart';

void main() {
  final DateTime baseTime = DateTime.utc(2026, 12, 9, 10);

  group('VerticalAccelFilter', () {
    test('removes gravity at rest regardless of phone orientation', () {
      const double g = 9.81;
      final List<({double x, double y, double z})> orientations =
          <({double x, double y, double z})>[
            (x: 0.0, y: 0.0, z: g), // Flat face-up
            (x: 0.0, y: g, z: 0.0), // Upright portrait
            (x: g / math.sqrt2, y: 0.0, z: g / math.sqrt2), // 45-deg roll
            (x: -g / math.sqrt(3), y: g / math.sqrt(3), z: g / math.sqrt(3)),
          ];

      for (final (:double x, :double y, :double z) in orientations) {
        final VerticalAccelFilter filter = VerticalAccelFilter();
        FilteredAccelSample? last;
        for (int i = 0; i < 10; i++) {
          last = filter.apply(
            AccelSample(
              x: x,
              y: y,
              z: z,
              timestamp: baseTime.add(Duration(milliseconds: i * 20)),
            ),
          );
        }
        expect(last, isNotNull);
        expect(last!.verticalAccelMs2, closeTo(0.0, 1e-6));
        expect(last.linearNormMs2, closeTo(0.0, 1e-6));
      }
    });

    test('projects upward and downward shocks identically when tilted', () {
      final VerticalAccelFilter filter = VerticalAccelFilter();
      final double unit = 1.0 / math.sqrt2;
      final double gComp = 9.81 * unit;

      for (int i = 0; i < 10; i++) {
        filter.apply(
          AccelSample(
            x: 0.0,
            y: gComp,
            z: gComp,
            timestamp: baseTime.add(Duration(milliseconds: i * 20)),
          ),
        );
      }

      final FilteredAccelSample? downward = filter.apply(
        AccelSample(
          x: 0.0,
          y: gComp - 5.0 * unit,
          z: gComp - 5.0 * unit,
          timestamp: baseTime.add(const Duration(milliseconds: 200)),
        ),
      );
      expect(downward, isNotNull);
      expect(downward!.verticalAccelMs2, lessThan(-4.0));

      filter.reset();
      for (int i = 0; i < 10; i++) {
        filter.apply(
          AccelSample(
            x: 0.0,
            y: gComp,
            z: gComp,
            timestamp: baseTime.add(Duration(milliseconds: i * 20)),
          ),
        );
      }

      final FilteredAccelSample? upward = filter.apply(
        AccelSample(
          x: 0.0,
          y: gComp + 5.0 * unit,
          z: gComp + 5.0 * unit,
          timestamp: baseTime.add(const Duration(milliseconds: 200)),
        ),
      );
      expect(upward, isNotNull);
      expect(upward!.verticalAccelMs2, greaterThan(4.0));
    });

    test('returns null for non-finite or near-zero gravity samples', () {
      final VerticalAccelFilter filter = VerticalAccelFilter();
      expect(
        filter.apply(
          AccelSample(x: double.nan, y: 0.0, z: 9.81, timestamp: baseTime),
        ),
        isNull,
      );
      expect(
        filter.apply(AccelSample(x: 0.0, y: 0.0, z: 0.1, timestamp: baseTime)),
        isNull,
      );
    });
  });
}

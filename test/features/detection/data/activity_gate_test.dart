import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/features/detection/data/activity_gate.dart';
import 'package:yolgoz/features/detection/domain/gps_fix.dart';

GpsFix _fixAt(DateTime t, {required double speedKmh}) {
  return GpsFix(
    latitude: 39.9208,
    longitude: 32.8541,
    speedKmh: speedKmh,
    accuracyM: 5.0,
    timestamp: t,
  );
}

void main() {
  group('SpeedStationaryActivityGate', () {
    final DateTime t0 = DateTime.utc(2026, 12, 9, 10, 0, 0);

    test(
      'pauses after stationary idle window and resumes at minSpeedKmh',
      () async {
        final SpeedStationaryActivityGate gate = SpeedStationaryActivityGate(
          minSpeedKmh: 15.0,
          stationaryIdleWindow: const Duration(seconds: 10),
        );
        addTearDown(gate.dispose);

        final List<bool> transitions = <bool>[];
        gate.inVehicleStream.listen(transitions.add);

        expect(gate.isInVehicle, isTrue);

        // Moving: stays active.
        gate.evaluate(_fixAt(t0, speedKmh: 30.0));
        expect(gate.isInVehicle, isTrue);

        // Below threshold for 5 s (< 10 s window): still active.
        gate.evaluate(
          _fixAt(t0.add(const Duration(seconds: 1)), speedKmh: 2.0),
        );
        gate.evaluate(
          _fixAt(t0.add(const Duration(seconds: 6)), speedKmh: 0.0),
        );
        expect(gate.isInVehicle, isTrue);

        // Below threshold for 10 s: pauses.
        gate.evaluate(
          _fixAt(t0.add(const Duration(seconds: 11)), speedKmh: 0.0),
        );
        expect(gate.isInVehicle, isFalse);

        // Still below threshold: no duplicate transition.
        gate.evaluate(
          _fixAt(t0.add(const Duration(seconds: 15)), speedKmh: 14.9),
        );
        expect(gate.isInVehicle, isFalse);

        // Speed reaches 15 km/h: resumes immediately.
        gate.evaluate(
          _fixAt(t0.add(const Duration(seconds: 16)), speedKmh: 15.0),
        );
        expect(gate.isInVehicle, isTrue);

        await Future<void>.delayed(Duration.zero);
        expect(transitions, <bool>[false, true]);
      },
    );

    test('brief speed recovery resets the stationary timer', () {
      final SpeedStationaryActivityGate gate = SpeedStationaryActivityGate(
        minSpeedKmh: 15.0,
        stationaryIdleWindow: const Duration(seconds: 10),
      );
      addTearDown(gate.dispose);

      gate.evaluate(_fixAt(t0, speedKmh: 0.0));
      gate.evaluate(_fixAt(t0.add(const Duration(seconds: 8)), speedKmh: 0.0));
      expect(gate.isInVehicle, isTrue);

      // Resumes movement before idle window expires.
      gate.evaluate(_fixAt(t0.add(const Duration(seconds: 9)), speedKmh: 20.0));
      expect(gate.isInVehicle, isTrue);

      // Stops again: needs a fresh 10 s window.
      gate.evaluate(_fixAt(t0.add(const Duration(seconds: 10)), speedKmh: 0.0));
      gate.evaluate(_fixAt(t0.add(const Duration(seconds: 18)), speedKmh: 0.0));
      expect(gate.isInVehicle, isTrue);

      gate.evaluate(_fixAt(t0.add(const Duration(seconds: 20)), speedKmh: 0.0));
      expect(gate.isInVehicle, isFalse);
    });
  });
}

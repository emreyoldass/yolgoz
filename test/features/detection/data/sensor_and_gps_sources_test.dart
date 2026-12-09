import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:yolgoz/core/config/detection_config.dart';
import 'package:yolgoz/features/detection/data/gps_stream_source.dart';
import 'package:yolgoz/features/detection/data/sensor_stream_source.dart';
import 'package:yolgoz/features/detection/domain/accel_sample.dart';
import 'package:yolgoz/features/detection/domain/gps_fix.dart';

Position _buildPosition({
  required double latitude,
  required double longitude,
  required double speedMs,
  required double accuracyM,
  required DateTime timestamp,
}) {
  return Position(
    longitude: longitude,
    latitude: latitude,
    timestamp: timestamp,
    accuracy: accuracyM,
    altitude: 0.0,
    altitudeAccuracy: 0.0,
    heading: 0.0,
    headingAccuracy: 0.0,
    speed: speedMs,
    speedAccuracy: 0.0,
  );
}

void main() {
  group('SensorsPlusStreamSource', () {
    test('samplingPeriodForHz converts 50 Hz to 20 ms', () {
      expect(
        SensorsPlusStreamSource.samplingPeriodForHz(
          DetectionConfig.defaults.sampleRateHz,
        ),
        const Duration(milliseconds: 20),
      );
    });

    test(
      'maps AccelerometerEvent to AccelSample and cancels cleanly',
      () async {
        Duration? requestedPeriod;
        bool cancelled = false;
        final StreamController<AccelerometerEvent> controller =
            StreamController<AccelerometerEvent>(
              onCancel: () {
                cancelled = true;
              },
            );

        final SensorsPlusStreamSource source = SensorsPlusStreamSource(
          streamFactory: ({Duration samplingPeriod = Duration.zero}) {
            requestedPeriod = samplingPeriod;
            return controller.stream;
          },
        );

        final List<AccelSample> received = <AccelSample>[];
        final StreamSubscription<AccelSample> sub = source
            .accelerometerStream(
              samplingPeriod: const Duration(milliseconds: 20),
            )
            .listen(received.add);

        final DateTime localTs = DateTime(2026, 12, 9, 12, 30, 0);
        controller.add(AccelerometerEvent(0.5, -0.25, 9.81, localTs));
        await Future<void>.delayed(Duration.zero);

        expect(requestedPeriod, const Duration(milliseconds: 20));
        expect(received, hasLength(1));
        expect(received.first.x, 0.5);
        expect(received.first.y, -0.25);
        expect(received.first.z, 9.81);
        expect(received.first.timestamp.isUtc, isTrue);
        expect(received.first.timestamp, localTs.toUtc());

        await sub.cancel();
        expect(cancelled, isTrue);
        await controller.close();
      },
    );
  });

  group('GeolocatorGpsStreamSource', () {
    test(
      'converts speed m/s to km/h, clamps negative speeds, and cancels cleanly',
      () async {
        bool cancelled = false;
        final StreamController<Position> controller =
            StreamController<Position>(
              onCancel: () {
                cancelled = true;
              },
            );

        final GeolocatorGpsStreamSource source = GeolocatorGpsStreamSource(
          streamFactory: ({LocationSettings? locationSettings}) =>
              controller.stream,
        );

        final List<GpsFix> fixes = <GpsFix>[];
        final StreamSubscription<GpsFix> sub = source.positionStream().listen(
          fixes.add,
        );

        final DateTime ts1 = DateTime.utc(2026, 12, 9, 10, 0, 0);
        final DateTime ts2 = DateTime.utc(2026, 12, 9, 10, 0, 1);

        controller.add(
          _buildPosition(
            latitude: 39.9208,
            longitude: 32.8541,
            speedMs: 10.0,
            accuracyM: 6.5,
            timestamp: ts1,
          ),
        );
        controller.add(
          _buildPosition(
            latitude: 39.9209,
            longitude: 32.8542,
            speedMs: -1.5,
            accuracyM: 8.0,
            timestamp: ts2,
          ),
        );
        await Future<void>.delayed(Duration.zero);

        expect(fixes, hasLength(2));
        expect(fixes[0].latitude, 39.9208);
        expect(fixes[0].longitude, 32.8541);
        expect(fixes[0].speedKmh, closeTo(36.0, 1e-9));
        expect(fixes[0].accuracyM, 6.5);
        expect(fixes[0].timestamp, ts1);
        expect(fixes[0].toString(), isNot(contains('39.9208')));
        expect(fixes[0].toString(), isNot(contains('32.8541')));

        expect(fixes[1].speedKmh, 0.0);

        await sub.cancel();
        expect(cancelled, isTrue);
        await controller.close();
      },
    );
  });
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/features/detection/domain/accel_sample.dart';
import 'package:yolgoz/features/detection/domain/classifier/detection_pipeline.dart';
import 'package:yolgoz/features/detection/domain/detected_hazard_event.dart';
import 'package:yolgoz/features/detection/domain/gps_fix.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';

List<DetectedHazardEvent> _replayFile(String relativePath) {
  final File file = File(relativePath);
  expect(
    file.existsSync(),
    isTrue,
    reason: 'Missing replay fixture: $relativePath',
  );

  final DateTime baseTime = DateTime.utc(2026, 12, 9, 10);
  final DetectionPipeline pipeline = DetectionPipeline();
  final List<DetectedHazardEvent> events = <DetectedHazardEvent>[];

  for (final String line in file.readAsLinesSync()) {
    final String trimmed = line.trim();
    if (trimmed.isEmpty) {
      continue;
    }
    final Map<String, dynamic> row =
        jsonDecode(trimmed) as Map<String, dynamic>;
    final DateTime ts = baseTime.add(
      Duration(milliseconds: (row['t_ms'] as num).toInt()),
    );
    final AccelSample sample = AccelSample(
      x: (row['ax'] as num).toDouble(),
      y: (row['ay'] as num).toDouble(),
      z: (row['az'] as num).toDouble(),
      timestamp: ts,
    );
    final GpsFix fix = GpsFix(
      latitude: (row['lat'] as num).toDouble(),
      longitude: (row['lng'] as num).toDouble(),
      speedKmh: (row['speed_kmh'] as num).toDouble(),
      accuracyM: (row['accuracy_m'] as num).toDouble(),
      timestamp: ts,
    );
    final DetectedHazardEvent? event = pipeline.process(sample, gpsFix: fix);
    if (event != null) {
      events.add(event);
    }
  }
  return events;
}

void main() {
  group('DetectionPipeline replay datasets', () {
    test('smooth_road.jsonl produces zero detections', () {
      final List<DetectedHazardEvent> events = _replayFile(
        'tools/replay_data/smooth_road.jsonl',
      );
      expect(events, isEmpty);
    });

    test('pothole_tilted_phone.jsonl detects one pothole', () {
      final List<DetectedHazardEvent> events = _replayFile(
        'tools/replay_data/pothole_tilted_phone.jsonl',
      );
      expect(events, hasLength(1));
      expect(events.first.type, HazardType.pothole);
      expect(events.first.speedKmh, 45.0);
      expect(events.first.accuracyM, 6.0);
      expect(events.first.toString(), isNot(contains('39.92')));
      expect(events.first.toString(), isNot(contains('32.85')));
    });

    test('speed_bump_flat_phone.jsonl detects one bump', () {
      final List<DetectedHazardEvent> events = _replayFile(
        'tools/replay_data/speed_bump_flat_phone.jsonl',
      );
      expect(events, hasLength(1));
      expect(events.first.type, HazardType.bump);
      expect(events.first.speedKmh, 30.0);
    });

    test('phone_drop_noise.jsonl produces zero detections', () {
      final List<DetectedHazardEvent> events = _replayFile(
        'tools/replay_data/phone_drop_noise.jsonl',
      );
      expect(events, isEmpty);
    });

    test('low_speed_and_poor_gps.jsonl produces zero detections', () {
      final List<DetectedHazardEvent> events = _replayFile(
        'tools/replay_data/low_speed_and_poor_gps.jsonl',
      );
      expect(events, isEmpty);
    });
  });

  group('DetectionPipeline debounce and GPS guards', () {
    final DateTime t0 = DateTime.utc(2026, 12, 9, 10);

    List<DetectedHazardEvent> feedPotholeBurst(
      DetectionPipeline pipeline, {
      required int startMs,
      required double lat,
      required double lng,
      Duration gpsLag = Duration.zero,
    }) {
      final List<DetectedHazardEvent> out = <DetectedHazardEvent>[];
      final List<(int, double)> profile = <(int, double)>[
        (0, 9.81),
        (20, 9.81),
        (40, 9.81),
        (60, 9.81),
        (80, 9.81),
        (100, 4.01),
        (160, 14.31),
        (200, 9.81),
      ];
      for (final (int offsetMs, double az) in profile) {
        final DateTime ts = t0.add(Duration(milliseconds: startMs + offsetMs));
        final DetectedHazardEvent? event = pipeline.process(
          AccelSample(x: 0.0, y: 0.0, z: az, timestamp: ts),
          gpsFix: GpsFix(
            latitude: lat,
            longitude: lng,
            speedKmh: 40.0,
            accuracyM: 5.0,
            timestamp: ts.subtract(gpsLag),
          ),
        );
        if (event != null) {
          out.add(event);
        }
      }
      return out;
    }

    test('suppresses second event within 2 s or within 10 m', () {
      final DetectionPipeline pipeline = DetectionPipeline();

      // First pothole succeeds.
      expect(
        feedPotholeBurst(pipeline, startMs: 0, lat: 39.92000, lng: 32.85000),
        hasLength(1),
      );

      // 1 s later, 25 m away -> suppressed by 2 s debounce.
      expect(
        feedPotholeBurst(pipeline, startMs: 1000, lat: 39.92025, lng: 32.85000),
        isEmpty,
      );

      // 3 s later, only ~3 m away -> suppressed by 10 m debounce.
      expect(
        feedPotholeBurst(pipeline, startMs: 3000, lat: 39.92003, lng: 32.85000),
        isEmpty,
      );

      // 4 s later, ~25 m away -> passes both gates.
      expect(
        feedPotholeBurst(pipeline, startMs: 4000, lat: 39.92025, lng: 32.85000),
        hasLength(1),
      );
    });

    test('drops events when GPS fix is stale and redacts coordinates', () {
      final DetectionPipeline pipeline = DetectionPipeline();
      expect(
        feedPotholeBurst(
          pipeline,
          startMs: 0,
          lat: 39.92000,
          lng: 32.85000,
          gpsLag: const Duration(seconds: 8),
        ),
        isEmpty,
      );

      final GpsFix fix = GpsFix(
        latitude: 39.92123,
        longitude: 32.85456,
        speedKmh: 40.0,
        accuracyM: 5.0,
        timestamp: t0,
      );
      expect(fix.toString(), isNot(contains('39.92')));
      expect(fix.toString(), isNot(contains('32.85')));
    });
  });
}

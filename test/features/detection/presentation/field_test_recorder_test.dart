import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/features/detection/data/detection_providers.dart';
import 'package:yolgoz/features/detection/data/gps_stream_source.dart';
import 'package:yolgoz/features/detection/data/sensor_stream_source.dart';
import 'package:yolgoz/features/detection/domain/accel_sample.dart';
import 'package:yolgoz/features/detection/domain/gps_fix.dart';
import 'package:yolgoz/features/detection/presentation/field_test_recorder.dart';

class _FakeSensorStreamSource implements SensorStreamSource {
  final StreamController<AccelSample> controller =
      StreamController<AccelSample>.broadcast();

  @override
  Stream<AccelSample> accelerometerStream({required Duration samplingPeriod}) {
    return controller.stream;
  }

  Future<void> dispose() => controller.close();
}

class _FakeGpsStreamSource implements GpsStreamSource {
  final StreamController<GpsFix> controller =
      StreamController<GpsFix>.broadcast();

  @override
  Stream<GpsFix> positionStream() => controller.stream;

  Future<void> dispose() => controller.close();
}

void main() {
  test(
    'FieldTestRecorder writes anonymized JSONL without any coordinates',
    () async {
      final Directory tempDir = await Directory.systemTemp.createTemp(
        'yolgoz_field_test_',
      );
      final _FakeSensorStreamSource sensorSource = _FakeSensorStreamSource();
      final _FakeGpsStreamSource gpsSource = _FakeGpsStreamSource();
      addTearDown(() async {
        await sensorSource.dispose();
        await gpsSource.dispose();
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final FieldTestRecorder recorder = FieldTestRecorder(
        sensorSource: sensorSource,
        gpsSource: gpsSource,
        outputDirectory: tempDir,
        clock: () => DateTime.utc(2026, 5, 1, 12, 0, 0),
      );

      final String path = await recorder.start();
      expect(recorder.isRecording, isTrue);

      gpsSource.controller.add(
        GpsFix(
          latitude: 41.0082,
          longitude: 28.9784,
          speedKmh: 42.5,
          accuracyM: 6.0,
          timestamp: DateTime.utc(2026, 5, 1, 12, 0, 1),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      sensorSource.controller.add(
        AccelSample(
          x: 0.12,
          y: -0.34,
          z: 9.81,
          timestamp: DateTime.utc(2026, 5, 1, 12, 0, 1, 100),
        ),
      );
      sensorSource.controller.add(
        AccelSample(
          x: 0.15,
          y: -0.20,
          z: 14.20,
          timestamp: DateTime.utc(2026, 5, 1, 12, 0, 1, 120),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      final FieldTestRecordingResult? result = await recorder.stop();
      expect(result, isNotNull);
      expect(result!.filePath, path);
      expect(result.sampleCount, 2);
      expect(recorder.isRecording, isFalse);

      final String rawContent = await File(path).readAsString();
      expect(rawContent, isNot(contains('41.0082')));
      expect(rawContent, isNot(contains('28.9784')));
      expect(rawContent, isNot(contains('lat')));
      expect(rawContent, isNot(contains('lng')));

      final List<String> lines = rawContent
          .trim()
          .split('\n')
          .where((String line) => line.isNotEmpty)
          .toList();
      expect(lines, hasLength(2));

      final Map<String, dynamic> first =
          jsonDecode(lines[0]) as Map<String, dynamic>;
      expect(
        first.keys.toSet(),
        equals(<String>{'t_ms', 'ax', 'ay', 'az', 'speed_kmh'}),
      );
      expect(first['ax'], 0.12);
      expect(first['ay'], -0.34);
      expect(first['az'], 9.81);
      expect(first['speed_kmh'], 42.5);
    },
  );

  testWidgets('FieldTestRecorderChip is hidden when debug flag is false', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [fieldTestDebugEnabledProvider.overrideWithValue(false)],
        child: const MaterialApp(
          locale: Locale('tr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(body: FieldTestRecorderChip()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kayıt'), findsNothing);
    expect(find.text('Kaydı Durdur'), findsNothing);
  });

  testWidgets(
    'FieldTestRecorderChip toggles debug recording and shows saved snackbar',
    (WidgetTester tester) async {
      final Directory tempDir = Directory.systemTemp.createTempSync(
        'yolgoz_field_chip_',
      );
      final _FakeSensorStreamSource sensorSource = _FakeSensorStreamSource();
      final _FakeGpsStreamSource gpsSource = _FakeGpsStreamSource();
      addTearDown(() async {
        await sensorSource.dispose();
        await gpsSource.dispose();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fieldTestDebugEnabledProvider.overrideWithValue(true),
            fieldTestDirectoryProvider.overrideWithValue(tempDir),
            sensorStreamSourceProvider.overrideWithValue(sensorSource),
            gpsStreamSourceProvider.overrideWithValue(gpsSource),
          ],
          child: const MaterialApp(
            locale: Locale('tr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(body: FieldTestRecorderChip()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kayıt'), findsOneWidget);

      await tester.tap(find.byKey(FieldTestRecorderChip.chipKey));
      await tester.pumpAndSettle();
      expect(find.text('Kaydı Durdur'), findsOneWidget);

      sensorSource.controller.add(
        AccelSample(
          x: 0.0,
          y: 0.0,
          z: 9.81,
          timestamp: DateTime.utc(2026, 5, 1, 12, 0, 2),
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(FieldTestRecorderChip.chipKey));
      for (int i = 0; i < 10; i++) {
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        if (find.text('Kayıt').evaluate().isNotEmpty) {
          break;
        }
      }
      await tester.pumpAndSettle();

      expect(find.text('Kayıt'), findsOneWidget);
      expect(find.text('Saha testi kaydedildi (1 örnek)'), findsOneWidget);
    },
  );
}

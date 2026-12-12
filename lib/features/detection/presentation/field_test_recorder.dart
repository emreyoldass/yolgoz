import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:yolgoz/app/l10n/generated/app_localizations.dart';
import 'package:yolgoz/core/config/detection_config.dart';
import 'package:yolgoz/features/detection/data/detection_providers.dart';
import 'package:yolgoz/features/detection/data/gps_stream_source.dart';
import 'package:yolgoz/features/detection/data/sensor_stream_source.dart';
import 'package:yolgoz/features/detection/domain/accel_sample.dart';
import 'package:yolgoz/features/detection/domain/gps_fix.dart';

/// Controls whether the debug-only field-test recorder UI is shown.
///
/// Defaults to [kDebugMode] and can be overridden in widget tests.
final Provider<bool> fieldTestDebugEnabledProvider = Provider<bool>(
  (Ref ref) => kDebugMode,
);

/// Provides the local directory where debug field-test JSONL files are saved.
///
/// Defaults to [Directory.systemTemp] and can be overridden in tests.
final Provider<Directory> fieldTestDirectoryProvider = Provider<Directory>(
  (Ref ref) => Directory.systemTemp,
);

/// Result returned when a debug field-test recording session finishes.
final class FieldTestRecordingResult {
  /// Creates a [FieldTestRecordingResult].
  const FieldTestRecordingResult({
    required this.filePath,
    required this.sampleCount,
  });

  /// Absolute path to the written JSONL file.
  final String filePath;

  /// Number of anonymized accelerometer + speed samples written.
  final int sampleCount;
}

/// Debug-only recorder that captures anonymized accelerometer and vehicle-speed
/// samples to a local JSONL file for offline threshold tuning (`tools/replay_data/`).
///
/// Privacy guarantee: raw GPS coordinates (`latitude`, `longitude`) are never
/// stored or written; only `speed_kmh` is extracted from transient [GpsFix]
/// updates.
final class FieldTestRecorder {
  /// Creates a [FieldTestRecorder].
  FieldTestRecorder({
    required this._sensorSource,
    required this._gpsSource,
    required this._outputDirectory,
    this._config = DetectionConfig.defaults,
    DateTime Function()? clock,
  }) : _clock = clock ?? (() => DateTime.now().toUtc());

  final SensorStreamSource _sensorSource;
  final GpsStreamSource _gpsSource;
  final Directory _outputDirectory;
  final DetectionConfig _config;
  final DateTime Function() _clock;

  StreamSubscription<AccelSample>? _accelSubscription;
  StreamSubscription<GpsFix>? _gpsSubscription;
  IOSink? _sink;
  String? _activeFilePath;
  double _latestSpeedKmh = 0.0;
  int _sampleCount = 0;
  bool _isRecording = false;

  /// Whether a recording session is currently active.
  bool get isRecording => _isRecording;

  /// Number of samples written in the current or most recent session.
  int get sampleCount => _sampleCount;

  /// Path of the file currently being written, if recording.
  String? get activeFilePath => _activeFilePath;

  /// Starts recording anonymized samples to a new JSONL file in
  /// [_outputDirectory].
  Future<String> start() async {
    if (_isRecording && _activeFilePath != null) {
      return _activeFilePath!;
    }

    if (!_outputDirectory.existsSync()) {
      _outputDirectory.createSync(recursive: true);
    }

    final int timestampMs = _clock().toUtc().millisecondsSinceEpoch;
    final String filePath = p.join(
      _outputDirectory.path,
      'yolgoz_field_test_$timestampMs.jsonl',
    );
    final File file = File(filePath);
    final IOSink sink = file.openWrite(mode: FileMode.writeOnly);

    _sink = sink;
    _activeFilePath = filePath;
    _latestSpeedKmh = 0.0;
    _sampleCount = 0;
    _isRecording = true;

    _gpsSubscription = _gpsSource.positionStream().listen(
      (GpsFix fix) {
        if (!_isRecording) {
          return;
        }
        // Only retain speed; never persist or log raw coordinates.
        if (fix.speedKmh.isFinite && fix.speedKmh >= 0.0) {
          _latestSpeedKmh = fix.speedKmh;
        }
      },
      onError: (Object _) {
        // Ignore transient GPS stream errors during debug capture.
      },
    );

    final Duration samplingPeriod = SensorsPlusStreamSource.samplingPeriodForHz(
      _config.sampleRateHz,
    );
    _accelSubscription = _sensorSource
        .accelerometerStream(samplingPeriod: samplingPeriod)
        .listen(
          (AccelSample sample) {
            if (!_isRecording || _sink == null) {
              return;
            }
            final Map<String, Object> record = <String, Object>{
              't_ms': sample.timestamp.toUtc().millisecondsSinceEpoch,
              'ax': sample.x,
              'ay': sample.y,
              'az': sample.z,
              'speed_kmh': _latestSpeedKmh,
            };
            _sink!.writeln(jsonEncode(record));
            _sampleCount += 1;
          },
          onError: (Object _) {
            // Ignore transient sensor stream errors during debug capture.
          },
        );

    return filePath;
  }

  /// Stops recording, flushes and closes the JSONL file, and returns metadata
  /// about the saved recording (or `null` if not recording).
  Future<FieldTestRecordingResult?> stop() async {
    if (!_isRecording) {
      return null;
    }

    _isRecording = false;
    final String? filePath = _activeFilePath;
    final int count = _sampleCount;
    _activeFilePath = null;
    _latestSpeedKmh = 0.0;

    await _accelSubscription?.cancel();
    _accelSubscription = null;
    await _gpsSubscription?.cancel();
    _gpsSubscription = null;

    final IOSink? sink = _sink;
    _sink = null;
    if (sink != null) {
      await sink.close();
    }

    if (filePath == null) {
      return null;
    }
    return FieldTestRecordingResult(filePath: filePath, sampleCount: count);
  }

  /// Stops any active recording and releases subscriptions.
  Future<void> dispose() async {
    await stop();
  }
}

/// Immutable UI state for the debug-only field-test recorder chip.
final class FieldTestRecorderState {
  /// Creates a [FieldTestRecorderState].
  const FieldTestRecorderState({
    this.isRecording = false,
    this.isBusy = false,
    this.lastResult,
  });

  /// Whether field-test recording is currently active.
  final bool isRecording;

  /// Whether a start/stop file operation is currently running.
  final bool isBusy;

  /// Most recent completed recording result, if any.
  final FieldTestRecordingResult? lastResult;

  /// Returns a copy of this state with updated fields.
  FieldTestRecorderState copyWith({
    bool? isRecording,
    bool? isBusy,
    FieldTestRecordingResult? lastResult,
  }) {
    return FieldTestRecorderState(
      isRecording: isRecording ?? this.isRecording,
      isBusy: isBusy ?? this.isBusy,
      lastResult: lastResult ?? this.lastResult,
    );
  }
}

/// Manages lifecycle of the debug-only [FieldTestRecorder].
///
/// Lazily constructs [FieldTestRecorder] only when recording starts so normal
/// app startup and map tests never touch sensors or disk.
final class FieldTestRecorderController
    extends Notifier<FieldTestRecorderState> {
  FieldTestRecorder? _recorder;

  @override
  FieldTestRecorderState build() {
    ref.onDispose(() {
      final FieldTestRecorder? recorder = _recorder;
      _recorder = null;
      if (recorder != null) {
        unawaited(recorder.dispose());
      }
    });
    return const FieldTestRecorderState();
  }

  /// Toggles debug recording on or off.
  ///
  /// Returns the [FieldTestRecordingResult] when stopping, or `null` when
  /// starting or busy.
  Future<FieldTestRecordingResult?> toggle() async {
    if (state.isBusy) {
      return null;
    }

    if (state.isRecording) {
      return stop();
    }
    await start();
    return null;
  }

  /// Starts a new debug recording session.
  Future<String?> start() async {
    if (state.isBusy || state.isRecording) {
      return _recorder?.activeFilePath;
    }

    state = state.copyWith(isBusy: true);
    try {
      final FieldTestRecorder recorder = FieldTestRecorder(
        sensorSource: ref.read(sensorStreamSourceProvider),
        gpsSource: ref.read(gpsStreamSourceProvider),
        outputDirectory: ref.read(fieldTestDirectoryProvider),
        config: ref.read(detectionConfigProvider),
      );
      _recorder = recorder;
      final String path = await recorder.start();
      if (!ref.mounted) {
        await recorder.dispose();
        return null;
      }
      state = state.copyWith(isRecording: true, isBusy: false);
      return path;
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(isRecording: false, isBusy: false);
      }
      return null;
    }
  }

  /// Stops the active debug recording session and returns its result.
  Future<FieldTestRecordingResult?> stop() async {
    if (state.isBusy || !state.isRecording) {
      return null;
    }

    state = state.copyWith(isBusy: true);
    try {
      final FieldTestRecorder? recorder = _recorder;
      _recorder = null;
      final FieldTestRecordingResult? result = await recorder?.stop();
      if (!ref.mounted) {
        return result;
      }
      state = state.copyWith(
        isRecording: false,
        isBusy: false,
        lastResult: result,
      );
      return result;
    } catch (_) {
      if (ref.mounted) {
        state = state.copyWith(isRecording: false, isBusy: false);
      }
      return null;
    }
  }
}

/// Provides the [FieldTestRecorderController] and its [FieldTestRecorderState].
final NotifierProvider<FieldTestRecorderController, FieldTestRecorderState>
fieldTestRecorderControllerProvider =
    NotifierProvider<FieldTestRecorderController, FieldTestRecorderState>(
      FieldTestRecorderController.new,
    );

/// Compact debug-only (`kDebugMode`) chip to record anonymized road samples.
class FieldTestRecorderChip extends ConsumerWidget {
  /// Creates a [FieldTestRecorderChip].
  const FieldTestRecorderChip({super.key = chipKey});

  /// Default widget key for locating the debug recorder chip in tests.
  static const Key chipKey = Key('field_test_recorder_chip');

  Future<void> _handleTap(BuildContext context, WidgetRef ref) async {
    final FieldTestRecordingResult? result = await ref
        .read(fieldTestRecorderControllerProvider.notifier)
        .toggle();
    if (!context.mounted || result == null) {
      return;
    }

    final AppLocalizations l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 88),
          content: Text(l10n.fieldTestSavedMessage(result.sampleCount)),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool debugEnabled = ref.watch(fieldTestDebugEnabledProvider);
    if (!debugEnabled) {
      return const SizedBox.shrink();
    }

    final AppLocalizations l10n = AppLocalizations.of(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final FieldTestRecorderState state = ref.watch(
      fieldTestRecorderControllerProvider,
    );

    final Color backgroundColor = state.isRecording
        ? colors.errorContainer
        : colors.surfaceContainerHigh;
    final Color foregroundColor = state.isRecording
        ? colors.onErrorContainer
        : colors.onSurfaceVariant;

    return Tooltip(
      message: l10n.fieldTestRecordTooltip,
      child: Material(
        elevation: 2,
        borderRadius: BorderRadius.circular(20),
        color: backgroundColor,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: state.isBusy
              ? null
              : () => unawaited(_handleTap(context, ref)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  state.isRecording
                      ? Icons.stop_circle_outlined
                      : Icons.fiber_manual_record,
                  size: 16,
                  color: state.isRecording ? colors.error : foregroundColor,
                ),
                const SizedBox(width: 4),
                Text(
                  state.isRecording
                      ? l10n.fieldTestRecordStop
                      : l10n.fieldTestRecordStart,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: foregroundColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

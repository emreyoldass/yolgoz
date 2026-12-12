import 'dart:ui' show Locale;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yolgoz/app/locale_provider.dart';
import 'package:yolgoz/features/alerts/data/voice_alert_speaker.dart';
import 'package:yolgoz/features/alerts/domain/proximity_alert.dart';
import 'package:yolgoz/features/alerts/presentation/alerts_providers.dart';
import 'package:yolgoz/features/detection/domain/gps_fix.dart';
import 'package:yolgoz/features/hazards/domain/hazard.dart';
import 'package:yolgoz/features/hazards/domain/hazard_status.dart';
import 'package:yolgoz/features/hazards/domain/hazard_type.dart';
import 'package:yolgoz/features/map/domain/lat_lng_point.dart';

final class _SpokenUtterance {
  const _SpokenUtterance({required this.text, required this.languageTag});

  final String text;
  final String languageTag;
}

final class _FakeVoiceAlertSpeaker implements VoiceAlertSpeaker {
  _FakeVoiceAlertSpeaker({this.throwOnSpeak = false, this.throwOnStop = false});

  final bool throwOnSpeak;
  final bool throwOnStop;
  final List<_SpokenUtterance> utterances = <_SpokenUtterance>[];
  int stopCount = 0;
  int disposeCount = 0;

  @override
  Future<void> speak(String text, {required String languageTag}) async {
    if (throwOnSpeak) {
      throw PlatformException(code: 'tts_unavailable', message: 'No TTS');
    }
    utterances.add(_SpokenUtterance(text: text, languageTag: languageTag));
  }

  @override
  Future<void> stop() async {
    stopCount += 1;
    if (throwOnStop) {
      throw PlatformException(code: 'tts_stop_failed');
    }
  }

  @override
  Future<void> dispose() async {
    disposeCount += 1;
  }
}

final class _InMemoryAlertsPreferenceStore implements AlertsPreferenceStore {
  _InMemoryAlertsPreferenceStore({bool initialEnabled = true})
    : _enabled = initialEnabled;

  bool _enabled;

  @override
  Future<bool> isEnabled() async => _enabled;

  @override
  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
  }
}

Hazard _makeHazard({
  String id = 'h-1',
  HazardType type = HazardType.pothole,
  double lat = 41.00135,
  double lng = 29.0,
}) {
  return Hazard(
    id: id,
    type: type,
    position: LatLngPoint(latitude: lat, longitude: lng),
    confidence: 0.92,
    status: HazardStatus.active,
    uniqueDevices: 5,
  );
}

GpsFix _makeDrivingFix() {
  return GpsFix(
    latitude: 41.0,
    longitude: 29.0,
    speedKmh: 40.0,
    accuracyM: 6.0,
    timestamp: DateTime.utc(2026, 4, 1, 10, 0, 0),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('FlutterTtsVoiceAlertSpeaker', () {
    test('is lazily initialized and ignores blank text', () async {
      int factoryCalls = 0;
      final FlutterTtsVoiceAlertSpeaker speaker = FlutterTtsVoiceAlertSpeaker(
        ttsFactory: () {
          factoryCalls += 1;
          throw MissingPluginException('No TTS plugin in unit tests');
        },
      );

      await speaker.stop();
      await speaker.speak('   ', languageTag: 'tr-TR');
      expect(factoryCalls, 0);

      // Missing plugin / engine errors are caught gracefully.
      await speaker.speak('İleride çukur var', languageTag: 'tr-TR');
      expect(factoryCalls, 1);

      await speaker.dispose();
      // Subsequent speak calls after dispose are ignored.
      await speaker.speak('İleride tümsek var', languageTag: 'tr-TR');
      expect(factoryCalls, 1);
    });
  });

  group('voiceAlertsEnabledProvider', () {
    test('defaults to true and persists under canonical key', () async {
      final _FakeVoiceAlertSpeaker speaker = _FakeVoiceAlertSpeaker();
      final ProviderContainer container = ProviderContainer(
        overrides: [voiceAlertSpeakerProvider.overrideWithValue(speaker)],
      );
      addTearDown(container.dispose);

      expect(container.read(voiceAlertsEnabledProvider), isTrue);

      await container
          .read(voiceAlertsEnabledProvider.notifier)
          .setEnabled(false);
      expect(container.read(voiceAlertsEnabledProvider), isFalse);
      expect(speaker.stopCount, 1);

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(voiceAlertsPreferenceKey), isFalse);

      // Fresh container loads persisted `false`.
      final ProviderContainer reloaded = ProviderContainer(
        overrides: [voiceAlertSpeakerProvider.overrideWithValue(speaker)],
      );
      addTearDown(reloaded.dispose);
      reloaded.read(voiceAlertsEnabledProvider);
      await Future<void>.delayed(Duration.zero);
      expect(reloaded.read(voiceAlertsEnabledProvider), isFalse);
    });
  });

  group('ProximityAlertsController voice alerts', () {
    test('speaks Turkish pothole and bump prompts with tr-TR tag', () async {
      final _FakeVoiceAlertSpeaker speaker = _FakeVoiceAlertSpeaker();
      final List<ProximityAlert> feedbackAlerts = <ProximityAlert>[];
      final ProviderContainer container = ProviderContainer(
        overrides: [
          alertsPreferenceStoreProvider.overrideWithValue(
            _InMemoryAlertsPreferenceStore(),
          ),
          alertFeedbackProvider.overrideWithValue((ProximityAlert alert) async {
            feedbackAlerts.add(alert);
          }),
          voiceAlertSpeakerProvider.overrideWithValue(speaker),
        ],
      );
      addTearDown(container.dispose);

      container.read(localeProvider.notifier).setLocale(const Locale('tr'));

      final ProximityAlertsController controller = container.read(
        proximityAlertsControllerProvider.notifier,
      );

      final ProximityAlert? potholeAlert = controller.evaluatePosition(
        position: _makeDrivingFix(),
        hazards: <Hazard>[_makeHazard(id: 'p-1', type: HazardType.pothole)],
        headingDeg: 0.0,
      );
      expect(potholeAlert, isNotNull);
      await Future<void>.delayed(Duration.zero);

      expect(feedbackAlerts, hasLength(1));
      expect(speaker.utterances, hasLength(1));
      expect(speaker.utterances.first.text, 'İleride çukur var');
      expect(speaker.utterances.first.languageTag, 'tr-TR');

      final ProximityAlert? bumpAlert = controller.evaluatePosition(
        position: _makeDrivingFix(),
        hazards: <Hazard>[_makeHazard(id: 'b-1', type: HazardType.bump)],
        headingDeg: 0.0,
      );
      expect(bumpAlert, isNotNull);
      await Future<void>.delayed(Duration.zero);

      expect(feedbackAlerts, hasLength(2));
      expect(speaker.utterances, hasLength(2));
      expect(speaker.utterances.last.text, 'İleride tümsek var');
      expect(speaker.utterances.last.languageTag, 'tr-TR');
    });

    test('speaks English pothole and bump prompts with en-US tag', () async {
      final _FakeVoiceAlertSpeaker speaker = _FakeVoiceAlertSpeaker();
      final ProviderContainer container = ProviderContainer(
        overrides: [
          alertsPreferenceStoreProvider.overrideWithValue(
            _InMemoryAlertsPreferenceStore(),
          ),
          alertFeedbackProvider.overrideWithValue((ProximityAlert _) async {}),
          voiceAlertSpeakerProvider.overrideWithValue(speaker),
        ],
      );
      addTearDown(container.dispose);

      container.read(localeProvider.notifier).setLocale(const Locale('en'));

      final ProximityAlertsController controller = container.read(
        proximityAlertsControllerProvider.notifier,
      );

      controller.evaluatePosition(
        position: _makeDrivingFix(),
        hazards: <Hazard>[_makeHazard(id: 'p-en', type: HazardType.pothole)],
        headingDeg: 0.0,
      );
      await Future<void>.delayed(Duration.zero);

      expect(speaker.utterances, hasLength(1));
      expect(speaker.utterances.first.text, 'Pothole ahead');
      expect(speaker.utterances.first.languageTag, 'en-US');

      controller.evaluatePosition(
        position: _makeDrivingFix(),
        hazards: <Hazard>[_makeHazard(id: 'b-en', type: HazardType.bump)],
        headingDeg: 0.0,
      );
      await Future<void>.delayed(Duration.zero);

      expect(speaker.utterances, hasLength(2));
      expect(speaker.utterances.last.text, 'Speed bump ahead');
      expect(speaker.utterances.last.languageTag, 'en-US');
    });

    test('suppresses speech when voice alerts are disabled while keeping banner and chime', () async {
      final _FakeVoiceAlertSpeaker speaker = _FakeVoiceAlertSpeaker();
      final List<ProximityAlert> feedbackAlerts = <ProximityAlert>[];
      final ProviderContainer container = ProviderContainer(
        overrides: [
          alertsPreferenceStoreProvider.overrideWithValue(
            _InMemoryAlertsPreferenceStore(),
          ),
          alertFeedbackProvider.overrideWithValue((ProximityAlert alert) async {
            feedbackAlerts.add(alert);
          }),
          voiceAlertSpeakerProvider.overrideWithValue(speaker),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(voiceAlertsEnabledProvider.notifier)
          .setEnabled(false);

      final ProximityAlert? triggered = container
          .read(proximityAlertsControllerProvider.notifier)
          .evaluatePosition(
            position: _makeDrivingFix(),
            hazards: <Hazard>[_makeHazard()],
            headingDeg: 0.0,
          );
      await Future<void>.delayed(Duration.zero);

      expect(triggered, isNotNull);
      expect(
        container.read(proximityAlertsControllerProvider).activeAlert,
        triggered,
      );
      expect(feedbackAlerts, hasLength(1));
      expect(speaker.utterances, isEmpty);
    });

    test('suppresses speech when proximity alerts are disabled', () async {
      final _FakeVoiceAlertSpeaker speaker = _FakeVoiceAlertSpeaker();
      final ProviderContainer container = ProviderContainer(
        overrides: [
          alertsPreferenceStoreProvider.overrideWithValue(
            _InMemoryAlertsPreferenceStore(),
          ),
          alertFeedbackProvider.overrideWithValue((ProximityAlert _) async {}),
          voiceAlertSpeakerProvider.overrideWithValue(speaker),
        ],
      );
      addTearDown(container.dispose);

      final ProximityAlertsController controller = container.read(
        proximityAlertsControllerProvider.notifier,
      );
      await controller.setEnabled(false);
      expect(speaker.stopCount, 1);

      final ProximityAlert? triggered = controller.evaluatePosition(
        position: _makeDrivingFix(),
        hazards: <Hazard>[_makeHazard()],
        headingDeg: 0.0,
      );
      await Future<void>.delayed(Duration.zero);

      expect(triggered, isNull);
      expect(speaker.utterances, isEmpty);
    });

    test(
      'handles speaker errors gracefully without breaking alert state',
      () async {
        final _FakeVoiceAlertSpeaker failingSpeaker = _FakeVoiceAlertSpeaker(
          throwOnSpeak: true,
          throwOnStop: true,
        );
        final List<ProximityAlert> feedbackAlerts = <ProximityAlert>[];
        final ProviderContainer container = ProviderContainer(
          overrides: [
            alertsPreferenceStoreProvider.overrideWithValue(
              _InMemoryAlertsPreferenceStore(),
            ),
            alertFeedbackProvider.overrideWithValue((
              ProximityAlert alert,
            ) async {
              feedbackAlerts.add(alert);
            }),
            voiceAlertSpeakerProvider.overrideWithValue(failingSpeaker),
          ],
        );
        addTearDown(container.dispose);

        final ProximityAlertsController controller = container.read(
          proximityAlertsControllerProvider.notifier,
        );

        final ProximityAlert? triggered = controller.evaluatePosition(
          position: _makeDrivingFix(),
          hazards: <Hazard>[_makeHazard()],
          headingDeg: 0.0,
        );
        await Future<void>.delayed(Duration.zero);

        expect(triggered, isNotNull);
        expect(
          container.read(proximityAlertsControllerProvider).activeAlert,
          triggered,
        );
        expect(feedbackAlerts, hasLength(1));

        // Disabling alerts when stop() throws also completes gracefully.
        await controller.setEnabled(false);
        expect(container.read(alertsEnabledProvider), isFalse);
      },
    );
  });
}

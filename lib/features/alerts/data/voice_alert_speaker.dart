import 'package:flutter_tts/flutter_tts.dart';

/// Abstraction for speaking concise, driver-safe proximity alerts aloud.
abstract interface class VoiceAlertSpeaker {
  /// Speaks [text] using the BCP-47 [languageTag] (for example `'tr-TR'` or
  /// `'en-US'`), cancelling any overlapping utterance first.
  Future<void> speak(String text, {required String languageTag});

  /// Stops any currently playing utterance.
  Future<void> stop();

  /// Releases resources and stops any ongoing speech.
  Future<void> dispose();
}

/// On-device [VoiceAlertSpeaker] backed by `flutter_tts`.
///
/// Lazily initializes [FlutterTts] on first [speak] call so startup and
/// headless tests never touch platform channels unless speech is triggered.
/// All platform and missing-engine errors are caught so TTS failures never
/// disrupt driving UI or alerts.
final class FlutterTtsVoiceAlertSpeaker implements VoiceAlertSpeaker {
  /// Creates a [FlutterTtsVoiceAlertSpeaker].
  FlutterTtsVoiceAlertSpeaker({FlutterTts Function()? ttsFactory})
    : _ttsFactory = ttsFactory ?? FlutterTts.new;

  final FlutterTts Function() _ttsFactory;
  FlutterTts? _tts;
  bool _disposed = false;

  @override
  Future<void> speak(String text, {required String languageTag}) async {
    if (_disposed) {
      return;
    }
    final String trimmed = text.trim();
    if (trimmed.isEmpty) {
      return;
    }
    try {
      final FlutterTts tts = _tts ??= _ttsFactory();
      await tts.stop();
      await tts.setLanguage(languageTag);
      await tts.speak(trimmed);
    } on Object {
      // Gracefully ignore missing TTS engines or unsupported platforms.
    }
  }

  @override
  Future<void> stop() async {
    final FlutterTts? tts = _tts;
    if (tts == null) {
      return;
    }
    try {
      await tts.stop();
    } on Object {
      // Gracefully ignore platform channel errors.
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    final FlutterTts? tts = _tts;
    _tts = null;
    if (tts == null) {
      return;
    }
    try {
      await tts.stop();
    } on Object {
      // Gracefully ignore platform channel errors.
    }
  }
}

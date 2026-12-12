/// Application-wide static configuration constants.
final class AppConfig {
  const AppConfig._();

  /// Human-readable brand name.
  static const String appName = 'YolGöz';

  /// Default ISO-639-1 language code.
  static const String defaultLocaleCode = 'tr';

  /// Supported ISO-639-1 language codes.
  static const List<String> supportedLocaleCodes = <String>['tr', 'en'];

  /// Optional OpenRouteService free-tier API key supplied via `--dart-define`
  /// (for example `--dart-define-from-file=env/dev.json`).
  static const String orsApiKey = String.fromEnvironment('ORS_API_KEY');

  /// Whether an OpenRouteService API key is configured.
  static bool get hasOrsKey => orsApiKey.trim().isNotEmpty;
}

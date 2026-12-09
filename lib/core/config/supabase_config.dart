/// Compile-time Supabase configuration read from `--dart-define` values.
final class SupabaseConfig {
  /// Creates a [SupabaseConfig] with explicit [url] and [anonKey] values.
  const SupabaseConfig({required this.url, required this.anonKey});

  /// Reads `SUPABASE_URL` and `SUPABASE_ANON_KEY` from `--dart-define`
  /// (for example `--dart-define-from-file=env/dev.json`).
  const SupabaseConfig.fromEnvironment()
    : url = const String.fromEnvironment('SUPABASE_URL'),
      anonKey = const String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Supabase project base URL.
  final String url;

  /// Supabase anonymous/publishable client key.
  final String anonKey;

  /// Whether [url] is a valid HTTP(S) URI and [anonKey] is non-empty.
  bool get isConfigured {
    final String trimmedUrl = url.trim();
    final String trimmedKey = anonKey.trim();
    if (trimmedUrl.isEmpty || trimmedKey.isEmpty) {
      return false;
    }
    final Uri? uri = Uri.tryParse(trimmedUrl);
    return uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
  }

  @override
  String toString() =>
      'SupabaseConfig(url: ${url.trim().isEmpty ? "<empty>" : url}, '
      'isConfigured: $isConfigured)';
}

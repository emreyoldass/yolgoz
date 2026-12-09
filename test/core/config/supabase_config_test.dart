import 'package:flutter_test/flutter_test.dart';
import 'package:yolgoz/core/config/supabase_config.dart';

void main() {
  test('fromEnvironment defaults to unconfigured when defines are absent', () {
    const SupabaseConfig config = SupabaseConfig.fromEnvironment();

    expect(config.url, isEmpty);
    expect(config.anonKey, isEmpty);
    expect(config.isConfigured, isFalse);
  });

  test('isConfigured rejects empty, whitespace, and malformed URLs', () {
    const List<SupabaseConfig> invalidConfigs = <SupabaseConfig>[
      SupabaseConfig(url: '', anonKey: 'placeholder'),
      SupabaseConfig(url: '   ', anonKey: 'placeholder'),
      SupabaseConfig(url: 'https://placeholder.supabase.co', anonKey: ''),
      SupabaseConfig(url: 'https://placeholder.supabase.co', anonKey: '   '),
      SupabaseConfig(url: 'not-a-valid-url', anonKey: 'placeholder'),
      SupabaseConfig(
        url: 'ftp://placeholder.supabase.co',
        anonKey: 'placeholder',
      ),
      SupabaseConfig(url: 'https://', anonKey: 'placeholder'),
    ];

    for (final SupabaseConfig config in invalidConfigs) {
      expect(config.isConfigured, isFalse, reason: 'Expected invalid: $config');
    }
  });

  test('isConfigured accepts valid http/https URL and non-empty key', () {
    const SupabaseConfig httpsConfig = SupabaseConfig(
      url: 'https://placeholder.supabase.co',
      anonKey: 'placeholder-public-value',
    );
    const SupabaseConfig localConfig = SupabaseConfig(
      url: 'http://localhost:54321',
      anonKey: 'placeholder-public-value',
    );

    expect(httpsConfig.isConfigured, isTrue);
    expect(localConfig.isConfigured, isTrue);
    expect(httpsConfig.toString(), isNot(contains('placeholder-public-value')));
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/core/config/online_config.dart';

void main() {
  test('missing build defines leave offline mode available', () {
    expect(OnlineConfig.isConfigured, isFalse);
  });
  test('only a usable endpoint and a nonblank key enable Supabase', () {
    expect(OnlineConfig.hasCredentials('', 'key'), isFalse);
    expect(OnlineConfig.hasCredentials('not-a-url', 'key'), isFalse);
    expect(OnlineConfig.hasCredentials('https://example.org', ' '), isFalse);
    expect(
        OnlineConfig.hasCredentials('http://127.0.0.1:54321', 'key'), isTrue);
    expect(OnlineConfig.hasCredentials('https://example.org', 'key'), isTrue);
  });
}

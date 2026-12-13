/// Public client settings only. Google sign-in is configured separately.
abstract final class OnlineConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const googleWebClientId =
      String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const audioBitrateBps =
      int.fromEnvironment('AUDIO_BITRATE_BPS', defaultValue: 48000);

  static bool get isConfigured => hasCredentials(supabaseUrl, supabaseAnonKey);

  static bool hasCredentials(String url, String key) {
    final uri = Uri.tryParse(url);
    return uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty &&
        key.trim().isNotEmpty;
  }
}

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/online_config.dart';

/// Fail-safe Supabase singleton wrapper (`ADR-002`, `AC-002`).
/// When `OnlineConfig.isConfigured` is false or initialization fails,
/// the app continues cleanly in Offline Teacher Mode.
abstract final class SupabaseClientFactory {
  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  static SupabaseClient? get clientOrNull =>
      _initialized ? Supabase.instance.client : null;

  static Future<bool> tryInitialize() async {
    if (_initialized) return true;
    if (!OnlineConfig.isConfigured) return false;
    try {
      await Supabase.initialize(
        url: OnlineConfig.supabaseUrl,
        publishableKey: OnlineConfig.supabaseAnonKey,
      );
      _initialized = true;
      return true;
    } catch (e) {
      debugPrint('Supabase initialization skipped (offline-safe): $e');
      _initialized = false;
      return false;
    }
  }
}

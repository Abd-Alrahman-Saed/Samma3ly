import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../domain/entities/online/online_profile.dart';
import '../../../../online_providers.dart';

enum AppMode {
  onlineTeacher,
  onlineStudent,
}

extension AppModeX on AppMode {
  String get prefValue => switch (this) {
        AppMode.onlineTeacher => 'online_teacher',
        AppMode.onlineStudent => 'online_student',
      };

  static AppMode? fromPref(String? value) => switch (value) {
        'offline_teacher' || 'online_teacher' => AppMode.onlineTeacher,
        'online_student' => AppMode.onlineStudent,
        _ => null,
      };
}

class AppModeNotifier extends StateNotifier<AppMode> {
  AppModeNotifier(this._ref) : super(_preloadedMode ?? AppMode.onlineTeacher) {
    if (_preloadedMode == null) {
      _load();
    }
  }

  static const _prefKey = 'samma3ly_active_app_mode_v1';
  static AppMode? _preloadedMode;
  final Ref _ref;

  /// Synchronous snapshot populated by [preload] during `bootstrap()`.
  static AppMode? get preloadedMode => _preloadedMode;

  /// Clears the static preloaded snapshot (used in tests and on sign-out).
  static void clearPreloaded() {
    _preloadedMode = null;
  }

  /// Warms up the saved [AppMode] before `runApp()` so dual-role users route
  /// directly to their last active home screen without an initial redirect.
  static Future<void> preload() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _preloadedMode = AppModeX.fromPref(prefs.getString(_prefKey));
    } catch (_) {
      _preloadedMode = null;
    }
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = AppModeX.fromPref(prefs.getString(_prefKey));
      if (saved != null && mounted) {
        _preloadedMode = saved;
        state = saved;
      }
    } catch (_) {
      // Ignore preference read errors in tests or restricted environments.
    }
  }

  Future<void> switchMode(AppMode target, {OnlineProfile? profile}) async {
    if (target == AppMode.onlineStudent && profile != null && !profile.isStudent) {
      return;
    }
    if (target == AppMode.onlineTeacher && profile != null && !profile.isTeacher) {
      return;
    }
    if (state == target) return;
    _preloadedMode = target;
    state = target;
    // Invalidate transient online session state so Teacher/Student data never leaks (FR-004).
    _ref.read(onlineRoleSwitchEpochProvider.notifier).state++;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, target.prefValue);
    } catch (_) {
      // Ignore persistence failures.
    }
  }

  Future<void> reset() async {
    _preloadedMode = AppMode.onlineTeacher;
    state = AppMode.onlineTeacher;
    _ref.read(onlineRoleSwitchEpochProvider.notifier).state++;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefKey);
    } catch (_) {
      // Ignore persistence failures.
    }
  }
}

/// Incremented/invalidated whenever the user switches between Teacher and Student mode.
final onlineRoleSwitchEpochProvider = StateProvider<int>((ref) => 0);

final appModeProvider = StateNotifierProvider<AppModeNotifier, AppMode>(
  (ref) => AppModeNotifier(ref),
);

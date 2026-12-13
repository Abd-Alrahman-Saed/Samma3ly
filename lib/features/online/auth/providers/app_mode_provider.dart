import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../domain/entities/online/online_profile.dart';
import '../../../../online_providers.dart';

enum AppMode {
  offlineTeacher,
  onlineTeacher,
  onlineStudent,
}

extension AppModeX on AppMode {
  String get prefValue => switch (this) {
        AppMode.offlineTeacher => 'offline_teacher',
        AppMode.onlineTeacher => 'online_teacher',
        AppMode.onlineStudent => 'online_student',
      };

  static AppMode? fromPref(String? value) => switch (value) {
        'offline_teacher' => AppMode.offlineTeacher,
        'online_teacher' => AppMode.onlineTeacher,
        'online_student' => AppMode.onlineStudent,
        _ => null,
      };
}

class AppModeNotifier extends StateNotifier<AppMode> {
  AppModeNotifier(this._ref) : super(AppMode.offlineTeacher) {
    _load();
  }

  static const _prefKey = 'samma3ly_active_app_mode_v1';
  final Ref _ref;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = AppModeX.fromPref(prefs.getString(_prefKey));
      if (saved != null && mounted) {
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

  Future<void> resetToOffline() async {
    state = AppMode.offlineTeacher;
    _ref.read(onlineRoleSwitchEpochProvider.notifier).state++;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, AppMode.offlineTeacher.prefValue);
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

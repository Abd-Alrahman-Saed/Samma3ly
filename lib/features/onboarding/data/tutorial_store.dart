import 'package:shared_preferences/shared_preferences.dart';

import '../../../domain/entities/online/online_profile.dart';

enum TutorialRole {
  student,
  teacher;

  String get path => '/tutorial/$name';
  String get homePath => this == student ? '/student' : '/';
}

/// Remembers, per account and role, whether the first-launch tutorial was
/// shown on this device.
///
/// The router needs a synchronous answer, so [preload] runs in `bootstrap()`.
/// Until it has run, [shouldShow] is false: a failed read must never put the
/// tutorial between users and their home screen.
class TutorialStore {
  const TutorialStore._();

  static const prefKey = 'samma3ly_tutorial_seen_v1';

  static Set<String>? _seen;

  static String _entry(TutorialRole role, String userId) =>
      '${role.name}:$userId';

  /// [signedInProfile] is the account already cached on this device. On the
  /// first run that has the tutorial, its current roles are recorded as seen,
  /// so updating the app does not interrupt existing users.
  static Future<void> preload({OnlineProfile? signedInProfile}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(prefKey);
      if (saved != null) {
        _seen = saved.toSet();
        return;
      }
      final seen = <String>{
        if (signedInProfile != null) ...[
          if (signedInProfile.isStudent)
            _entry(TutorialRole.student, signedInProfile.id),
          if (signedInProfile.isTeacher)
            _entry(TutorialRole.teacher, signedInProfile.id),
        ],
      };
      await prefs.setStringList(prefKey, seen.toList());
      _seen = seen;
    } catch (_) {
      _seen = null;
    }
  }

  static bool shouldShow(TutorialRole role, String userId) {
    final seen = _seen;
    return seen != null && !seen.contains(_entry(role, userId));
  }

  /// Updates memory first, so the user continues even if saving fails. In that
  /// case the tutorial appears again on the next launch.
  static Future<void> markSeen(TutorialRole role, String userId) async {
    final seen = _seen ??= <String>{};
    if (!seen.add(_entry(role, userId))) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(prefKey, seen.toList());
    } catch (_) {
      // Ignore persistence failures.
    }
  }

  /// Clears the in-memory snapshot (tests only).
  static void clearPreloaded() => _seen = null;
}

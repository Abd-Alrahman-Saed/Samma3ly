import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../domain/entities/online/online_profile.dart';
import '../../../../domain/entities/online/teacher_student_link.dart';

/// Persists the last verified signed-in [OnlineProfile] and active student
/// [TeacherStudentLink] locally so signed-in users remain inside the app
/// when launching offline (without bypassing Google Sign-In on sign-out).
class CachedOnlineSessionStore {
  const CachedOnlineSessionStore();

  static const _profileKey = 'samma3ly_cached_online_profile_v1';
  static const _studentLinkKey = 'samma3ly_cached_student_link_v1';

  static OnlineProfile? _preloadedProfile;

  /// Synchronous snapshot populated by [preload] during `bootstrap()`.
  static OnlineProfile? get preloadedProfile => _preloadedProfile;

  /// Clears the static preloaded snapshot (used in tests and on sign-out).
  static void clearPreloaded() {
    _preloadedProfile = null;
  }

  /// Warms up the cached [OnlineProfile] before `runApp()` so cold start
  /// routes directly to `/` or `/student` with zero loading flash.
  static Future<void> preload() async {
    _preloadedProfile = await const CachedOnlineSessionStore().loadProfile();
  }

  Future<OnlineProfile?> loadProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_profileKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final profile = OnlineProfile.fromJson(decoded);
      _preloadedProfile = profile;
      return profile;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveProfile(OnlineProfile profile) async {
    _preloadedProfile = profile;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
    } catch (_) {
      // Ignore persistence failures in restricted/test environments.
    }
  }

  Future<void> clearProfile() async {
    _preloadedProfile = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_profileKey);
    } catch (_) {
      // Ignore persistence failures.
    }
  }

  Future<TeacherStudentLink?> loadStudentLink(String studentId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_studentLinkKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final link = TeacherStudentLink.fromJson(decoded);
      if (link.studentId != studentId || !link.isActive) return null;
      return link;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveStudentLink(TeacherStudentLink link) async {
    if (!link.isActive) {
      await clearStudentLink();
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_studentLinkKey, jsonEncode(link.toJson()));
    } catch (_) {
      // Ignore persistence failures.
    }
  }

  Future<void> clearStudentLink() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_studentLinkKey);
    } catch (_) {
      // Ignore persistence failures.
    }
  }

  Future<void> clearAll() async {
    _preloadedProfile = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_profileKey);
      await prefs.remove(_studentLinkKey);
    } catch (_) {
      // Ignore persistence failures.
    }
  }
}

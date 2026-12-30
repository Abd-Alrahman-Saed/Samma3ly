import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../domain/entities/online/recitation_assignment.dart';
import '../../../../domain/entities/online/recitation_submission.dart';
import '../../../../domain/entities/online/student_badge.dart';

/// Persists small, user-scoped JSON snapshots of home screen read models so
/// cold starts render cached data immediately while refreshing in the background
/// (Stale-While-Revalidate).
///
/// Every key is scoped by `userId` and prefixed with [_keyPrefix] so sign-out
/// and account deletion wipe all cached snapshots cleanly.
class HomeSnapshotCache {
  const HomeSnapshotCache();

  static const _keyPrefix = 'samma3ly_cache_';
  static const _teacherInboxPrefix = '${_keyPrefix}teacher_inbox_v1_';
  static const _teacherAssignmentsPrefix =
      '${_keyPrefix}teacher_assignments_v1_';
  static const _studentRecentSubsPrefix =
      '${_keyPrefix}student_recent_subs_v1_';
  static const _studentAssignmentsPrefix =
      '${_keyPrefix}student_assignments_v1_';
  static const _studentSummaryPrefix = '${_keyPrefix}student_summary_v1_';

  static String _teacherInboxKey(String userId) => '$_teacherInboxPrefix$userId';
  static String _teacherAssignmentsKey(String userId) =>
      '$_teacherAssignmentsPrefix$userId';
  static String _studentRecentSubsKey(String userId) =>
      '$_studentRecentSubsPrefix$userId';
  static String _studentAssignmentsKey(String userId) =>
      '$_studentAssignmentsPrefix$userId';
  static String _studentSummaryKey(String userId) =>
      '$_studentSummaryPrefix$userId';

  Future<List<RecitationSubmission>?> loadTeacherInbox(String userId) =>
      _loadList(
        _teacherInboxKey(userId),
        RecitationSubmission.fromJson,
      );

  Future<void> saveTeacherInbox(
    String userId,
    List<RecitationSubmission> items,
  ) =>
      _saveList(
        _teacherInboxKey(userId),
        items.take(5).map((e) => e.toJson()).toList(),
      );

  Future<List<RecitationAssignment>?> loadTeacherAssignments(String userId) =>
      _loadList(
        _teacherAssignmentsKey(userId),
        RecitationAssignment.fromJson,
      );

  Future<void> saveTeacherAssignments(
    String userId,
    List<RecitationAssignment> items,
  ) =>
      _saveList(
        _teacherAssignmentsKey(userId),
        items.take(20).map((e) => e.toJson()).toList(),
      );

  Future<List<RecitationSubmission>?> loadStudentRecentSubmissions(
    String userId,
  ) =>
      _loadList(
        _studentRecentSubsKey(userId),
        RecitationSubmission.fromJson,
      );

  Future<void> saveStudentRecentSubmissions(
    String userId,
    List<RecitationSubmission> items,
  ) =>
      _saveList(
        _studentRecentSubsKey(userId),
        items.take(5).map((e) => e.toJson()).toList(),
      );

  Future<List<RecitationAssignment>?> loadStudentAssignments(String userId) =>
      _loadList(
        _studentAssignmentsKey(userId),
        RecitationAssignment.fromJson,
      );

  Future<void> saveStudentAssignments(
    String userId,
    List<RecitationAssignment> items,
  ) =>
      _saveList(
        _studentAssignmentsKey(userId),
        items.take(20).map((e) => e.toJson()).toList(),
      );

  Future<StudentProfileSummary?> loadStudentSummary(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_studentSummaryKey(userId));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return StudentProfileSummary.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  Future<void> saveStudentSummary(
    String userId,
    StudentProfileSummary summary,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _studentSummaryKey(userId),
        jsonEncode(summary.toJson()),
      );
    } catch (_) {
      // Ignore persistence failures in restricted/test environments.
    }
  }

  Future<void> clearAllForUser(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.remove(_teacherInboxKey(userId)),
        prefs.remove(_teacherAssignmentsKey(userId)),
        prefs.remove(_studentRecentSubsKey(userId)),
        prefs.remove(_studentAssignmentsKey(userId)),
        prefs.remove(_studentSummaryKey(userId)),
      ]);
    } catch (_) {
      // Ignore persistence failures.
    }
  }

  Future<void> clearAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs
          .getKeys()
          .where((k) => k.startsWith(_keyPrefix))
          .toList(growable: false);
      await Future.wait([for (final k in keys) prefs.remove(k)]);
    } catch (_) {
      // Ignore persistence failures.
    }
  }

  Future<List<T>?> _loadList<T>(
    String key,
    T Function(Map<String, dynamic> json) fromJson,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      final result = <T>[];
      for (final item in decoded) {
        if (item is! Map) return null;
        result.add(fromJson(Map<String, dynamic>.from(item)));
      }
      return result;
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveList(
    String key,
    List<Map<String, dynamic>> items,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode(items));
    } catch (_) {
      // Ignore persistence failures in restricted/test environments.
    }
  }
}

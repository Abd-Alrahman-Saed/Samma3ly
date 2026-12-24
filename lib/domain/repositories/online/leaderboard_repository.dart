import '../../entities/online/leaderboard_entry.dart';

abstract class LeaderboardRepository {
  /// Fetches the privacy-safe teacher-scoped leaderboard.
  ///
  /// When [teacherId] is provided, fetches that teacher's leaderboard
  /// (authorized for the teacher themselves or an active linked student).
  /// When omitted, defaults to the caller's own teacher circle (if teacher)
  /// or their active teacher's circle (if student).
  Future<TeacherLeaderboard> fetchTeacherLeaderboard({String? teacherId});

  /// Updates [memorizedJuzCount] (0..30) on the active link for [studentId].
  /// Teacher-only RPC (`rpc_set_student_memorized_juz`).
  Future<int> setStudentMemorizedJuz({
    required String studentId,
    required int juzCount,
  });
}

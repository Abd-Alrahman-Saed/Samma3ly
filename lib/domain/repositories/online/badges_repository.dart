import '../../entities/online/student_badge.dart';

abstract interface class BadgesRepository {
  /// Fetches all seeded `teacher_award` badge definitions ordered by `sort_order`.
  Future<List<BadgeDefinition>> listTeacherAwardDefinitions();

  /// Fetches the privacy-safe student profile summary (rank, streaks, score,
  /// memorized juz, earned badges, locked streak badges, next milestone).
  ///
  /// Pass `studentId = null` for the authenticated student's own summary, or
  /// pass an active linked student's UUID when called by their teacher.
  Future<StudentProfileSummary> fetchStudentProfileSummary({
    String? studentId,
  });

  /// Awards a motivational `teacher_award` badge to an active linked student.
  Future<EarnedBadge> awardStudentBadge({
    required String studentId,
    required String badgeCode,
    String? noteAr,
  });
}

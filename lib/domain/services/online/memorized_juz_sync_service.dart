import 'dart:math' as math;
import '../../../data/local/database/daos/student_dao.dart';
import '../../repositories/online/leaderboard_repository.dart';
import '../juz_quarter_progress_service.dart';

/// Best-effort sync of a linked student's completed juz count (0..30) from
/// local Drift DB (`JuzQuarterProgress` + `Students.totalCompletedJuz`) to
/// Supabase (`teacher_student_links.memorized_juz_count`).
///
/// Never throws on network/offline errors so local teacher workflows stay
/// resilient when offline.
class MemorizedJuzSyncService {
  MemorizedJuzSyncService({
    required StudentDao studentDao,
    required JuzQuarterProgressService juzQuarterProgressService,
    required LeaderboardRepository leaderboardRepo,
    required bool Function() isTeacherAuthenticated,
  })  : _studentDao = studentDao,
        _juzQuarterProgressService = juzQuarterProgressService,
        _leaderboardRepo = leaderboardRepo,
        _isTeacherAuthenticated = isTeacherAuthenticated;

  final StudentDao _studentDao;
  final JuzQuarterProgressService _juzQuarterProgressService;
  final LeaderboardRepository _leaderboardRepo;
  final bool Function() _isTeacherAuthenticated;

  /// Computes `max(completedJuzFromQuarters, student.totalCompletedJuz)` in
  /// `0..30` and pushes it to Supabase if the student is linked to a cloud
  /// account and the current user is an authenticated teacher.
  ///
  /// Returns the synced count on success, or `null` when skipped or offline.
  Future<int?> syncForLocalStudent(int localStudentId) async {
    if (!_isTeacherAuthenticated()) return null;

    final student = await _studentDao.getById(localStudentId);
    final cloudStudentId = student?.cloudStudentId;
    if (student == null || cloudStudentId == null || cloudStudentId.isEmpty) {
      return null;
    }

    final completedQuarters =
        await _juzQuarterProgressService.getCompleted(localStudentId);
    final fromQuarters =
        JuzQuarterProgressService.completedJuzCount(completedQuarters);
    final count = math.max(fromQuarters, student.totalCompletedJuz).clamp(0, 30);

    try {
      return await _leaderboardRepo.setStudentMemorizedJuz(
        studentId: cloudStudentId,
        juzCount: count,
      );
    } catch (_) {
      // Best-effort: never fail local Drift saves when offline or link ended.
      return null;
    }
  }
}

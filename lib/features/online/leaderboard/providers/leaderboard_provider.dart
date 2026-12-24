import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/online/leaderboard_entry.dart';
import '../../../../online_providers.dart';
import '../../relationships/providers/relationship_provider.dart';

/// Fetches the unified teacher-scoped leaderboard for the active user mode.
///
/// - In Teacher mode: requests the teacher's own leaderboard (`p_teacher_id = profile.id`).
/// - In Student mode (including dual-role users currently in Student mode):
///   resolves the student's active link and requests that teacher's leaderboard
///   (`p_teacher_id = link.teacherId`), returning `null` when unlinked.
final teacherLeaderboardProvider =
    FutureProvider.autoDispose<TeacherLeaderboard?>((ref) async {
  ref.watch(onlineRoleSwitchEpochProvider);
  final profile = ref.watch(onlineProfileProvider);
  if (profile == null) return null;

  final appMode = ref.watch(appModeProvider);
  final viewingAsStudent = (profile.isStudent && !profile.isTeacher) ||
      (profile.hasDualRole && appMode == AppMode.onlineStudent);

  final repo = ref.watch(leaderboardRepositoryProvider);

  if (viewingAsStudent) {
    final link = await ref.watch(studentActiveLinkProvider.future);
    if (link == null || !link.isActive) {
      return null;
    }
    return repo.fetchTeacherLeaderboard(teacherId: link.teacherId);
  }

  if (!profile.isTeacher) return null;
  return repo.fetchTeacherLeaderboard(teacherId: profile.id);
});

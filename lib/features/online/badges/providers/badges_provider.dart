import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/online/student_badge.dart';
import '../../../../online_providers.dart';

/// Fetches the 6 seeded teacher-award badge definitions.
final teacherAwardDefinitionsProvider =
    FutureProvider.autoDispose<List<BadgeDefinition>>((ref) async {
  ref.watch(onlineRoleSwitchEpochProvider);
  final profile = ref.watch(onlineProfileProvider);
  if (profile == null) return const [];
  return ref.watch(badgesRepositoryProvider).listTeacherAwardDefinitions();
});

/// Fetches a student's profile summary (rank, streaks, score, juz, earned &
/// locked badges). Pass `null` for the authenticated student's own profile, or
/// pass a linked student's `cloudStudentId` when viewed by their teacher.
final studentProfileSummaryProvider =
    FutureProvider.autoDispose.family<StudentProfileSummary?, String?>(
  (ref, cloudStudentId) async {
    ref.watch(onlineRoleSwitchEpochProvider);
    final profile = ref.watch(onlineProfileProvider);
    if (profile == null) return null;
    if (cloudStudentId == null && !profile.isStudent) return null;
    if (cloudStudentId != null &&
        cloudStudentId != profile.id &&
        !profile.isTeacher) {
      return null;
    }
    return ref
        .watch(badgesRepositoryProvider)
        .fetchStudentProfileSummary(studentId: cloudStudentId);
  },
);

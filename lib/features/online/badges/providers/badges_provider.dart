import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/online/student_badge.dart';
import '../../../../online_providers.dart';
import '../../dashboard/providers/swr_helpers.dart';

/// Fetches the 6 seeded teacher-award badge definitions.
final teacherAwardDefinitionsProvider =
    FutureProvider.autoDispose<List<BadgeDefinition>>((ref) async {
  ref.watch(onlineRoleSwitchEpochProvider);
  final profile = ref.watch(onlineProfileProvider);
  if (profile == null) return const [];
  return ref.watch(badgesRepositoryProvider).listTeacherAwardDefinitions();
});

class StudentProfileSummaryNotifier
    extends AutoDisposeFamilyAsyncNotifier<StudentProfileSummary?, String?> {
  @override
  Future<StudentProfileSummary?> build(String? arg) async {
    ref.watch(onlineRoleSwitchEpochProvider);
    final profile = ref.watch(onlineProfileProvider);
    if (profile == null) return null;
    if (arg == null && !profile.isStudent) return null;
    if (arg != null && arg != profile.id && !profile.isTeacher) {
      return null;
    }

    final repo = ref.read(badgesRepositoryProvider);
    // Only cache the signed-in student's own home summary.
    if (arg != null) {
      return repo.fetchStudentProfileSummary(studentId: arg);
    }

    var active = true;
    ref.onDispose(() => active = false);

    final cache = ref.read(homeSnapshotCacheProvider);
    return loadWithSwr<StudentProfileSummary?>(
      readCache: () => cache.loadStudentSummary(profile.id),
      fetchFresh: () => repo.fetchStudentProfileSummary(studentId: null),
      saveCache: (summary) async {
        if (summary != null) {
          await cache.saveStudentSummary(profile.id, summary);
        }
      },
      onFresh: (summary) => state = AsyncValue.data(summary),
      onError: (e, st) => state = AsyncValue.error(e, st),
      isActive: () => active,
    );
  }
}

/// Fetches a student's profile summary (rank, streaks, score, juz, earned &
/// locked badges). Pass `null` for the authenticated student's own profile, or
/// pass a linked student's `cloudStudentId` when viewed by their teacher.
final studentProfileSummaryProvider = AsyncNotifierProvider.autoDispose
    .family<StudentProfileSummaryNotifier, StudentProfileSummary?, String?>(
  StudentProfileSummaryNotifier.new,
);

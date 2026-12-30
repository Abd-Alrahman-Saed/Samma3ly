import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../data/local/database/app_database.dart';
import '../../../../domain/entities/online/teacher_student_link.dart';
import '../../../../online_providers.dart';
import '../../../../providers.dart';
import '../../auth/data/cached_online_session_store.dart';
import '../../dashboard/providers/swr_helpers.dart';

class TeacherRelationshipsState {
  const TeacherRelationshipsState({
    this.activeInviteCode,
    this.pendingLinks = const [],
    this.activeLinks = const [],
  });

  final InviteCode? activeInviteCode;
  final List<TeacherStudentLink> pendingLinks;
  final List<TeacherStudentLink> activeLinks;
}

final teacherRelationshipsProvider =
    FutureProvider.autoDispose<TeacherRelationshipsState>((ref) async {
  ref.watch(onlineRoleSwitchEpochProvider);
  final repo = ref.watch(relationshipRepositoryProvider);
  final code = await repo.fetchActiveInviteCode();
  final links = await repo.listTeacherLinks();
  return TeacherRelationshipsState(
    activeInviteCode: code,
    pendingLinks: links.where((l) => l.isPending).toList(),
    activeLinks: links.where((l) => l.isActive).toList(),
  );
});

class StudentActiveLinkNotifier
    extends AutoDisposeAsyncNotifier<TeacherStudentLink?> {
  @override
  Future<TeacherStudentLink?> build() async {
    ref.watch(onlineRoleSwitchEpochProvider);
    final profile = ref.watch(onlineProfileProvider);
    if (profile == null || !profile.isStudent) return null;

    var active = true;
    ref.onDispose(() => active = false);

    final store = ref.read(cachedOnlineSessionStoreProvider);
    final repo = ref.read(relationshipRepositoryProvider);
    final preloaded =
        CachedOnlineSessionStore.preloadedStudentLinkFor(profile.id);

    return loadWithSwr<TeacherStudentLink?>(
      preloaded: preloaded,
      readCache: () => store.loadStudentLink(profile.id),
      fetchFresh: repo.fetchStudentActiveOrPendingLink,
      saveCache: (link) async {
        if (link != null && link.isActive) {
          await store.saveStudentLink(link);
        } else {
          await store.clearStudentLink();
        }
      },
      onFresh: (link) => state = AsyncValue.data(link),
      onError: (e, st) => state = AsyncValue.error(e, st),
      isActive: () => active,
    );
  }
}

final studentActiveLinkProvider = AsyncNotifierProvider.autoDispose<
    StudentActiveLinkNotifier, TeacherStudentLink?>(
  StudentActiveLinkNotifier.new,
);

/// Coordinates 1-to-1 local student linking during teacher approval (`RULE-006`).
class RelationshipApprovalService {
  RelationshipApprovalService({
    required this.ref,
  });

  final Ref ref;

  Future<Student?> findReturningLocalStudent(String cloudStudentId) {
    return ref.read(studentDaoProvider).findByCloudStudentId(cloudStudentId);
  }

  Future<List<Student>> listUnlinkedLocalStudents() {
    return ref.read(studentDaoProvider).listUnlinked();
  }

  /// Approves [link] on server and binds 1-to-1 to either [existingLocalStudentId]
  /// or (when [createNew] is true) a newly created local student named [newLocalStudentName].
  /// Validates preconditions BEFORE server approval and inserts new local rows
  /// AFTER server approval so failed RPCs leave zero orphan students (`RULE-006`, `NFR-009`).
  Future<TeacherStudentLink> approveAndBindLocalStudent({
    required TeacherStudentLink link,
    int? existingLocalStudentId,
    bool createNew = false,
    String? newLocalStudentName,
  }) async {
    final studentDao = ref.read(studentDaoProvider);
    final returning = await studentDao.findByCloudStudentId(link.studentId);

    // Pre-validate before calling server RPC.
    int? targetLocalId;
    String? validatedNewName;

    if (returning != null) {
      if (createNew ||
          (existingLocalStudentId != null &&
              existingLocalStudentId != returning.id)) {
        throw const AppError.conflict(
          message:
              'هذا الطالب مرتبط سابقاً بسجل محلي موجود؛ يرجى إعادة ربطه بنفس السجل.',
        );
      }
      targetLocalId = returning.id;
    } else if (createNew) {
      final trimmed = (newLocalStudentName ?? '').trim();
      if (trimmed.isEmpty) {
        throw const AppError.validation(
          message: 'يرجى إدخال اسم الطالب المحلي الجديد.',
        );
      }
      validatedNewName = trimmed;
    } else {
      if (existingLocalStudentId == null) {
        throw const AppError.validation(
          message: 'يرجى اختيار طالب محلي أو تفعيل خيار إنشاء طالب جديد.',
        );
      }
      final existing = await studentDao.getById(existingLocalStudentId);
      if (existing == null) {
        throw const AppError.validation(message: 'الطالب المحلي غير موجود.');
      }
      if (existing.cloudStudentId != null &&
          existing.cloudStudentId != link.studentId) {
        throw const AppError.conflict(
          message: 'هذا الطالب المحلي مرتبط بالفعل بحساب سحابي آخر.',
        );
      }
      targetLocalId = existing.id;
    }

    // Approve on server first so failed RPC never leaves an orphan local student.
    final approved = await ref
        .read(relationshipRepositoryProvider)
        .respondConnectionRequest(linkId: link.id, approve: true);

    final localId = targetLocalId ??
        await studentDao.insert(
          StudentsCompanion.insert(
            fullName: validatedNewName!,
            age: 0,
            phone: '',
            address: '',
          ),
        );

    await studentDao.linkCloudStudent(
      localStudentId: localId,
      cloudStudentId: link.studentId,
      cloudLinkId: approved.id,
    );

    // Best-effort initial sync of existing local memorized juz count to cloud.
    if (targetLocalId != null) {
      await ref
          .read(memorizedJuzSyncServiceProvider)
          .syncForLocalStudent(localId);
    }

    return approved;
  }

  /// Ensures a 1-to-1 local Drift student mirror exists for an active online
  /// [link] (e.g., when the teacher signs in on a fresh device), so local
  /// features like memorization quarters, goals, schedules, and sessions work
  /// seamlessly when opening `StudentDetailsScreen`.
  Future<Student> ensureLocalStudentForLink(TeacherStudentLink link) async {
    final studentDao = ref.read(studentDaoProvider);
    final existing = await studentDao.findByCloudStudentId(link.studentId);
    if (existing != null) {
      if (existing.cloudLinkId != link.id) {
        await studentDao.linkCloudStudent(
          localStudentId: existing.id,
          cloudStudentId: link.studentId,
          cloudLinkId: link.id,
        );
      }
      return existing;
    }

    final displayName = (link.studentDisplayName ?? '').trim();
    final localId = await studentDao.insert(
      StudentsCompanion.insert(
        fullName: displayName.isNotEmpty ? displayName : 'طالب أونلاين',
        age: 0,
        phone: '',
        address: '',
      ),
    );
    await studentDao.linkCloudStudent(
      localStudentId: localId,
      cloudStudentId: link.studentId,
      cloudLinkId: link.id,
    );
    final created = await studentDao.getById(localId);
    return created!;
  }
}

final relationshipApprovalServiceProvider =
    Provider<RelationshipApprovalService>(
  (ref) => RelationshipApprovalService(ref: ref),
);

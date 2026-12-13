import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/app_error.dart';
import '../../../../data/local/database/app_database.dart';
import '../../../../domain/entities/online/teacher_student_link.dart';
import '../../../../online_providers.dart';
import '../../../../providers.dart';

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

final studentActiveLinkProvider =
    FutureProvider.autoDispose<TeacherStudentLink?>((ref) async {
  ref.watch(onlineRoleSwitchEpochProvider);
  return ref.watch(relationshipRepositoryProvider).fetchStudentActiveOrPendingLink();
});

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
  /// or a newly created local student named [newLocalStudentName].
  /// Never uploads local student PII (phone/address) to cloud (`NFR-009`).
  Future<TeacherStudentLink> approveAndBindLocalStudent({
    required TeacherStudentLink link,
    int? existingLocalStudentId,
    String? newLocalStudentName,
  }) async {
    final studentDao = ref.read(studentDaoProvider);
    int localId;

    if (existingLocalStudentId != null) {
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
      localId = existing.id;
    } else {
      final trimmed = (newLocalStudentName ?? link.studentDisplayName ?? '').trim();
      if (trimmed.isEmpty) {
        throw const AppError.validation(
          message: 'يرجى اختيار طالب محلي أو إدخال اسم طالب جديد.',
        );
      }
      localId = await studentDao.insert(
        StudentsCompanion.insert(
          fullName: trimmed,
          age: 0,
          phone: '',
          address: '',
        ),
      );
    }

    final approved = await ref
        .read(relationshipRepositoryProvider)
        .respondConnectionRequest(linkId: link.id, approve: true);

    await studentDao.linkCloudStudent(
      localStudentId: localId,
      cloudStudentId: link.studentId,
      cloudLinkId: approved.id,
    );

    return approved;
  }
}

final relationshipApprovalServiceProvider =
    Provider<RelationshipApprovalService>(
  (ref) => RelationshipApprovalService(ref: ref),
);

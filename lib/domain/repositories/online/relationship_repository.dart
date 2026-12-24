import '../../entities/online/teacher_student_link.dart';

abstract interface class RelationshipRepository {
  Future<InviteCode> generateInviteCode();
  Future<InviteCode?> fetchActiveInviteCode();
  Future<String> lookupInviteCode(String code);
  Future<TeacherStudentLink> redeemInviteCode(String code);
  Future<TeacherStudentLink> respondConnectionRequest({
    required String linkId,
    required bool approve,
    String? reason,
  });
  Future<void> cancelConnectionRequest(String linkId);
  Future<void> terminateLink(String linkId);
  Future<List<TeacherStudentLink>> listTeacherLinks({LinkStatus? status});
  Future<TeacherStudentLink?> fetchStudentActiveOrPendingLink();
  Future<List<TeacherStudentLink>> listStudentLinkHistory();
}

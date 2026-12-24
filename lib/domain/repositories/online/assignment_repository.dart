import '../../entities/online/quran_portion.dart';
import '../../entities/online/recitation_assignment.dart';

abstract interface class AssignmentRepository {
  Future<RecitationAssignment> upsertAssignment({
    String? assignmentId,
    required String studentId,
    required QuranPortion portion,
    DateTime? dueDate,
    String? instructions,
  });

  Future<void> cancelAssignment(String assignmentId);

  Future<List<RecitationAssignment>> listTeacherAssignments({
    String? studentId,
    AssignmentStatus? status,
    int offset = 0,
    int limit = 20,
  });

  Future<List<RecitationAssignment>> listStudentAssignments({
    AssignmentStatus? status,
    int offset = 0,
    int limit = 20,
  });
}

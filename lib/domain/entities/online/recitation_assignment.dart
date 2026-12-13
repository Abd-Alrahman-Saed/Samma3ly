import 'package:freezed_annotation/freezed_annotation.dart';
import 'quran_portion.dart';

part 'recitation_assignment.freezed.dart';
part 'recitation_assignment.g.dart';

enum AssignmentStatus {
  @JsonValue('assigned')
  assigned,
  @JsonValue('submitted')
  submitted,
  @JsonValue('needs_repeat')
  needsRepeat,
  @JsonValue('completed')
  completed,
  @JsonValue('cancelled')
  cancelled,
}

extension AssignmentStatusX on AssignmentStatus {
  String get arabicLabel => switch (this) {
        AssignmentStatus.assigned => 'مطلوب',
        AssignmentStatus.submitted => 'تم التسليم',
        AssignmentStatus.needsRepeat => 'يُعاد',
        AssignmentStatus.completed => 'مكتمل',
        AssignmentStatus.cancelled => 'ملغي',
      };
}

@freezed
abstract class RecitationAssignment with _$RecitationAssignment {
  const factory RecitationAssignment({
    required String id,
    required String linkId,
    required String teacherId,
    required String studentId,
    required QuranPortion portion,
    required AssignmentStatus status,
    String? studentDisplayName,
    String? teacherDisplayName,
    DateTime? dueDate,
    String? instructions,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _RecitationAssignment;

  const RecitationAssignment._();

  bool get canTeacherEdit => status == AssignmentStatus.assigned;
  bool get canTeacherCancel =>
      status == AssignmentStatus.assigned ||
      status == AssignmentStatus.submitted ||
      status == AssignmentStatus.needsRepeat;
  bool get canStudentSubmit =>
      status == AssignmentStatus.assigned ||
      status == AssignmentStatus.needsRepeat;

  factory RecitationAssignment.fromJson(Map<String, dynamic> json) =>
      _$RecitationAssignmentFromJson(json);
}

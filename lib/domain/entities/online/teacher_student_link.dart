import 'package:freezed_annotation/freezed_annotation.dart';

part 'teacher_student_link.freezed.dart';
part 'teacher_student_link.g.dart';

enum LinkStatus {
  @JsonValue('pending')
  pending,
  @JsonValue('active')
  active,
  @JsonValue('rejected')
  rejected,
  @JsonValue('cancelled')
  cancelled,
  @JsonValue('ended')
  ended,
}

@freezed
abstract class InviteCode with _$InviteCode {
  const factory InviteCode({
    required String code,
    required DateTime createdAt,
    DateTime? revokedAt,
  }) = _InviteCode;

  factory InviteCode.fromJson(Map<String, dynamic> json) =>
      _$InviteCodeFromJson(json);
}

@freezed
abstract class TeacherStudentLink with _$TeacherStudentLink {
  const factory TeacherStudentLink({
    required String id,
    required String teacherId,
    required String studentId,
    required LinkStatus status,
    String? teacherDisplayName,
    String? studentDisplayName,
    String? rejectionReason,
    String? endedBy,
    @Default(0) int memorizedJuzCount,
    DateTime? createdAt,
    DateTime? approvedAt,
    DateTime? endedAt,
  }) = _TeacherStudentLink;

  const TeacherStudentLink._();

  bool get isActive => status == LinkStatus.active;
  bool get isPending => status == LinkStatus.pending;
  bool get isEnded => status == LinkStatus.ended;

  factory TeacherStudentLink.fromJson(Map<String, dynamic> json) =>
      _$TeacherStudentLinkFromJson(json);
}

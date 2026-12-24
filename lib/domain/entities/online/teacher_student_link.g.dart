// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'teacher_student_link.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_InviteCode _$InviteCodeFromJson(Map<String, dynamic> json) => _InviteCode(
      code: json['code'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      revokedAt: json['revokedAt'] == null
          ? null
          : DateTime.parse(json['revokedAt'] as String),
    );

Map<String, dynamic> _$InviteCodeToJson(_InviteCode instance) =>
    <String, dynamic>{
      'code': instance.code,
      'createdAt': instance.createdAt.toIso8601String(),
      'revokedAt': instance.revokedAt?.toIso8601String(),
    };

_TeacherStudentLink _$TeacherStudentLinkFromJson(Map<String, dynamic> json) =>
    _TeacherStudentLink(
      id: json['id'] as String,
      teacherId: json['teacherId'] as String,
      studentId: json['studentId'] as String,
      status: $enumDecode(_$LinkStatusEnumMap, json['status']),
      teacherDisplayName: json['teacherDisplayName'] as String?,
      studentDisplayName: json['studentDisplayName'] as String?,
      rejectionReason: json['rejectionReason'] as String?,
      endedBy: json['endedBy'] as String?,
      memorizedJuzCount: (json['memorizedJuzCount'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
      approvedAt: json['approvedAt'] == null
          ? null
          : DateTime.parse(json['approvedAt'] as String),
      endedAt: json['endedAt'] == null
          ? null
          : DateTime.parse(json['endedAt'] as String),
    );

Map<String, dynamic> _$TeacherStudentLinkToJson(_TeacherStudentLink instance) =>
    <String, dynamic>{
      'id': instance.id,
      'teacherId': instance.teacherId,
      'studentId': instance.studentId,
      'status': _$LinkStatusEnumMap[instance.status]!,
      'teacherDisplayName': instance.teacherDisplayName,
      'studentDisplayName': instance.studentDisplayName,
      'rejectionReason': instance.rejectionReason,
      'endedBy': instance.endedBy,
      'memorizedJuzCount': instance.memorizedJuzCount,
      'createdAt': instance.createdAt?.toIso8601String(),
      'approvedAt': instance.approvedAt?.toIso8601String(),
      'endedAt': instance.endedAt?.toIso8601String(),
    };

const _$LinkStatusEnumMap = {
  LinkStatus.pending: 'pending',
  LinkStatus.active: 'active',
  LinkStatus.rejected: 'rejected',
  LinkStatus.cancelled: 'cancelled',
  LinkStatus.ended: 'ended',
};

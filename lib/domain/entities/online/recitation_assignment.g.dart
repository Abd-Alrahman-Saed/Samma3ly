// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recitation_assignment.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RecitationAssignment _$RecitationAssignmentFromJson(
        Map<String, dynamic> json) =>
    _RecitationAssignment(
      id: json['id'] as String,
      linkId: json['linkId'] as String,
      teacherId: json['teacherId'] as String,
      studentId: json['studentId'] as String,
      portion: QuranPortion.fromJson(json['portion'] as Map<String, dynamic>),
      status: $enumDecode(_$AssignmentStatusEnumMap, json['status']),
      studentDisplayName: json['studentDisplayName'] as String?,
      teacherDisplayName: json['teacherDisplayName'] as String?,
      dueDate: json['dueDate'] == null
          ? null
          : DateTime.parse(json['dueDate'] as String),
      instructions: json['instructions'] as String?,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$RecitationAssignmentToJson(
        _RecitationAssignment instance) =>
    <String, dynamic>{
      'id': instance.id,
      'linkId': instance.linkId,
      'teacherId': instance.teacherId,
      'studentId': instance.studentId,
      'portion': instance.portion,
      'status': _$AssignmentStatusEnumMap[instance.status]!,
      'studentDisplayName': instance.studentDisplayName,
      'teacherDisplayName': instance.teacherDisplayName,
      'dueDate': instance.dueDate?.toIso8601String(),
      'instructions': instance.instructions,
      'createdAt': instance.createdAt?.toIso8601String(),
      'updatedAt': instance.updatedAt?.toIso8601String(),
    };

const _$AssignmentStatusEnumMap = {
  AssignmentStatus.assigned: 'assigned',
  AssignmentStatus.submitted: 'submitted',
  AssignmentStatus.needsRepeat: 'needs_repeat',
  AssignmentStatus.completed: 'completed',
  AssignmentStatus.cancelled: 'cancelled',
};

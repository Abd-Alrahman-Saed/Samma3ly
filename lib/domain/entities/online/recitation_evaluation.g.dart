// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recitation_evaluation.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RecitationEvaluation _$RecitationEvaluationFromJson(
        Map<String, dynamic> json) =>
    _RecitationEvaluation(
      id: json['id'] as String,
      submissionId: json['submissionId'] as String,
      teacherId: json['teacherId'] as String,
      studentId: json['studentId'] as String,
      status: $enumDecode(_$EvaluationStatusEnumMap, json['status']),
      recitationOutcome: json['recitationOutcome'] as String?,
      memorizationScore: (json['memorizationScore'] as num?)?.toDouble(),
      tajweedScore: (json['tajweedScore'] as num?)?.toDouble(),
      fluencyScore: (json['fluencyScore'] as num?)?.toDouble(),
      accuracyScore: (json['accuracyScore'] as num?)?.toDouble(),
      finalScore: (json['finalScore'] as num?)?.toDouble(),
      generalNotes: json['generalNotes'] as String?,
      editVersion: (json['editVersion'] as num?)?.toInt() ?? 0,
      publishedAt: json['publishedAt'] == null
          ? null
          : DateTime.parse(json['publishedAt'] as String),
      editedAt: json['editedAt'] == null
          ? null
          : DateTime.parse(json['editedAt'] as String),
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
      timestampNotes: (json['timestampNotes'] as List<dynamic>?)
              ?.map((e) => TimestampNote.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <TimestampNote>[],
    );

Map<String, dynamic> _$RecitationEvaluationToJson(
        _RecitationEvaluation instance) =>
    <String, dynamic>{
      'id': instance.id,
      'submissionId': instance.submissionId,
      'teacherId': instance.teacherId,
      'studentId': instance.studentId,
      'status': _$EvaluationStatusEnumMap[instance.status]!,
      'recitationOutcome': instance.recitationOutcome,
      'memorizationScore': instance.memorizationScore,
      'tajweedScore': instance.tajweedScore,
      'fluencyScore': instance.fluencyScore,
      'accuracyScore': instance.accuracyScore,
      'finalScore': instance.finalScore,
      'generalNotes': instance.generalNotes,
      'editVersion': instance.editVersion,
      'publishedAt': instance.publishedAt?.toIso8601String(),
      'editedAt': instance.editedAt?.toIso8601String(),
      'createdAt': instance.createdAt?.toIso8601String(),
      'updatedAt': instance.updatedAt?.toIso8601String(),
      'timestampNotes': instance.timestampNotes,
    };

const _$EvaluationStatusEnumMap = {
  EvaluationStatus.draft: 'draft',
  EvaluationStatus.published: 'published',
};

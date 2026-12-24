// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recitation_submission.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RecitationSubmission _$RecitationSubmissionFromJson(
        Map<String, dynamic> json) =>
    _RecitationSubmission(
      id: json['id'] as String,
      clientSubmissionId: json['clientSubmissionId'] as String,
      linkId: json['linkId'] as String,
      teacherId: json['teacherId'] as String,
      studentId: json['studentId'] as String,
      studentDisplayName: json['studentDisplayName'] as String?,
      teacherDisplayName: json['teacherDisplayName'] as String?,
      assignmentId: json['assignmentId'] as String?,
      parentSubmissionId: json['parentSubmissionId'] as String?,
      attemptNumber: (json['attemptNumber'] as num?)?.toInt() ?? 1,
      submissionMode: $enumDecodeNullable(
              _$SubmissionModeEnumMap, json['submissionMode']) ??
          SubmissionMode.audioRecording,
      portion: QuranPortion.fromJson(json['portion'] as Map<String, dynamic>),
      studentNotes: json['studentNotes'] as String?,
      status: $enumDecode(_$SubmissionStatusEnumMap, json['status']),
      audioStoragePath: json['audioStoragePath'] as String?,
      audioSizeBytes: (json['audioSizeBytes'] as num?)?.toInt(),
      audioDurationSec: (json['audioDurationSec'] as num?)?.toInt(),
      audioMimeType: json['audioMimeType'] as String? ?? 'audio/mp4',
      audioStatus: $enumDecode(_$AudioStatusEnumMap, json['audioStatus']),
      audioExpiresAt: json['audioExpiresAt'] == null
          ? null
          : DateTime.parse(json['audioExpiresAt'] as String),
      reminderStage: (json['reminderStage'] as num?)?.toInt() ?? 0,
      submittedAt: DateTime.parse(json['submittedAt'] as String),
      reviewStartedAt: json['reviewStartedAt'] == null
          ? null
          : DateTime.parse(json['reviewStartedAt'] as String),
      evaluatedAt: json['evaluatedAt'] == null
          ? null
          : DateTime.parse(json['evaluatedAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
      publishedOutcome: json['publishedOutcome'] as String?,
    );

Map<String, dynamic> _$RecitationSubmissionToJson(
        _RecitationSubmission instance) =>
    <String, dynamic>{
      'id': instance.id,
      'clientSubmissionId': instance.clientSubmissionId,
      'linkId': instance.linkId,
      'teacherId': instance.teacherId,
      'studentId': instance.studentId,
      'studentDisplayName': instance.studentDisplayName,
      'teacherDisplayName': instance.teacherDisplayName,
      'assignmentId': instance.assignmentId,
      'parentSubmissionId': instance.parentSubmissionId,
      'attemptNumber': instance.attemptNumber,
      'submissionMode': _$SubmissionModeEnumMap[instance.submissionMode]!,
      'portion': instance.portion,
      'studentNotes': instance.studentNotes,
      'status': _$SubmissionStatusEnumMap[instance.status]!,
      'audioStoragePath': instance.audioStoragePath,
      'audioSizeBytes': instance.audioSizeBytes,
      'audioDurationSec': instance.audioDurationSec,
      'audioMimeType': instance.audioMimeType,
      'audioStatus': _$AudioStatusEnumMap[instance.audioStatus]!,
      'audioExpiresAt': instance.audioExpiresAt?.toIso8601String(),
      'reminderStage': instance.reminderStage,
      'submittedAt': instance.submittedAt.toIso8601String(),
      'reviewStartedAt': instance.reviewStartedAt?.toIso8601String(),
      'evaluatedAt': instance.evaluatedAt?.toIso8601String(),
      'updatedAt': instance.updatedAt?.toIso8601String(),
      'publishedOutcome': instance.publishedOutcome,
    };

const _$SubmissionModeEnumMap = {
  SubmissionMode.audioRecording: 'audio_recording',
  SubmissionMode.liveCall: 'live_call',
};

const _$SubmissionStatusEnumMap = {
  SubmissionStatus.submitted: 'submitted',
  SubmissionStatus.inReview: 'in_review',
  SubmissionStatus.evaluated: 'evaluated',
  SubmissionStatus.withdrawn: 'withdrawn',
  SubmissionStatus.cancelled: 'cancelled',
  SubmissionStatus.expired: 'expired',
};

const _$AudioStatusEnumMap = {
  AudioStatus.available: 'available',
  AudioStatus.expired: 'expired',
  AudioStatus.deleted: 'deleted',
  AudioStatus.none: 'none',
};

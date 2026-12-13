// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recitation_draft.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RecitationDraft _$RecitationDraftFromJson(Map<String, dynamic> json) =>
    _RecitationDraft(
      clientSubmissionId: json['clientSubmissionId'] as String,
      ownerCloudUserId: json['ownerCloudUserId'] as String,
      linkId: json['linkId'] as String?,
      assignmentId: json['assignmentId'] as String?,
      parentSubmissionId: json['parentSubmissionId'] as String?,
      portion: QuranPortion.fromJson(json['portion'] as Map<String, dynamic>),
      studentNotes: json['studentNotes'] as String?,
      localAudioPath: json['localAudioPath'] as String,
      audioDurationSec: (json['audioDurationSec'] as num).toInt(),
      audioSizeBytes: (json['audioSizeBytes'] as num).toInt(),
      syncStatus:
          $enumDecodeNullable(_$DraftSyncStatusEnumMap, json['syncStatus']) ??
              DraftSyncStatus.draftLocal,
      lastError: json['lastError'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$RecitationDraftToJson(_RecitationDraft instance) =>
    <String, dynamic>{
      'clientSubmissionId': instance.clientSubmissionId,
      'ownerCloudUserId': instance.ownerCloudUserId,
      'linkId': instance.linkId,
      'assignmentId': instance.assignmentId,
      'parentSubmissionId': instance.parentSubmissionId,
      'portion': instance.portion,
      'studentNotes': instance.studentNotes,
      'localAudioPath': instance.localAudioPath,
      'audioDurationSec': instance.audioDurationSec,
      'audioSizeBytes': instance.audioSizeBytes,
      'syncStatus': _$DraftSyncStatusEnumMap[instance.syncStatus]!,
      'lastError': instance.lastError,
      'createdAt': instance.createdAt.toIso8601String(),
      'updatedAt': instance.updatedAt.toIso8601String(),
    };

const _$DraftSyncStatusEnumMap = {
  DraftSyncStatus.draftLocal: 'draft_local',
  DraftSyncStatus.uploading: 'uploading',
  DraftSyncStatus.uploadFailed: 'upload_failed',
};

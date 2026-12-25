// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'online_notification.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_OnlineNotification _$OnlineNotificationFromJson(Map<String, dynamic> json) =>
    _OnlineNotification(
      id: json['id'] as String,
      recipientId: json['recipientId'] as String,
      type: $enumDecode(_$NotificationEventTypeEnumMap, json['type']),
      titleAr: json['titleAr'] as String,
      bodyAr: json['bodyAr'] as String,
      entityType: json['entityType'] as String?,
      entityId: json['entityId'] as String?,
      readAt: json['readAt'] == null
          ? null
          : DateTime.parse(json['readAt'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$OnlineNotificationToJson(_OnlineNotification instance) =>
    <String, dynamic>{
      'id': instance.id,
      'recipientId': instance.recipientId,
      'type': _$NotificationEventTypeEnumMap[instance.type]!,
      'titleAr': instance.titleAr,
      'bodyAr': instance.bodyAr,
      'entityType': instance.entityType,
      'entityId': instance.entityId,
      'readAt': instance.readAt?.toIso8601String(),
      'createdAt': instance.createdAt.toIso8601String(),
    };

const _$NotificationEventTypeEnumMap = {
  NotificationEventType.connectionRequested: 'connection_requested',
  NotificationEventType.connectionApproved: 'connection_approved',
  NotificationEventType.connectionRejected: 'connection_rejected',
  NotificationEventType.relationshipEnded: 'relationship_ended',
  NotificationEventType.assignmentCreated: 'assignment_created',
  NotificationEventType.submissionReceived: 'submission_received',
  NotificationEventType.evaluationPublished: 'evaluation_published',
  NotificationEventType.evaluationEdited: 'evaluation_edited',
  NotificationEventType.retakeRequested: 'retake_requested',
  NotificationEventType.pendingReviewReminder: 'pending_review_reminder',
  NotificationEventType.audioExpiryWarning: 'audio_expiry_warning',
  NotificationEventType.storageQuotaWarning: 'storage_quota_warning',
  NotificationEventType.badgeEarned: 'badge_earned',
  NotificationEventType.memorizationReminder: 'memorization_reminder',
  NotificationEventType.revisionReminder: 'revision_reminder',
  NotificationEventType.streakWarning: 'streak_warning',
  NotificationEventType.teacherEvaluationReminder:
      'teacher_evaluation_reminder',
  NotificationEventType.teacherPendingReminder: 'teacher_pending_reminder',
  NotificationEventType.teacherAchievement: 'teacher_achievement',
  NotificationEventType.appUpdateAvailable: 'app_update_available',
};

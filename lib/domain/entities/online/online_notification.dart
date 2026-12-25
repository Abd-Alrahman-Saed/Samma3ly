import 'package:freezed_annotation/freezed_annotation.dart';

part 'online_notification.freezed.dart';
part 'online_notification.g.dart';

enum NotificationEventType {
  @JsonValue('connection_requested')
  connectionRequested,
  @JsonValue('connection_approved')
  connectionApproved,
  @JsonValue('connection_rejected')
  connectionRejected,
  @JsonValue('relationship_ended')
  relationshipEnded,
  @JsonValue('assignment_created')
  assignmentCreated,
  @JsonValue('submission_received')
  submissionReceived,
  @JsonValue('evaluation_published')
  evaluationPublished,
  @JsonValue('evaluation_edited')
  evaluationEdited,
  @JsonValue('retake_requested')
  retakeRequested,
  @JsonValue('pending_review_reminder')
  pendingReviewReminder,
  @JsonValue('audio_expiry_warning')
  audioExpiryWarning,
  @JsonValue('storage_quota_warning')
  storageQuotaWarning,
  @JsonValue('badge_earned')
  badgeEarned,
  @JsonValue('memorization_reminder')
  memorizationReminder,
  @JsonValue('revision_reminder')
  revisionReminder,
  @JsonValue('streak_warning')
  streakWarning,
  @JsonValue('teacher_evaluation_reminder')
  teacherEvaluationReminder,
  @JsonValue('teacher_pending_reminder')
  teacherPendingReminder,
  @JsonValue('teacher_achievement')
  teacherAchievement,
  @JsonValue('app_update_available')
  appUpdateAvailable,
}

@freezed
abstract class OnlineNotification with _$OnlineNotification {
  const factory OnlineNotification({
    required String id,
    required String recipientId,
    required NotificationEventType type,
    required String titleAr,
    required String bodyAr,
    String? entityType,
    String? entityId,
    DateTime? readAt,
    required DateTime createdAt,
  }) = _OnlineNotification;

  const OnlineNotification._();

  bool get isRead => readAt != null;

  factory OnlineNotification.fromJson(Map<String, dynamic> json) =>
      _$OnlineNotificationFromJson(json);
}

import '../../../domain/entities/online/online_notification.dart';

/// Maps all 12 notification event types to their authoritative `go_router`
/// deep-link routes (`TECHNICAL_SPECIFICATION.md §9.1`).
abstract final class NotificationDeepLink {
  static const Map<String, NotificationEventType> _typeByWireName = {
    'connection_requested': NotificationEventType.connectionRequested,
    'connection_approved': NotificationEventType.connectionApproved,
    'connection_rejected': NotificationEventType.connectionRejected,
    'relationship_ended': NotificationEventType.relationshipEnded,
    'assignment_created': NotificationEventType.assignmentCreated,
    'submission_received': NotificationEventType.submissionReceived,
    'evaluation_published': NotificationEventType.evaluationPublished,
    'evaluation_edited': NotificationEventType.evaluationEdited,
    'retake_requested': NotificationEventType.retakeRequested,
    'pending_review_reminder': NotificationEventType.pendingReviewReminder,
    'audio_expiry_warning': NotificationEventType.audioExpiryWarning,
    'storage_quota_warning': NotificationEventType.storageQuotaWarning,
    'badge_earned': NotificationEventType.badgeEarned,
    'memorization_reminder': NotificationEventType.memorizationReminder,
    'revision_reminder': NotificationEventType.revisionReminder,
    'streak_warning': NotificationEventType.streakWarning,
    'teacher_evaluation_reminder':
        NotificationEventType.teacherEvaluationReminder,
    'teacher_pending_reminder': NotificationEventType.teacherPendingReminder,
    'teacher_achievement': NotificationEventType.teacherAchievement,
    'app_update_available': NotificationEventType.appUpdateAvailable,
  };

  static NotificationEventType? parseType(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    return _typeByWireName[raw];
  }

  /// Resolves the target `go_router` route for an [OnlineNotification].
  static String routeForNotification(OnlineNotification notification) {
    return routeFor(type: notification.type, entityId: notification.entityId);
  }

  /// Resolves the target `go_router` route for a typed event and optional entity ID.
  static String routeFor({
    required NotificationEventType type,
    String? entityId,
  }) {
    final cleanId = entityId?.trim();
    final hasId = cleanId != null && cleanId.isNotEmpty;

    return switch (type) {
      NotificationEventType.connectionRequested => '/online/teacher/students',
      NotificationEventType.connectionApproved => '/student',
      NotificationEventType.connectionRejected => '/student/profile',
      NotificationEventType.relationshipEnded => '/online/notifications',
      NotificationEventType.assignmentCreated => '/student/assignments',
      NotificationEventType.submissionReceived =>
        hasId ? '/online/teacher/submissions/$cleanId' : '/online/teacher/inbox',
      NotificationEventType.evaluationPublished =>
        hasId ? '/student/submissions/$cleanId' : '/student/submissions',
      NotificationEventType.evaluationEdited =>
        hasId ? '/student/submissions/$cleanId' : '/student/submissions',
      NotificationEventType.retakeRequested =>
        hasId ? '/student/submissions/$cleanId' : '/student/submissions',
      NotificationEventType.pendingReviewReminder => '/online/teacher/inbox',
      NotificationEventType.audioExpiryWarning => '/online/notifications',
      NotificationEventType.storageQuotaWarning => '/online/operator-health',
      NotificationEventType.badgeEarned => '/student/portfolio',
      NotificationEventType.memorizationReminder => '/student/record',
      NotificationEventType.revisionReminder => '/student/record',
      NotificationEventType.streakWarning => '/student/record',
      NotificationEventType.teacherEvaluationReminder =>
        '/online/teacher/inbox',
      NotificationEventType.teacherPendingReminder => '/online/teacher/inbox',
      NotificationEventType.teacherAchievement => '/online/teacher/inbox',
      NotificationEventType.appUpdateAvailable => '/settings',
    };
  }

  /// Resolves the target `go_router` route from an FCM `data` payload map
  /// (`{type, entity_type, entity_id}`) sent by `dispatch-push`.
  static String routeFromFcmData(Map<String, dynamic> data) {
    final rawType = data['type']?.toString();
    final parsed = parseType(rawType);
    if (parsed == null) return '/online/notifications';
    final rawEntityId = data['entity_id']?.toString();
    return routeFor(type: parsed, entityId: rawEntityId);
  }
}

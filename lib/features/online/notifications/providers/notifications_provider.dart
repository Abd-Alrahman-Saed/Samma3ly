import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../domain/entities/online/online_notification.dart';
import '../../../../domain/repositories/online/online_notification_repository.dart';
import '../../../../online_providers.dart';
import '../../assignments/screens/student_assignments_screen.dart';
import '../../assignments/screens/teacher_assignments_screen.dart';
import '../../badges/providers/badges_provider.dart';
import '../../leaderboard/providers/leaderboard_provider.dart';
import '../../relationships/providers/relationship_provider.dart';
import '../../settings/app_update_provider.dart';
import '../notification_deep_link.dart';

/// Incremented whenever a Realtime notification signals new/updated teacher
/// inbox activity (`submission_received`, `pending_review_reminder`, `relationship_ended`).
final teacherInboxRefreshTickProvider = StateProvider<int>((ref) => 0);

/// Incremented whenever a Realtime notification signals updated student
/// submission/evaluation state (`evaluation_published`, `evaluation_edited`,
/// `retake_requested`, `audio_expiry_warning`).
final studentSubmissionsRefreshTickProvider = StateProvider<int>((ref) => 0);

class NotificationsState {
  const NotificationsState({
    this.items = const [],
    this.unreadCount = 0,
    this.loading = false,
    this.loadingMore = false,
    this.hasMore = true,
    this.error,
  });

  final List<OnlineNotification> items;
  final int unreadCount;
  final bool loading;
  final bool loadingMore;
  final bool hasMore;
  final Object? error;

  NotificationsState copyWith({
    List<OnlineNotification>? items,
    int? unreadCount,
    bool? loading,
    bool? loadingMore,
    bool? hasMore,
    Object? error,
    bool clearError = false,
  }) {
    return NotificationsState(
      items: items ?? this.items,
      unreadCount: unreadCount ?? this.unreadCount,
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      hasMore: hasMore ?? this.hasMore,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class NotificationsNotifier extends StateNotifier<NotificationsState> {
  NotificationsNotifier(
    this._repo, {
    void Function(OnlineNotification incoming)? onIncomingEvent,
  })  : _onIncomingEvent = onIncomingEvent,
        super(const NotificationsState()) {
    _sub = _repo.watchIncomingNotifications().listen(_onIncoming);
  }

  static const int pageSize = 20;

  final OnlineNotificationRepository _repo;
  final void Function(OnlineNotification incoming)? _onIncomingEvent;
  StreamSubscription<OnlineNotification>? _sub;

  void _onIncoming(OnlineNotification incoming) {
    if (!mounted) return;
    final alreadyExists = state.items.any((n) => n.id == incoming.id);
    if (!alreadyExists) {
      state = state.copyWith(
        items: [incoming, ...state.items],
        unreadCount:
            incoming.isRead ? state.unreadCount : state.unreadCount + 1,
      );
    }
    _onIncomingEvent?.call(incoming);
  }

  Future<void> refresh() async {
    if (!mounted) return;
    state = state.copyWith(loading: true, clearError: true);
    try {
      final results = await Future.wait([
        _repo.listNotifications(offset: 0, limit: pageSize),
        _repo.countUnread(),
      ]);
      if (!mounted) return;
      final items = results[0] as List<OnlineNotification>;
      final unread = results[1] as int;
      state = state.copyWith(
        items: items,
        unreadCount: unread,
        loading: false,
        hasMore: items.length >= pageSize,
        clearError: true,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(loading: false, error: e);
    }
  }

  Future<void> loadMore() async {
    if (!mounted || state.loading || state.loadingMore || !state.hasMore) return;
    state = state.copyWith(loadingMore: true);
    try {
      final next = await _repo.listNotifications(
        offset: state.items.length,
        limit: pageSize,
      );
      if (!mounted) return;
      final existingIds = state.items.map((n) => n.id).toSet();
      final merged = [
        ...state.items,
        ...next.where((n) => !existingIds.contains(n.id)),
      ];
      state = state.copyWith(
        items: merged,
        loadingMore: false,
        hasMore: next.length >= pageSize,
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(loadingMore: false);
    }
  }

  Future<void> refreshUnreadCountOnly() async {
    if (!mounted) return;
    try {
      final unread = await _repo.countUnread();
      if (!mounted) return;
      state = state.copyWith(unreadCount: unread);
    } catch (_) {
      // Silent degradation when offline.
    }
  }

  Future<void> markAsRead(String notificationId) async {
    final targetIndex = state.items.indexWhere((n) => n.id == notificationId);
    final wasUnread = targetIndex != -1 && !state.items[targetIndex].isRead;
    if (wasUnread) {
      final now = DateTime.now().toUtc();
      final updated = [...state.items];
      updated[targetIndex] = updated[targetIndex].copyWith(readAt: now);
      state = state.copyWith(
        items: updated,
        unreadCount: state.unreadCount > 0 ? state.unreadCount - 1 : 0,
      );
    }
    try {
      await _repo.markAsRead(notificationId);
    } catch (_) {
      // Keep UI responsive; next refresh will reconcile.
    }
  }

  /// Marks all notifications as read. Returns `true` on success; reverts
  /// optimistic state and returns `false` if the server call fails.
  Future<bool> markAllAsRead() async {
    final prevItems = state.items;
    final prevUnread = state.unreadCount;
    final now = DateTime.now().toUtc();
    state = state.copyWith(
      items: state.items
          .map((n) => n.isRead ? n : n.copyWith(readAt: now))
          .toList(),
      unreadCount: 0,
      clearError: true,
    );
    try {
      await _repo.markAllAsRead();
      return true;
    } catch (e) {
      if (mounted) {
        state = state.copyWith(
          items: prevItems,
          unreadCount: prevUnread,
          error: e,
        );
      }
      return false;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

/// Invalidates/refreshes matching online domain providers when a Realtime
/// notification arrives (`T-029`, `FR-057`).
void invalidateOnlineProvidersForNotification(
  Ref ref,
  OnlineNotification notification,
) {
  switch (notification.type) {
    case NotificationEventType.connectionRequested:
    case NotificationEventType.connectionApproved:
    case NotificationEventType.connectionRejected:
    case NotificationEventType.relationshipEnded:
      ref.invalidate(teacherRelationshipsProvider);
      ref.invalidate(studentActiveLinkProvider);
      ref.invalidate(studentAssignmentsProvider);
      ref.invalidate(teacherAssignmentsProvider);
      ref.read(teacherInboxRefreshTickProvider.notifier).state++;
      ref.read(studentSubmissionsRefreshTickProvider.notifier).state++;
    case NotificationEventType.assignmentCreated:
      ref.invalidate(studentAssignmentsProvider);
      ref.invalidate(teacherAssignmentsProvider);
    case NotificationEventType.submissionReceived:
    case NotificationEventType.pendingReviewReminder:
      ref.read(teacherInboxRefreshTickProvider.notifier).state++;
      ref.invalidate(teacherAssignmentsProvider);
    case NotificationEventType.evaluationPublished:
    case NotificationEventType.evaluationEdited:
    case NotificationEventType.retakeRequested:
      ref.read(studentSubmissionsRefreshTickProvider.notifier).state++;
      ref.invalidate(studentAssignmentsProvider);
    case NotificationEventType.audioExpiryWarning:
      ref.read(teacherInboxRefreshTickProvider.notifier).state++;
      ref.read(studentSubmissionsRefreshTickProvider.notifier).state++;
    case NotificationEventType.storageQuotaWarning:
      break;
    case NotificationEventType.badgeEarned:
      ref.invalidate(studentProfileSummaryProvider);
      ref.invalidate(teacherLeaderboardProvider);
    case NotificationEventType.memorizationReminder:
    case NotificationEventType.revisionReminder:
    case NotificationEventType.streakWarning:
    case NotificationEventType.teacherAchievement:
      break;
    case NotificationEventType.appUpdateAvailable:
      unawaited(ref.read(appUpdateProvider.notifier).checkForUpdate(force: true));
    case NotificationEventType.teacherEvaluationReminder:
    case NotificationEventType.teacherPendingReminder:
      ref.read(teacherInboxRefreshTickProvider.notifier).state++;
  }
}

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) {
  final repo = ref.watch(onlineNotificationRepositoryProvider);
  final notifier = NotificationsNotifier(
    repo,
    onIncomingEvent: (incoming) {
      invalidateOnlineProvidersForNotification(ref, incoming);
      unawaited(
        NotificationService.instance.showOnlinePushNotification(
          dedupeKey: incoming.id,
          title: incoming.titleAr,
          body: incoming.bodyAr,
          routePayload: NotificationDeepLink.routeForNotification(incoming),
        ),
      );
    },
  );
  final profile = ref.watch(onlineProfileProvider);
  if (profile != null) {
    unawaited(notifier.refreshUnreadCountOnly());
  }
  return notifier;
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final profile = ref.watch(onlineProfileProvider);
  if (profile == null) return 0;
  return ref.watch(notificationsProvider).unreadCount;
});

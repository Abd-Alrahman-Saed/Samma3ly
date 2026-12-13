import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/online/online_notification.dart';
import '../../../../domain/repositories/online/online_notification_repository.dart';
import '../../../../online_providers.dart';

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
  NotificationsNotifier(this._repo) : super(const NotificationsState()) {
    _sub = _repo.watchIncomingNotifications().listen(_onIncoming);
  }

  static const int pageSize = 20;

  final OnlineNotificationRepository _repo;
  StreamSubscription<OnlineNotification>? _sub;

  void _onIncoming(OnlineNotification incoming) {
    if (!mounted) return;
    final alreadyExists = state.items.any((n) => n.id == incoming.id);
    if (alreadyExists) return;
    state = state.copyWith(
      items: [incoming, ...state.items],
      unreadCount: incoming.isRead ? state.unreadCount : state.unreadCount + 1,
    );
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

  Future<void> markAllAsRead() async {
    final now = DateTime.now().toUtc();
    state = state.copyWith(
      items: state.items
          .map((n) => n.isRead ? n : n.copyWith(readAt: now))
          .toList(),
      unreadCount: 0,
    );
    try {
      await _repo.markAllAsRead();
    } catch (e) {
      if (mounted) state = state.copyWith(error: e);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) {
  final repo = ref.watch(onlineNotificationRepositoryProvider);
  final notifier = NotificationsNotifier(repo);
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

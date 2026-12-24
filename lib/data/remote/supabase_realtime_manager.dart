import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/online/online_notification.dart';
import '../../features/online/notifications/notification_deep_link.dart';
import 'supabase_client_factory.dart';

/// Manages the single foreground-only Supabase Realtime subscription on
/// `public.notifications` filtered to `recipient_id=eq.<uid>` (`FR-057`, `NFR-018`).
///
/// - Subscribes ONLY when signed in AND app is foregrounded.
/// - Automatically unsubscribes on app background/pause or sign-out to stay
///   well within the Supabase free-tier concurrent connection budget.
/// - Degrades silently if Realtime or network is unavailable.
class SupabaseRealtimeManager with WidgetsBindingObserver {
  SupabaseRealtimeManager({SupabaseClient? clientOverride})
      : _clientOverride = clientOverride;

  final SupabaseClient? _clientOverride;
  final StreamController<OnlineNotification> _controller =
      StreamController<OnlineNotification>.broadcast();

  RealtimeChannel? _channel;
  String? _activeUserId;
  bool _isForeground = true;
  bool _observerAttached = false;
  bool _disposed = false;

  SupabaseClient? get _client =>
      _clientOverride ?? SupabaseClientFactory.clientOrNull;

  Stream<OnlineNotification> get notificationsStream => _controller.stream;

  bool get isSubscribed => _channel != null;

  void attachLifecycleObserver() {
    if (_observerAttached || _disposed) return;
    try {
      WidgetsBinding.instance.addObserver(this);
      _observerAttached = true;
    } catch (_) {
      // Safe when invoked outside a full Flutter binding in unit tests.
    }
  }

  /// Syncs the Realtime channel to the current authenticated [userId].
  /// Pass `null` on sign-out to immediately tear down the channel.
  Future<void> syncUser(String? userId) async {
    if (_disposed) return;
    if (userId == null || userId.isEmpty) {
      _activeUserId = null;
      await _unsubscribe();
      return;
    }
    if (_activeUserId == userId && _channel != null) return;
    _activeUserId = userId;
    if (_isForeground) {
      await _subscribe(userId);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;
    if (state == AppLifecycleState.resumed) {
      _isForeground = true;
      final uid = _activeUserId;
      if (uid != null && _channel == null) {
        unawaited(_subscribe(uid));
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      _isForeground = false;
      unawaited(_unsubscribe());
    }
  }

  Future<void> _subscribe(String userId) async {
    final client = _client;
    if (client == null || _disposed) return;
    await _unsubscribe();

    try {
      final channel = client.channel('online_notifications_$userId');
      channel.onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'notifications',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'recipient_id',
          value: userId,
        ),
        callback: (payload) {
          final parsed = parseNotificationRow(payload.newRecord);
          if (parsed != null && !_controller.isClosed) {
            _controller.add(parsed);
          }
        },
      );
      channel.subscribe();
      _channel = channel;
    } catch (_) {
      // Silent degradation per FR-059 / NFR-018: pull-to-refresh still works.
      _channel = null;
    }
  }

  Future<void> _unsubscribe() async {
    final existing = _channel;
    _channel = null;
    if (existing == null) return;
    try {
      await _client?.removeChannel(existing);
    } catch (_) {
      try {
        await existing.unsubscribe();
      } catch (_) {
        // Ignore teardown errors.
      }
    }
  }

  /// Parses a Postgres row from `public.notifications` into an [OnlineNotification].
  static OnlineNotification? parseNotificationRow(Map<String, dynamic> row) {
    final id = row['id']?.toString();
    final recipientId = row['recipient_id']?.toString();
    final type = NotificationDeepLink.parseType(row['type']?.toString());
    final titleAr = row['title_ar']?.toString();
    final bodyAr = row['body_ar']?.toString();
    final createdRaw = row['created_at']?.toString();
    if (id == null ||
        recipientId == null ||
        type == null ||
        titleAr == null ||
        bodyAr == null ||
        createdRaw == null) {
      return null;
    }
    final createdAt = DateTime.tryParse(createdRaw);
    if (createdAt == null) return null;

    final readRaw = row['read_at']?.toString();
    return OnlineNotification(
      id: id,
      recipientId: recipientId,
      type: type,
      titleAr: titleAr,
      bodyAr: bodyAr,
      entityType: row['entity_type']?.toString(),
      entityId: row['entity_id']?.toString(),
      readAt: readRaw != null ? DateTime.tryParse(readRaw) : null,
      createdAt: createdAt,
    );
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    if (_observerAttached) {
      try {
        WidgetsBinding.instance.removeObserver(this);
      } catch (_) {}
      _observerAttached = false;
    }
    await _unsubscribe();
    await _controller.close();
  }
}

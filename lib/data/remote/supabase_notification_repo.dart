import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/errors/app_error.dart';
import '../../domain/entities/online/online_notification.dart';
import '../../domain/entities/online/quota_status.dart';
import '../../domain/entities/online/smart_notification_preferences.dart';
import '../../domain/repositories/online/online_notification_repository.dart';
import 'supabase_client_factory.dart';
import 'supabase_error_mapper.dart';
import 'supabase_realtime_manager.dart';

class SupabaseNotificationRepo implements OnlineNotificationRepository {
  SupabaseNotificationRepo({
    required SupabaseRealtimeManager realtimeManager,
    SupabaseClient? clientOverride,
  })  : _realtimeManager = realtimeManager,
        _clientOverride = clientOverride;

  final SupabaseRealtimeManager _realtimeManager;
  final SupabaseClient? _clientOverride;

  SupabaseClient? get _client =>
      _clientOverride ?? SupabaseClientFactory.clientOrNull;

  SupabaseClient _requireClient() {
    final c = _client;
    if (c == null) {
      throw const AppError.network(
        message: 'الميزات السحابية غير مفعلة في هذه النسخة.',
      );
    }
    return c;
  }

  String _requireUid(SupabaseClient client) {
    final uid = client.auth.currentUser?.id;
    if (uid == null) throw const AppError.auth();
    return uid;
  }

  @override
  Future<List<OnlineNotification>> listNotifications({
    int offset = 0,
    int limit = 20,
  }) async {
    final client = _requireClient();
    final uid = _requireUid(client);
    try {
      final rows = await client
          .from('notifications')
          .select(
            'id, recipient_id, type, title_ar, body_ar, entity_type, entity_id, read_at, created_at',
          )
          .eq('recipient_id', uid)
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      final result = <OnlineNotification>[];
      for (final raw in rows) {
        final parsed = SupabaseRealtimeManager.parseNotificationRow(
          Map<String, dynamic>.from(raw),
        );
        if (parsed != null) result.add(parsed);
      }
      return result;
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<int> countUnread() async {
    final client = _client;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null) return 0;
    try {
      final res = await client
          .from('notifications')
          .select('id')
          .eq('recipient_id', uid)
          .isFilter('read_at', null)
          .count(CountOption.exact);
      return res.count;
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    final client = _requireClient();
    final uid = _requireUid(client);
    try {
      await client
          .from('notifications')
          .update({'read_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', notificationId)
          .eq('recipient_id', uid)
          .isFilter('read_at', null);
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<void> markAllAsRead() async {
    final client = _requireClient();
    final uid = _requireUid(client);
    try {
      await client
          .from('notifications')
          .update({'read_at': DateTime.now().toUtc().toIso8601String()})
          .eq('recipient_id', uid)
          .isFilter('read_at', null);
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Stream<OnlineNotification> watchIncomingNotifications() {
    return _realtimeManager.notificationsStream;
  }

  @override
  Future<void> registerDeviceToken(String fcmToken) async {
    final trimmed = fcmToken.trim();
    if (trimmed.length < 20 || trimmed.length > 512) return;
    final client = _client;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null) return;
    try {
      await client.from('device_tokens').upsert(
        {
          'user_id': uid,
          'fcm_token': trimmed,
          'platform': 'android',
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'fcm_token',
      );
    } catch (_) {
      // Never crash or block app startup if token upsert fails (FR-059).
    }
  }

  @override
  Future<void> unregisterDeviceToken(String fcmToken) async {
    final trimmed = fcmToken.trim();
    if (trimmed.isEmpty) return;
    final client = _client;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null) return;
    try {
      await client
          .from('device_tokens')
          .delete()
          .eq('user_id', uid)
          .eq('fcm_token', trimmed);
    } catch (_) {
      // Never block sign-out on token cleanup failure.
    }
  }

  @override
  Future<OperatorHealth> getOperatorHealth() async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final raw = await client.rpc('rpc_get_operator_health');
      if (raw is! Map) {
        throw const AppError.unknown(
          message: 'تعذر قراءة بيانات حالة النظام السحابي.',
        );
      }
      final map = Map<String, dynamic>.from(raw);
      final stateStr = (map['circuit_breaker_state'] ?? 'normal').toString();
      final cbState = switch (stateStr) {
        'paused' => CircuitBreakerState.paused,
        'warning' => CircuitBreakerState.warning,
        _ => CircuitBreakerState.normal,
      };
      return OperatorHealth(
        totalStorageBytes: (map['total_storage_bytes'] as num?)?.toInt() ?? 0,
        storagePct: (map['storage_pct'] as num?)?.toDouble() ?? 0.0,
        circuitBreakerState: cbState,
        pendingSubmissions: (map['pending_submissions'] as num?)?.toInt() ?? 0,
        lastSweepAt: map['last_sweep_at'] != null
            ? DateTime.tryParse(map['last_sweep_at'].toString())
            : null,
      );
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<SmartNotificationPreferences> getNotificationPreferences() async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final raw = await client.rpc('rpc_get_notification_preferences');
      if (raw is! Map) {
        throw const AppError.unknown(
          message: 'تعذر تحميل إعدادات الإشعارات حالياً.',
        );
      }
      return SmartNotificationPreferences.fromJson(
        Map<String, dynamic>.from(raw),
      );
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }

  @override
  Future<SmartNotificationPreferences> updateNotificationPreferences(
    SmartNotificationPreferences preferences,
  ) async {
    final client = _requireClient();
    _requireUid(client);
    try {
      final raw = await client.rpc(
        'rpc_update_notification_preferences',
        params: {'p_patch': preferences.toPatchJson()},
      );
      if (raw is! Map) {
        throw const AppError.unknown(
          message: 'تعذر حفظ إعدادات الإشعارات حالياً.',
        );
      }
      return SmartNotificationPreferences.fromJson(
        Map<String, dynamic>.from(raw),
      );
    } catch (e) {
      throw SupabaseErrorMapper.map(e);
    }
  }
}

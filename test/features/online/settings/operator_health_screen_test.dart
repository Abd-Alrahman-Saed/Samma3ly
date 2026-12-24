import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/core/widgets/online_status_banner.dart';
import 'package:quran_mobile/domain/entities/online/online_notification.dart';
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/domain/entities/online/quota_status.dart';
import 'package:quran_mobile/domain/entities/online/smart_notification_preferences.dart';
import 'package:quran_mobile/domain/repositories/online/online_notification_repository.dart';
import 'package:quran_mobile/features/online/settings/operator_health_screen.dart';
import 'package:quran_mobile/online_providers.dart';

class _OperatorHealthRepo implements OnlineNotificationRepository {
  _OperatorHealthRepo(this.health);

  final OperatorHealth health;
  int healthCalls = 0;

  @override
  Future<OperatorHealth> getOperatorHealth() async {
    healthCalls++;
    return health;
  }

  @override
  Future<int> countUnread() async => 0;

  @override
  Future<List<OnlineNotification>> listNotifications({
    int offset = 0,
    int limit = 20,
  }) async =>
      const [];

  @override
  Future<void> markAllAsRead() async {}

  @override
  Future<void> markAsRead(String notificationId) async {}

  @override
  Future<void> registerDeviceToken(String fcmToken) async {}

  @override
  Future<void> unregisterDeviceToken(String fcmToken) async {}

  @override
  Stream<OnlineNotification> watchIncomingNotifications() =>
      const Stream.empty();

  @override
  Future<SmartNotificationPreferences> getNotificationPreferences() async =>
      const SmartNotificationPreferences();

  @override
  Future<SmartNotificationPreferences> updateNotificationPreferences(
    SmartNotificationPreferences preferences,
  ) async =>
      preferences;
}

void main() {
  group('TS-031 OperatorHealthScreen & OnlineStatusBanner', () {
    testWidgets('denies non-operator users without calling rpc_get_operator_health', (tester) async {
      final repo = _OperatorHealthRepo(
        const OperatorHealth(
          totalStorageBytes: 500 * 1024 * 1024,
          storagePct: 50.0,
          circuitBreakerState: CircuitBreakerState.normal,
          pendingSubmissions: 3,
        ),
      );
      const regularUser = OnlineProfile(
        id: 'u-regular',
        displayName: 'معلم عادي',
        isTeacher: true,
        isStudent: false,
        isOperator: false,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlineNotificationRepositoryProvider.overrideWithValue(repo),
            onlineProfileProvider.overrideWith((ref) => regularUser),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: OperatorHealthScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('غير مصرح بالوصول'), findsOneWidget);
      expect(repo.healthCalls, 0);
    });

    testWidgets('displays storage metrics, circuit breaker banner, and pending count for operator', (tester) async {
      final repo = _OperatorHealthRepo(
        OperatorHealth(
          totalStorageBytes: 920 * 1000 * 1000,
          storagePct: 92.0,
          circuitBreakerState: CircuitBreakerState.paused,
          pendingSubmissions: 14,
          lastSweepAt: DateTime.utc(2026, 12, 14, 3, 0),
        ),
      );
      const operatorUser = OnlineProfile(
        id: 'u-operator',
        displayName: 'مشغّل سمعلي',
        isTeacher: true,
        isStudent: false,
        isOperator: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlineNotificationRepositoryProvider.overrideWithValue(repo),
            onlineProfileProvider.overrideWith((ref) => operatorUser),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: OperatorHealthScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(repo.healthCalls, 1);
      expect(find.textContaining('920.00 MB'), findsOneWidget);
      expect(find.textContaining('92.0%'), findsOneWidget);
      expect(find.text('14'), findsOneWidget);
      expect(find.textContaining('متوقف مؤقتاً للرفع الجديد'), findsWidgets);
    });

    testWidgets('OnlineStatusBanner shows offline notice when offline and hides when normal', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: OnlineStatusBanner(isOfflineOverride: true),
          ),
        ),
      );
      expect(find.textContaining('لا يوجد اتصال بالإنترنت'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: OnlineStatusBanner(
              isOfflineOverride: false,
              circuitBreakerState: CircuitBreakerState.normal,
            ),
          ),
        ),
      );
      expect(find.textContaining('لا يوجد اتصال بالإنترنت'), findsNothing);
    });
  });
}

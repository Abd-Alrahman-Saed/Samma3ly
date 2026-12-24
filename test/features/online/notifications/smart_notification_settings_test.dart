import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/domain/entities/online/online_notification.dart';
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/domain/entities/online/quota_status.dart';
import 'package:quran_mobile/domain/entities/online/smart_notification_preferences.dart';
import 'package:quran_mobile/domain/repositories/online/online_notification_repository.dart';
import 'package:quran_mobile/features/online/notifications/notification_deep_link.dart';
import 'package:quran_mobile/features/online/notifications/screens/notifications_screen.dart';
import 'package:quran_mobile/features/online/notifications/screens/smart_notification_settings_screen.dart';
import 'package:quran_mobile/online_providers.dart';

class _InMemoryPrefsRepo implements OnlineNotificationRepository {
  _InMemoryPrefsRepo({
    SmartNotificationPreferences? initial,
    this.items = const [],
  }) : current = initial ?? const SmartNotificationPreferences();

  SmartNotificationPreferences current;
  final List<OnlineNotification> items;
  int getCalls = 0;
  int updateCalls = 0;
  bool failOnUpdate = false;

  @override
  Future<SmartNotificationPreferences> getNotificationPreferences() async {
    getCalls++;
    return current;
  }

  @override
  Future<SmartNotificationPreferences> updateNotificationPreferences(
    SmartNotificationPreferences preferences,
  ) async {
    updateCalls++;
    if (failOnUpdate) throw Exception('network_error');
    current = preferences;
    return current;
  }

  @override
  Future<int> countUnread() async => items.where((i) => !i.isRead).length;

  @override
  Future<OperatorHealth> getOperatorHealth() async => const OperatorHealth(
        totalStorageBytes: 0,
        storagePct: 0,
        circuitBreakerState: CircuitBreakerState.normal,
        pendingSubmissions: 0,
      );

  @override
  Future<List<OnlineNotification>> listNotifications({
    int offset = 0,
    int limit = 20,
  }) async =>
      offset == 0 ? items : const [];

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
}

void main() {
  group('SmartNotificationPreferences model', () {
    test('parses JSON, sorts/dedupes reminder days, and serializes patch cleanly', () {
      final prefs = SmartNotificationPreferences.fromJson(const {
        'timezone': 'Asia/Riyadh',
        'student_memorization_enabled': false,
        'student_memorization_time': '07:30',
        'student_revision_enabled': true,
        'student_revision_time': '20:15',
        'student_streak_warning_enabled': true,
        'student_streak_warning_time': '22:00',
        'student_achievement_enabled': false,
        'teacher_evaluation_enabled': true,
        'teacher_evaluation_time': '19:45',
        'teacher_reminder_days': [5, 1, 5, 99, -1, 3],
        'teacher_pending_enabled': true,
        'teacher_achievement_enabled': false,
      });

      expect(prefs.timezone, 'Asia/Riyadh');
      expect(prefs.studentMemorizationEnabled, isFalse);
      expect(prefs.studentMemorizationTime, '07:30');
      expect(prefs.studentAchievementEnabled, isFalse);
      expect(prefs.teacherReminderDays, [1, 3, 5]);
      expect(prefs.teacherAchievementEnabled, isFalse);

      final patch = prefs.toPatchJson();
      expect(patch['timezone'], 'Asia/Riyadh');
      expect(patch['teacher_reminder_days'], [1, 3, 5]);
      expect(patch['student_memorization_time'], '07:30');
    });

    test('parseTimeOfDay & formatTimeOfDay handle valid and invalid inputs', () {
      expect(
        SmartNotificationPreferences.parseTimeOfDay('09:05'),
        const TimeOfDay(hour: 9, minute: 5),
      );
      expect(
        SmartNotificationPreferences.formatTimeOfDay(
          const TimeOfDay(hour: 6, minute: 9),
        ),
        '06:09',
      );
      expect(
        SmartNotificationPreferences.parseTimeOfDay('bad'),
        const TimeOfDay(hour: 18, minute: 0),
      );
    });
  });

  group('NotificationDeepLink smart event types', () {
    test('maps all 6 new smart notification types to accurate routes', () {
      expect(
        NotificationDeepLink.routeFromFcmData({'type': 'memorization_reminder'}),
        '/student/record',
      );
      expect(
        NotificationDeepLink.routeFromFcmData({'type': 'revision_reminder'}),
        '/student/record',
      );
      expect(
        NotificationDeepLink.routeFromFcmData({'type': 'streak_warning'}),
        '/student/record',
      );
      expect(
        NotificationDeepLink.routeFromFcmData(
          {'type': 'teacher_evaluation_reminder'},
        ),
        '/online/teacher/inbox',
      );
      expect(
        NotificationDeepLink.routeFromFcmData(
          {'type': 'teacher_pending_reminder'},
        ),
        '/online/teacher/inbox',
      );
      expect(
        NotificationDeepLink.routeFromFcmData({'type': 'teacher_achievement'}),
        '/online/teacher/inbox',
      );
    });
  });

  group('SmartNotificationSettingsScreen widget tests', () {
    testWidgets('Student role displays Student section and persists toggle changes', (tester) async {
      final repo = _InMemoryPrefsRepo();
      final studentProfile = OnlineProfile(
        id: 'stu-1',
        displayName: 'يوسف علي',
        isTeacher: false,
        isStudent: true,
        isOperator: false,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlineNotificationRepositoryProvider.overrideWithValue(repo),
            onlineProfileProvider.overrideWithValue(studentProfile),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: SmartNotificationSettingsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(repo.getCalls, 1);
      expect(find.text('تذكيرات الطالب'), findsOneWidget);
      expect(find.text('تذكيرات المعلم'), findsNothing);
      expect(find.text('تذكير ورد الحفظ'), findsOneWidget);
      expect(find.text('تنبيه حماية الستريك'), findsOneWidget);

      await tester.tap(find.byKey(const Key('student_mem_switch')));
      await tester.pumpAndSettle();

      expect(repo.updateCalls, 1);
      expect(repo.current.studentMemorizationEnabled, isFalse);
    });

    testWidgets('Teacher role displays Teacher section, weekday chips, and persists day toggle', (tester) async {
      final repo = _InMemoryPrefsRepo(
        initial: const SmartNotificationPreferences(
          teacherReminderDays: [0, 5],
        ),
      );
      final teacherProfile = OnlineProfile(
        id: 'tch-1',
        displayName: 'الشيخ عمر',
        isTeacher: true,
        isStudent: false,
        isOperator: false,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlineNotificationRepositoryProvider.overrideWithValue(repo),
            onlineProfileProvider.overrideWithValue(teacherProfile),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: SmartNotificationSettingsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('تذكيرات المعلم'), findsOneWidget);
      expect(find.text('تذكيرات الطالب'), findsNothing);
      expect(find.text('أيام التذكير'), findsOneWidget);

      // Tap Saturday chip (dow = 6) to add it to [0, 5] -> [0, 5, 6].
      await tester.tap(find.byKey(const Key('teacher_day_chip_6')));
      await tester.pumpAndSettle();

      expect(repo.updateCalls, 1);
      expect(repo.current.teacherReminderDays, [0, 5, 6]);
    });

    testWidgets('NotificationsScreen renders new smart notification types cleanly', (tester) async {
      final now = DateTime.now().toUtc();
      final repo = _InMemoryPrefsRepo(
        items: [
          OnlineNotification(
            id: 'n1',
            recipientId: 'stu-1',
            type: NotificationEventType.streakWarning,
            titleAr: 'يا نجمي إلحق!',
            bodyAr: 'الستريك بتاعك مستنيك.. متخذلناش 😂',
            entityType: 'system',
            createdAt: now,
          ),
          OnlineNotification(
            id: 'n2',
            recipientId: 'tch-1',
            type: NotificationEventType.teacherAchievement,
            titleAr: 'عاش يا أستاذ!',
            bodyAr: 'خلصت كل التقييمات.. كده الحلقة تمام!',
            entityType: 'system',
            createdAt: now,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlineNotificationRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: NotificationsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('يا نجمي إلحق!'), findsOneWidget);
      expect(find.text('حماية الستريك'), findsOneWidget);
      expect(find.text('عاش يا أستاذ!'), findsOneWidget);
      expect(find.text('إنجاز المعلم'), findsOneWidget);
    });
  });
}

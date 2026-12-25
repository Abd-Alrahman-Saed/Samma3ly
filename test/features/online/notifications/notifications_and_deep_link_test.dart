import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_mobile/core/services/app_update_service.dart';
import 'package:quran_mobile/core/services/notification_service.dart';
import 'package:quran_mobile/features/online/settings/app_update_provider.dart';
import 'package:quran_mobile/data/remote/fcm_push_adapter.dart';
import 'package:quran_mobile/data/remote/supabase_realtime_manager.dart';
import 'package:quran_mobile/domain/entities/online/online_notification.dart';
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/domain/entities/online/quota_status.dart';
import 'package:quran_mobile/domain/entities/online/smart_notification_preferences.dart';
import 'package:quran_mobile/domain/repositories/online/online_notification_repository.dart';
import 'package:quran_mobile/features/online/notifications/notification_deep_link.dart';
import 'package:quran_mobile/features/online/notifications/providers/notifications_provider.dart';
import 'package:quran_mobile/features/online/notifications/screens/notifications_screen.dart';
import 'package:quran_mobile/online_providers.dart';

class _FakeNotificationRepo implements OnlineNotificationRepository {
  _FakeNotificationRepo({List<OnlineNotification>? initial})
      : items = List<OnlineNotification>.from(initial ?? const []);

  final List<OnlineNotification> items;
  final StreamController<OnlineNotification> incoming =
      StreamController<OnlineNotification>.broadcast();
  final List<String> registeredTokens = [];
  final List<String> unregisteredTokens = [];
  final List<String> markedReadIds = [];
  bool markedAllRead = false;
  bool failMarkAll = false;

  @override
  Future<int> countUnread() async => items.where((n) => !n.isRead).length;

  @override
  Future<OperatorHealth> getOperatorHealth() async => const OperatorHealth(
        totalStorageBytes: 100 * 1024 * 1024,
        storagePct: 10.0,
        circuitBreakerState: CircuitBreakerState.normal,
        pendingSubmissions: 2,
      );

  @override
  Future<List<OnlineNotification>> listNotifications({
    int offset = 0,
    int limit = 20,
  }) async {
    if (offset >= items.length) return const [];
    final end = (offset + limit).clamp(0, items.length);
    return items.sublist(offset, end);
  }

  @override
  Future<void> markAllAsRead() async {
    if (failMarkAll) throw Exception('network_offline');
    markedAllRead = true;
    final now = DateTime.now().toUtc();
    for (var i = 0; i < items.length; i++) {
      if (!items[i].isRead) {
        items[i] = items[i].copyWith(readAt: now);
      }
    }
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    markedReadIds.add(notificationId);
    final idx = items.indexWhere((n) => n.id == notificationId);
    if (idx != -1) {
      items[idx] = items[idx].copyWith(readAt: DateTime.now().toUtc());
    }
  }

  @override
  Future<void> registerDeviceToken(String fcmToken) async {
    registeredTokens.add(fcmToken);
  }

  @override
  Future<void> unregisterDeviceToken(String fcmToken) async {
    unregisteredTokens.add(fcmToken);
  }

  @override
  Stream<OnlineNotification> watchIncomingNotifications() => incoming.stream;

  @override
  Future<SmartNotificationPreferences> getNotificationPreferences() async =>
      const SmartNotificationPreferences();

  @override
  Future<SmartNotificationPreferences> updateNotificationPreferences(
    SmartNotificationPreferences preferences,
  ) async =>
      preferences;
}

class _FakePushGateway implements PushMessagingGateway {
  _FakePushGateway({
    this.initSucceeds = true,
    this.initialMessage,
  });

  final bool initSucceeds;
  final String token = 'fcm_token_valid_length_0123456789';
  final PushMessagePayload? initialMessage;

  final StreamController<String> tokenRefreshCtrl =
      StreamController<String>.broadcast();
  final StreamController<PushMessagePayload> fgCtrl =
      StreamController<PushMessagePayload>.broadcast();
  final StreamController<PushMessagePayload> openedCtrl =
      StreamController<PushMessagePayload>.broadcast();

  @override
  Future<bool> initialize() async => initSucceeds;

  @override
  Future<bool> requestPermission() async => initSucceeds;

  @override
  Future<String?> getToken() async => initSucceeds ? token : null;

  @override
  Stream<String> get onTokenRefresh => tokenRefreshCtrl.stream;

  @override
  Stream<PushMessagePayload> get onForegroundMessage => fgCtrl.stream;

  @override
  Stream<PushMessagePayload> get onMessageOpenedApp => openedCtrl.stream;

  @override
  Future<PushMessagePayload?> getInitialMessage() async => initialMessage;
}

void main() {
  group('TS-029 / TS-030 NotificationDeepLink', () {
    test('maps all 12 NotificationEventType values to exact spec routes', () {
      const id = '11111111-1111-1111-1111-111111111111';
      expect(
        NotificationDeepLink.routeFor(
          type: NotificationEventType.connectionRequested,
          entityId: id,
        ),
        '/online/teacher/students',
      );
      expect(
        NotificationDeepLink.routeFor(
          type: NotificationEventType.connectionApproved,
          entityId: id,
        ),
        '/student',
      );
      expect(
        NotificationDeepLink.routeFor(
          type: NotificationEventType.connectionRejected,
          entityId: id,
        ),
        '/student/profile',
      );
      expect(
        NotificationDeepLink.routeFor(
          type: NotificationEventType.relationshipEnded,
          entityId: id,
        ),
        '/online/notifications',
      );
      expect(
        NotificationDeepLink.routeFor(
          type: NotificationEventType.assignmentCreated,
          entityId: id,
        ),
        '/student/assignments',
      );
      expect(
        NotificationDeepLink.routeFor(
          type: NotificationEventType.submissionReceived,
          entityId: id,
        ),
        '/online/teacher/submissions/$id',
      );
      expect(
        NotificationDeepLink.routeFor(
          type: NotificationEventType.evaluationPublished,
          entityId: id,
        ),
        '/student/submissions/$id',
      );
      expect(
        NotificationDeepLink.routeFor(
          type: NotificationEventType.evaluationEdited,
          entityId: id,
        ),
        '/student/submissions/$id',
      );
      expect(
        NotificationDeepLink.routeFor(
          type: NotificationEventType.retakeRequested,
          entityId: id,
        ),
        '/student/submissions/$id',
      );
      expect(
        NotificationDeepLink.routeFor(
          type: NotificationEventType.pendingReviewReminder,
        ),
        '/online/teacher/inbox',
      );
      expect(
        NotificationDeepLink.routeFor(
          type: NotificationEventType.audioExpiryWarning,
        ),
        '/online/notifications',
      );
      expect(
        NotificationDeepLink.routeFor(
          type: NotificationEventType.storageQuotaWarning,
        ),
        '/online/operator-health',
      );
    });

    test('falls back safely when entityId is empty or FCM type is unknown', () {
      expect(
        NotificationDeepLink.routeFor(
          type: NotificationEventType.submissionReceived,
          entityId: '   ',
        ),
        '/online/teacher/inbox',
      );
      expect(
        NotificationDeepLink.routeFromFcmData({'type': 'unknown_event'}),
        '/online/notifications',
      );
      expect(
        NotificationDeepLink.routeFromFcmData({
          'type': 'evaluation_published',
          'entity_id': 'abc-123',
        }),
        '/student/submissions/abc-123',
      );
      expect(
        NotificationDeepLink.routeFor(
          type: NotificationEventType.appUpdateAvailable,
        ),
        '/settings',
      );
      expect(
        NotificationDeepLink.routeFromFcmData({
          'type': 'app_update_available',
          'entity_type': 'system',
          'entity_id': '',
        }),
        '/settings',
      );
    });

    test('onlinePushNotificationId stays strictly in 900,000,000+ range', () {
      for (final key in ['a', 'submission_received_123', 'long-key-999999']) {
        final id = NotificationService.onlinePushNotificationId(key);
        expect(id, greaterThanOrEqualTo(900000000));
        expect(id, lessThan(1000000000));
      }
    });
  });

  group('TS-030 FcmPushAdapter lifecycle & graceful degradation', () {
    test('registers, refreshes, displays foreground, routes taps, and revokes on sign-out', () async {
      final repo = _FakeNotificationRepo();
      final gateway = _FakePushGateway(
        initialMessage: const PushMessagePayload(
          data: {'type': 'assignment_created', 'entity_id': ''},
        ),
      );
      final displayed = <String>[];
      final navigated = <String>[];

      final adapter = FcmPushAdapter(
        notificationRepo: repo,
        gateway: gateway,
        foregroundDisplay: ({
          required String dedupeKey,
          required String title,
          required String body,
          String? routePayload,
        }) async {
          displayed.add('$title|$routePayload');
        },
      );
      adapter.setNavigationHandler(navigated.add);

      expect(await adapter.tryInitialize(), isTrue);
      await adapter.syncUser('user-1');
      expect(repo.registeredTokens, ['fcm_token_valid_length_0123456789']);

      // Token refresh while signed in re-registers automatically
      gateway.tokenRefreshCtrl.add('fcm_token_refreshed_0123456789');
      await Future<void>.delayed(Duration.zero);
      expect(repo.registeredTokens.last, 'fcm_token_refreshed_0123456789');

      // Foreground message triggers local display on online push channel
      gateway.fgCtrl.add(
        const PushMessagePayload(
          messageId: 'm1',
          title: 'تم نشر تقييم تلاوتك',
          body: 'افتح التطبيق لعرض التفاصيل',
          data: {'type': 'evaluation_published', 'entity_id': 'sub-42'},
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(displayed, ['تم نشر تقييم تلاوتك|/student/submissions/sub-42']);

      // Cold-start initial message and background tap both deep-link
      final initialRoute = await adapter.handleInitialMessage();
      expect(initialRoute, '/student/assignments');
      gateway.openedCtrl.add(
        const PushMessagePayload(
          data: {'type': 'submission_received', 'entity_id': 'sub-99'},
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(
        navigated,
        ['/student/assignments', '/online/teacher/submissions/sub-99'],
      );

      // Sign-out revokes latest token
      await adapter.unregisterCurrentToken();
      expect(repo.unregisteredTokens, ['fcm_token_refreshed_0123456789']);

      await adapter.dispose();
    });

    test('degrades silently without crashing when Firebase is unavailable (FR-059)', () async {
      final repo = _FakeNotificationRepo();
      final gateway = _FakePushGateway(initSucceeds: false);
      final adapter = FcmPushAdapter(
        notificationRepo: repo,
        gateway: gateway,
      );

      expect(await adapter.tryInitialize(), isFalse);
      expect(adapter.isEnabled, isFalse);
      await adapter.syncUser('user-1');
      expect(repo.registeredTokens, isEmpty);
      expect(await adapter.handleInitialMessage(), isNull);
      await adapter.unregisterCurrentToken();
      await adapter.dispose();
    });
  });

  group('TS-029 NotificationsScreen feed, unread badge & realtime append', () {
    testWidgets('lists notifications, marks all read, and appends realtime item', (tester) async {
      final now = DateTime.utc(2026, 12, 14, 10, 0);
      final repo = _FakeNotificationRepo(
        initial: [
          OnlineNotification(
            id: 'n-1',
            recipientId: 'u-1',
            type: NotificationEventType.relationshipEnded,
            titleAr: 'تم إنهاء الارتباط',
            bodyAr: 'تم إنهاء الارتباط بنجاح',
            createdAt: now,
          ),
        ],
      );
      const profile = OnlineProfile(
        id: 'u-1',
        displayName: 'أحمد',
        isTeacher: true,
        isStudent: false,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlineNotificationRepositoryProvider.overrideWithValue(repo),
            onlineProfileProvider.overrideWith((ref) => profile),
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

      expect(find.text('تم إنهاء الارتباط'), findsOneWidget);
      expect(find.text('تحديد الكل كمقروء'), findsOneWidget);

      // Incoming realtime event appends immediately
      repo.incoming.add(
        OnlineNotification(
          id: 'n-2',
          recipientId: 'u-1',
          type: NotificationEventType.audioExpiryWarning,
          titleAr: 'تنبيه انتهاء الصوت',
          bodyAr: 'سيتم حذف التسجيل خلال 15 يوماً',
          createdAt: now.add(const Duration(minutes: 5)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('تنبيه انتهاء الصوت'), findsOneWidget);

      // Mark all as read clears unread action
      await tester.tap(find.text('تحديد الكل كمقروء'));
      await tester.pumpAndSettle();
      expect(repo.markedAllRead, isTrue);
      expect(find.text('تحديد الكل كمقروء'), findsNothing);
    });

    test('NotificationsNotifier paginates 20/page, marks single item read, and reverts markAllAsRead on failure', () async {
      final now = DateTime.utc(2026, 12, 14, 12, 0);
      final items = List.generate(
        25,
        (i) => OnlineNotification(
          id: 'n-$i',
          recipientId: 'u-1',
          type: NotificationEventType.submissionReceived,
          titleAr: 'إشعار $i',
          bodyAr: 'تفاصيل $i',
          createdAt: now.subtract(Duration(minutes: i)),
        ),
      );
      final repo = _FakeNotificationRepo(initial: items);
      final notifier = NotificationsNotifier(repo);

      await notifier.refresh();
      expect(notifier.state.items.length, 20);
      expect(notifier.state.hasMore, isTrue);
      expect(notifier.state.unreadCount, 25);

      await notifier.loadMore();
      expect(notifier.state.items.length, 25);
      expect(notifier.state.hasMore, isFalse);

      await notifier.markAsRead('n-0');
      expect(repo.markedReadIds, ['n-0']);
      expect(notifier.state.unreadCount, 24);
      expect(notifier.state.items.first.isRead, isTrue);

      // Reverts optimistic markAllAsRead on server failure
      repo.failMarkAll = true;
      final ok = await notifier.markAllAsRead();
      expect(ok, isFalse);
      expect(notifier.state.unreadCount, 24);
      expect(notifier.state.error, isNotNull);

      notifier.dispose();
    });

    test('Realtime incoming notification bumps inbox/submissions refresh ticks', () async {
      final repo = _FakeNotificationRepo();
      const profile = OnlineProfile(
        id: 'u-1',
        displayName: 'أحمد',
        isTeacher: true,
        isStudent: true,
      );
      final container = ProviderContainer(
        overrides: [
          onlineNotificationRepositoryProvider.overrideWithValue(repo),
          onlineProfileProvider.overrideWith((ref) => profile),
        ],
      );
      addTearDown(container.dispose);

      // Activate notificationsProvider
      container.read(notificationsProvider);
      expect(container.read(teacherInboxRefreshTickProvider), 0);
      expect(container.read(studentSubmissionsRefreshTickProvider), 0);

      repo.incoming.add(
        OnlineNotification(
          id: 'rt-1',
          recipientId: 'u-1',
          type: NotificationEventType.submissionReceived,
          titleAr: 'تسميع جديد',
          bodyAr: 'تفاصيل',
          createdAt: DateTime.utc(2026, 12, 14, 13, 0),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(container.read(teacherInboxRefreshTickProvider), 1);

      repo.incoming.add(
        OnlineNotification(
          id: 'rt-2',
          recipientId: 'u-1',
          type: NotificationEventType.evaluationPublished,
          titleAr: 'تم نشر التقييم',
          bodyAr: 'تفاصيل',
          createdAt: DateTime.utc(2026, 12, 14, 13, 1),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(container.read(studentSubmissionsRefreshTickProvider), 1);
    });

    test('SupabaseRealtimeManager parses rows and degrades silently when unconfigured', () async {
      final parsed = SupabaseRealtimeManager.parseNotificationRow({
        'id': 'id-1',
        'recipient_id': 'u-1',
        'type': 'retake_requested',
        'title_ar': 'مطلوب إعادة التسميع',
        'body_ar': 'يرجى إعادة التسميع',
        'entity_type': 'submission',
        'entity_id': 'sub-7',
        'read_at': null,
        'created_at': '2026-12-14T10:00:00Z',
      });
      expect(parsed, isNotNull);
      expect(parsed!.type, NotificationEventType.retakeRequested);
      expect(parsed.entityId, 'sub-7');
      expect(parsed.isRead, isFalse);

      expect(
        SupabaseRealtimeManager.parseNotificationRow({'id': 'bad'}),
        isNull,
      );

      final appUpdate = SupabaseRealtimeManager.parseNotificationRow({
        'id': 'upd-1',
        'recipient_id': 'u-1',
        'type': 'app_update_available',
        'title_ar': 'تحديث جديد لسمَّعلي (v2.2.0) متاح الآن!',
        'body_ar': 'حدّث التطبيق الآن للاستفادة من أحدث المميزات والتحسينات.',
        'entity_type': 'system',
        'entity_id': null,
        'read_at': null,
        'created_at': '2026-12-25T10:00:00Z',
      });
      expect(appUpdate, isNotNull);
      expect(appUpdate!.type, NotificationEventType.appUpdateAvailable);
      expect(appUpdate.entityType, 'system');
      expect(appUpdate.entityId, isNull);

      final manager = SupabaseRealtimeManager();
      await manager.syncUser('u-1');
      expect(manager.isSubscribed, isFalse);
      manager.didChangeAppLifecycleState(AppLifecycleState.paused);
      manager.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await manager.syncUser(null);
      await manager.dispose();
    });

    test('formatRelativeTimestamp returns concise Arabic labels', () {
      final ref = DateTime(2026, 12, 24, 23, 30);
      expect(
        NotificationsScreen.formatRelativeTimestamp(
          ref.subtract(const Duration(seconds: 20)),
          now: ref,
        ),
        'الآن',
      );
      expect(
        NotificationsScreen.formatRelativeTimestamp(
          ref.subtract(const Duration(minutes: 5)),
          now: ref,
        ),
        'منذ 5 دقائق',
      );
      expect(
        NotificationsScreen.formatRelativeTimestamp(
          ref.subtract(const Duration(hours: 2)),
          now: ref,
        ),
        'منذ ساعتين',
      );
      expect(
        NotificationsScreen.formatRelativeTimestamp(
          ref.subtract(const Duration(days: 1)),
          now: ref,
        ),
        'أمس',
      );
      expect(
        NotificationsScreen.formatRelativeTimestamp(
          DateTime(2026, 12, 10, 9, 5),
          now: ref,
        ),
        '2026-12-10  09:05',
      );
    });

    testWidgets('renders rich contextual cards with event icons and category labels', (tester) async {
      final now = DateTime.now().toUtc();
      final repo = _FakeNotificationRepo(
        initial: [
          OnlineNotification(
            id: 'rich-1',
            recipientId: 't-1',
            type: NotificationEventType.submissionReceived,
            titleAr: 'تسميع جديد من عمر خالد',
            bodyAr: 'حفظ جديد: صفحة 50 — بانتظار المراجعة.',
            entityType: 'submission',
            entityId: 'sub-1',
            createdAt: now.subtract(const Duration(minutes: 3)),
          ),
          OnlineNotification(
            id: 'rich-2',
            recipientId: 's-1',
            type: NotificationEventType.evaluationPublished,
            titleAr: 'تم نشر تقييم صفحة 50',
            bodyAr: 'تم تقييم حفظ جديد (صفحة 50). افتح للاطلاع على التفاصيل.',
            entityType: 'evaluation',
            entityId: 'eval-1',
            readAt: now,
            createdAt: now.subtract(const Duration(hours: 1)),
          ),
        ],
      );
      const profile = OnlineProfile(
        id: 't-1',
        displayName: 'الشيخ أحمد',
        isTeacher: true,
        isStudent: false,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlineNotificationRepositoryProvider.overrideWithValue(repo),
            onlineProfileProvider.overrideWith((ref) => profile),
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

      expect(find.text('تسميع جديد من عمر خالد'), findsOneWidget);
      expect(find.text('حفظ جديد: صفحة 50 — بانتظار المراجعة.'), findsOneWidget);
      expect(find.text('تسميع جديد'), findsOneWidget);
      expect(find.byIcon(Icons.mic_rounded), findsOneWidget);

      expect(find.text('تم نشر تقييم صفحة 50'), findsOneWidget);
      expect(find.text('تقييم منشور'), findsOneWidget);
      expect(find.byIcon(Icons.verified_rounded), findsOneWidget);
    });

    testWidgets('renders appUpdateAvailable card with update icon and category label', (tester) async {
      final now = DateTime.now().toUtc();
      final repo = _FakeNotificationRepo(
        initial: [
          OnlineNotification(
            id: 'upd-card-1',
            recipientId: 'u-1',
            type: NotificationEventType.appUpdateAvailable,
            titleAr: 'تحديث جديد لسمَّعلي (v2.2.0) متاح الآن!',
            bodyAr: 'حدّث التطبيق الآن للاستفادة من أحدث المميزات والتحسينات.',
            entityType: 'system',
            createdAt: now.subtract(const Duration(minutes: 2)),
          ),
        ],
      );
      const profile = OnlineProfile(
        id: 'u-1',
        displayName: 'أحمد',
        isTeacher: false,
        isStudent: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlineNotificationRepositoryProvider.overrideWithValue(repo),
            onlineProfileProvider.overrideWith((ref) => profile),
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

      expect(find.text('تحديث جديد لسمَّعلي (v2.2.0) متاح الآن!'), findsOneWidget);
      expect(find.text('تحديث التطبيق'), findsOneWidget);
      expect(find.byIcon(Icons.system_update_rounded), findsOneWidget);
    });

    test('invalidateOnlineProvidersForNotification forces update check on appUpdateAvailable', () async {
      final spy = _SpyAppUpdateService();
      final container = ProviderContainer(
        overrides: [
          appUpdateServiceProvider.overrideWithValue(spy),
        ],
      );
      addTearDown(container.dispose);

      // Initialize notifier (triggers initial non-forced startup check).
      container.read(appUpdateProvider);
      await Future<void>.delayed(Duration.zero);
      expect(spy.forceFlags, [false]);

      final triggerProvider = Provider<void Function(OnlineNotification)>((ref) {
        return (n) => invalidateOnlineProvidersForNotification(ref, n);
      });

      final trigger = container.read(triggerProvider);
      trigger(
        OnlineNotification(
          id: 'upd-rt-1',
          recipientId: 'u-1',
          type: NotificationEventType.appUpdateAvailable,
          titleAr: 'تحديث جديد لسمَّعلي (v2.2.0) متاح الآن!',
          bodyAr: 'حدّث التطبيق الآن للاستفادة من أحدث المميزات والتحسينات.',
          entityType: 'system',
          createdAt: DateTime.now().toUtc(),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(spy.forceFlags, [false, true]);
      expect(container.read(appUpdateProvider).availableUpdate?.latestVersion, '2.3.0');
    });
  });
}

class _SpyAppUpdateService extends AppUpdateService {
  final List<bool> forceFlags = [];

  @override
  Future<AppUpdateInfo?> checkForUpdate({bool force = false}) async {
    forceFlags.add(force);
    if (!force) return null;
    return const AppUpdateInfo(
      latestVersion: '2.3.0',
      downloadUrl: 'https://github.com/Abd-Alrahman-Saed/Samma3ly/releases/download/v2.3.0/app-release.apk',
      releasePageUrl: 'https://github.com/Abd-Alrahman-Saed/Samma3ly/releases/tag/v2.3.0',
      releaseNotes: 'تحديث جديد',
    );
  }
}

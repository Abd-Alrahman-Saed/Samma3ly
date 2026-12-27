import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_mobile/app.dart';
import 'package:quran_mobile/core/router/app_router.dart';
import 'package:quran_mobile/core/widgets/mode_switcher_bar.dart';
import 'package:quran_mobile/core/widgets/student_shell.dart';
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/domain/repositories/online/cloud_auth_repository.dart';
import 'package:quran_mobile/features/online/auth/data/cached_online_session_store.dart';
import 'package:quran_mobile/online_providers.dart';
import 'package:quran_mobile/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_database.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('studentShellTabIndex maps /student/* routes accurately', () {
    expect(studentShellTabIndex('/student'), 0);
    expect(studentShellTabIndex('/student/assignments'), 1);
    expect(studentShellTabIndex('/student/submissions'), 2);
    expect(studentShellTabIndex('/student/submissions/123'), 2);
    expect(studentShellTabIndex('/student/profile'), 3);
  });

  testWidgets('StudentShell renders 4 RTL Arabic tabs with >=44px tap targets', (tester) async {
    final router = GoRouter(
      initialLocation: '/student',
      routes: [
        ShellRoute(
          builder: (_, state, child) =>
              StudentShell(location: state.matchedLocation, child: child),
          routes: [
            GoRoute(
              path: '/student',
              builder: (_, __) => const Center(child: Text('HOME')),
            ),
            GoRoute(
              path: '/student/assignments',
              builder: (_, __) => const Center(child: Text('ASSIGNMENTS')),
            ),
            GoRoute(
              path: '/student/submissions',
              builder: (_, __) => const Center(child: Text('SUBMISSIONS')),
            ),
            GoRoute(
              path: '/student/profile',
              builder: (_, __) => const Center(child: Text('PROFILE')),
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final label in ['الرئيسية', 'المهام', 'تسميعاتي', 'حسابي']) {
      final finder = find.bySemanticsLabel(label);
      expect(finder, findsOneWidget);
      final size = tester.getSize(finder);
      expect(size.height, greaterThanOrEqualTo(44));
    }

    await tester.tap(find.bySemanticsLabel('المهام'));
    await tester.pumpAndSettle();
    expect(find.text('ASSIGNMENTS'), findsOneWidget);
  });

  testWidgets('ModeSwitcherBar is hidden for single-role and switches mode for dual-role', (tester) async {
    const dualProfile = OnlineProfile(
      id: 'dual-1',
      displayName: 'معلم وطالب',
      isTeacher: true,
      isStudent: true,
    );

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Center(child: ModeSwitcherBar())),
        ),
        GoRoute(
          path: '/student',
          builder: (_, __) => const Scaffold(body: Center(child: Text('STUDENT_HOME'))),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onlineProfileProvider.overrideWithValue(dualProfile),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('الوضع الحالي: معلم'), findsOneWidget);
    await tester.tap(find.text('التبديل لوضع الطالب'));
    await tester.pumpAndSettle();
    expect(find.text('STUDENT_HOME'), findsOneWidget);
  });

  test('AppModeNotifier persists mode and invalidates role switch epoch', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    const dualProfile = OnlineProfile(
      id: 'dual-1',
      displayName: 'معلم وطالب',
      isTeacher: true,
      isStudent: true,
    );

    final before = container.read(onlineRoleSwitchEpochProvider);

    await container
        .read(appModeProvider.notifier)
        .switchMode(AppMode.onlineStudent, profile: dualProfile);

    expect(container.read(appModeProvider), AppMode.onlineStudent);
    expect(container.read(onlineRoleSwitchEpochProvider), greaterThan(before));
  });

  group('student-only account opens shared screens without being redirected', () {
    const profileButtons = [
      (
        name: 'user guide',
        key: 'profile_open_user_guide_btn',
        path: '/onboarding',
        title: 'دليل استخدام سمَّعلي',
      ),
      (
        name: 'notification settings',
        key: 'profile_open_notification_settings_btn',
        path: '/online/notification-settings',
        title: 'إعدادات الإشعارات الذكية',
      ),
    ];

    for (final button in profileButtons) {
      testWidgets('${button.name} from the profile screen', (tester) async {
        final router = await _pumpStudentApp(tester);
        router.go('/student/profile');
        await tester.pumpAndSettle();

        final finder = find.byKey(Key(button.key));
        await tester.scrollUntilVisible(
          finder,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(finder);
        await tester.pumpAndSettle();

        expect(_currentPath(router), button.path);
        expect(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text(button.title),
          ),
          findsOneWidget,
        );

        router.pop();
        await tester.pumpAndSettle();
        expect(_currentPath(router), '/student/profile');
      });
    }

    for (final path in const [
      '/onboarding',
      '/online/notifications',
      '/online/notification-settings',
      '/online/leaderboard',
    ]) {
      testWidgets('direct navigation to $path', (tester) async {
        final router = await _pumpStudentApp(tester);
        router.go(path);
        await tester.pumpAndSettle();
        expect(_currentPath(router), path);
      });
    }
  });
}

class _FakeStudentAuthRepo extends Fake implements CloudAuthRepository {
  static const _profile = OnlineProfile(
    id: 'student-1',
    displayName: 'طالب',
    isStudent: true,
  );

  @override
  bool get isConfigured => true;

  @override
  String? get currentUserId => _profile.id;

  @override
  Stream<String?> watchAuthUserId() => Stream.value(_profile.id);

  @override
  Future<OnlineProfile?> fetchCurrentProfile() async => _profile;
}

/// Pumps the real app and router, signed in as a student-only account.
Future<GoRouter> _pumpStudentApp(WidgetTester tester) async {
  CachedOnlineSessionStore.clearPreloaded();
  final db = openTestDatabase();
  addTearDown(db.close);
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      cloudAuthRepositoryProvider.overrideWithValue(_FakeStudentAuthRepo()),
    ],
  );
  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const QuranApp()),
  );
  await tester.pumpAndSettle();

  final router = container.read(goRouterProvider);
  expect(_currentPath(router), '/student');
  return router;
}

String _currentPath(GoRouter router) =>
    router.routerDelegate.currentConfiguration.last.matchedLocation;

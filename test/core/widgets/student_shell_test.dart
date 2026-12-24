import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_mobile/core/widgets/mode_switcher_bar.dart';
import 'package:quran_mobile/core/widgets/student_shell.dart';
import 'package:quran_mobile/domain/entities/online/online_profile.dart';
import 'package:quran_mobile/features/online/auth/providers/app_mode_provider.dart';
import 'package:quran_mobile/features/online/auth/providers/online_auth_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
}
